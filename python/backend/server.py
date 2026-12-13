import os, time, threading, multiprocessing as mp
import cv2
from flask import Flask, Response, jsonify, request
from flask_cors import CORS
from recognize import worker, DB          # your recognition process
import notify
import face_logger

BASE = os.path.dirname(os.path.abspath(__file__))
SNAP_DIR = os.path.join(BASE, "snapshots")

state = {"jpg": None, "raw": None, "online": False, "events": []}   # raw = newest clean frame
last_seen = {}
COOLDOWN = 30                         # seconds a face must be gone before it's logged again
STREAM_FPS = 15                       # video frames processed per second
DETECT_EVERY = 0.1                    # seconds between frames sent to recognition
last_manual = {"t": 0}
encode_lock = threading.Lock()        # dlib: encode one photo at a time


def log_entry(student_no, dist):
    import psycopg2
    try:
        conn = psycopg2.connect(**DB)
        try:
            with conn, conn.cursor() as cur:
                cur.execute("SELECT student_id FROM student_tbl WHERE student_no = %s", (student_no,))
                row = cur.fetchone()
                if row:
                    cur.execute("CALL sp_log_entry(%s, p_confidence => %s::real, p_camera => %s)",
                                (row[0], 1 - dist, "Camera 1"))
        finally:
            conn.close()
    except Exception as e:
        print("could not log entry:", e, flush=True)


def record(results):
    now = time.time()
    for _, name, dist in results:
        if name == "Unknown":
            continue
        if now - last_seen.get(name, 0) > COOLDOWN:
            threading.Thread(target=log_entry, args=(name, dist), daemon=True).start()
        last_seen[name] = now


def open_camera():
    cap = cv2.VideoCapture(0)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
    cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
    return cap


def camera_loop(frame_q, result_q):
    cap = open_camera()
    results = []
    last_frame = last_detect = 0
    while True:
        ok, frame = cap.read()
        if not ok:
            state["online"] = False
            state["raw"] = None
            results = []
            cap.release()
            time.sleep(1)
            cap = open_camera()                # so it recovers after replugging
            continue

        now = time.time()
        if now - last_frame < 1 / STREAM_FPS:  # skip extra frames
            continue
        last_frame = now

        state["online"] = True
        state["raw"] = frame.copy()            # clean copy for registration photos

        try:                                   # give the worker a frame if it's free
            if now - last_detect >= DETECT_EVERY and frame_q.empty():
                frame_q.put_nowait(state["raw"])
                last_detect = now
        except Exception:
            pass
        try:                                   # take the newest recognition result
            results = result_q.get_nowait()
        except Exception:
            pass
        else:
            record(results)

        for (top, right, bottom, left), name, dist in results:
            matched = name != "Unknown"
            color = (0, 200, 0) if matched else (0, 0, 255)
            label = f"{name} - Recognized" if matched else "Unknown"
            cv2.rectangle(frame, (left, top), (right, bottom), color, 2)
            cv2.putText(frame, f"{label} ({dist:.2f})", (left, top - 8),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.7, color, 2)

        ok, jpg = cv2.imencode(".jpg", frame, [cv2.IMWRITE_JPEG_QUALITY, 70])
        if ok:
            state["jpg"] = jpg.tobytes()


app = Flask(__name__)
CORS(app)


def stream():
    last = None
    while True:
        jpg = state["jpg"]
        if jpg is None or jpg is last:
            time.sleep(0.02)
            continue
        last = jpg
        yield b"--frame\r\nContent-Type: image/jpeg\r\n\r\n" + jpg + b"\r\n"


@app.get("/video_feed")
def video_feed():
    return Response(stream(), mimetype="multipart/x-mixed-replace; boundary=frame")


@app.get("/api/status")
def status():
    return jsonify(online=state["online"], events=state["events"])


@app.post("/api/notify")
def notify_guard():
    if time.time() - last_manual["t"] < 5:          # stops double-click spam
        return jsonify(ok=False, error="wait a few seconds"), 429
    last_manual["t"] = time.time()
    notify.send_alert(None, f"Guard alert (manual)\n{time.strftime('%b %d, %Y %I:%M:%S %p')}")
    return jsonify(ok=True)


# ---------------------------------------------------------
# student registration (PHP saves to the database; Python only does the face part)
# ---------------------------------------------------------

@app.get("/api/snapshot")
def snapshot():
    """one clean JPEG from the live camera (no boxes drawn on it)"""
    frame = state["raw"]
    if frame is None:
        return jsonify(ok=False, error="camera offline"), 503
    ok, jpg = cv2.imencode(".jpg", frame, [cv2.IMWRITE_JPEG_QUALITY, 92])
    return Response(jpg.tobytes(), mimetype="image/jpeg",
                    headers={"Cache-Control": "no-store"})


@app.post("/api/encode")
def encode():
    """photo in -> face embedding (128 floats) out (called by register.php)"""
    file = request.files.get("photo")
    if file is None:
        return jsonify(ok=False, error="no photo was sent"), 400
    with encode_lock:
        try:
            embedding = face_logger.encode_face(file.read())
        except ValueError as e:
            return jsonify(ok=False, error=str(e)), 422
    return jsonify(ok=True, embedding=embedding)


if __name__ == "__main__":
    mp.freeze_support()
    frame_q, result_q = mp.Queue(maxsize=1), mp.Queue(maxsize=1)
    mp.Process(target=worker, args=(frame_q, result_q), daemon=True).start()
    threading.Thread(target=camera_loop, args=(frame_q, result_q), daemon=True).start()
    app.run(host="127.0.0.1", port=5000, threaded=True, use_reloader=False)