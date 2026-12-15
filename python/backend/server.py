import os, time, threading, multiprocessing as mp
import cv2
from flask import Flask, Response, jsonify, request
from flask_cors import CORS
from recognize import worker, DB, PENDING   # your recognition process
import notify
import face_logger

BASE = os.path.dirname(os.path.abspath(__file__))
SNAP_DIR = os.path.join(BASE, "snapshots")
# cropped faces of people who are not enrolled; PHP serves them (student.php?snapshot=<entry_id>)
UNKNOWN_DIR = os.path.abspath(os.path.join(BASE, "..", "..", "storage", "unknown"))
UNKNOWN = "Unknown"

CAMERAS = {1: 0, 2: 1}                # camera number -> device index (swap if reversed)
state = {c: {"jpg": None, "raw": None, "online": False} for c in CAMERAS}
last_seen = {}
COOLDOWN = 30                         # seconds a face must be gone before it's logged again
ALERT_COOLDOWN = 60                   # minimum seconds between automatic alerts (all cameras)
STREAM_FPS = 15                       # video frames processed per second
DETECT_EVERY = 0.1                    # seconds between frames sent to recognition
last_manual = {"t": 0}
last_auto = {"t": 0}
alert_lock = threading.Lock()         # both cameras share the alert timer
encode_lock = threading.Lock()        # dlib: encode one photo at a time


def log_entry(student_no, dist, cam):
    import psycopg2
    try:
        conn = psycopg2.connect(**DB)
        try:
            with conn, conn.cursor() as cur:
                cur.execute("SELECT student_id FROM student_tbl WHERE student_no = %s", (student_no,))
                row = cur.fetchone()
                if row:
                    cur.execute("CALL sp_log_entry(%s, p_confidence => %s::real, p_camera => %s)",
                                (row[0], 1 - dist, f"Camera {cam}"))
        finally:
            conn.close()
    except Exception as e:
        print("could not log entry:", e, flush=True)


def crop_face(frame, box, pad=0.25):
    """cut the face (plus some margin) out of the frame; box is (top, right, bottom, left)"""
    top, right, bottom, left = box
    h, w = frame.shape[:2]
    py, px = int((bottom - top) * pad), int((right - left) * pad)
    crop = frame[max(0, top - py):min(h, bottom + py), max(0, left - px):min(w, right + px)]
    return crop.copy() if crop.size else None


def alert_unknown(photo_path, cam):
    """push an alert to the guard, unless one was just sent"""
    with alert_lock:
        now = time.time()
        if now - last_auto["t"] < ALERT_COOLDOWN:
            return
        last_auto["t"] = now
    notify.send_alert(photo_path,
                      f"Unidentified person at Camera {cam}\n{time.strftime('%b %d, %Y %I:%M:%S %p')}")


def log_unknown(face, cam):
    """save the cropped face in storage/unknown, alert the guard, and log an entry with no student"""
    import psycopg2
    try:
        os.makedirs(UNKNOWN_DIR, exist_ok=True)
        fname = f"{time.strftime('%Y%m%d-%H%M%S')}_cam{cam}.jpg"
        path = os.path.join(UNKNOWN_DIR, fname)
        cv2.imwrite(path, face, [cv2.IMWRITE_JPEG_QUALITY, 92])
        alert_unknown(path, cam)          # before the DB, so a DB error won't block the alert
        conn = psycopg2.connect(**DB)
        try:
            with conn, conn.cursor() as cur:
                cur.execute("CALL sp_log_entry(%s::int, p_snapshot => %s, p_camera => %s)",
                            (None, fname, f"Camera {cam}"))
        finally:
            conn.close()
    except Exception as e:
        print("could not log unknown entry:", e, flush=True)


def record(results, cam, frame):
    now = time.time()
    for box, name, dist in results:
        if name == PENDING:                # not decided yet, do not log anything
            continue
        if name == UNKNOWN:
            # same rule as students: logged once, then again only after the face has been gone COOLDOWN seconds
            if now - last_seen.get((cam, UNKNOWN), 0) > COOLDOWN:
                face = crop_face(frame, box)
                if face is not None:
                    threading.Thread(target=log_unknown, args=(face, cam), daemon=True).start()
            last_seen[(cam, UNKNOWN)] = now
            continue
        if now - last_seen.get((cam, name), 0) > COOLDOWN:
            threading.Thread(target=log_entry, args=(name, dist, cam), daemon=True).start()
        last_seen[(cam, name)] = now


def open_camera(cam):
    cap = cv2.VideoCapture(CAMERAS[cam], cv2.CAP_DSHOW)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
    cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
    return cap


def camera_loop(cam, frame_q, result_q):
    me = state[cam]
    cap = open_camera(cam)
    results = []
    last_frame = last_detect = 0
    while True:
        ok, frame = cap.read()
        if not ok:
            me["online"] = False
            me["raw"] = me["jpg"] = None
            results = []
            cap.release()
            time.sleep(1)
            cap = open_camera(cam)             # so it recovers after replugging
            continue

        now = time.time()
        if now - last_frame < 1 / STREAM_FPS:  # skip extra frames
            continue
        last_frame = now

        me["online"] = True
        me["raw"] = frame.copy()               # clean copy for registration photos

        try:                                   # give the worker a frame if it's free
            if now - last_detect >= DETECT_EVERY and frame_q.empty():
                frame_q.put_nowait(me["raw"])
                last_detect = now
        except Exception:
            pass
        try:                                   # take the newest recognition result
            results = result_q.get_nowait()
        except Exception:
            pass
        else:
            record(results, cam, me["raw"])

        for (top, right, bottom, left), name, dist in results:
            if name == PENDING:
                color, label = (0, 200, 255), "Checking..."
            elif name == UNKNOWN:
                color, label = (0, 0, 255), "Unknown"
            else:
                color, label = (0, 200, 0), f"{name} - Recognized"
            cv2.rectangle(frame, (left, top), (right, bottom), color, 2)
            cv2.putText(frame, f"{label} ({dist:.2f})", (left, top - 8),
                        cv2.FONT_HERSHEY_SIMPLEX, 0.7, color, 2)

        ok, jpg = cv2.imencode(".jpg", frame, [cv2.IMWRITE_JPEG_QUALITY, 70])
        if ok:
            me["jpg"] = jpg.tobytes()


app = Flask(__name__)
CORS(app)


def stream(cam):
    last = None
    while True:
        jpg = state[cam]["jpg"]
        if jpg is None or jpg is last:
            time.sleep(0.02)
            continue
        last = jpg
        yield b"--frame\r\nContent-Type: image/jpeg\r\n\r\n" + jpg + b"\r\n"


@app.get("/video_feed")
def video_feed():
    cam = request.args.get("cam", 1, type=int)
    if cam not in CAMERAS:
        return jsonify(ok=False, error="no such camera"), 404
    return Response(stream(cam), mimetype="multipart/x-mixed-replace; boundary=frame")


@app.get("/api/status")
def status():
    return jsonify(online=state[1]["online"],
                   cameras={c: s["online"] for c, s in state.items()})


@app.post("/api/notify")
def notify_guard():
    if time.time() - last_manual["t"] < 5:          # stops double-click spam
        return jsonify(ok=False, error="wait a few seconds"), 429
    last_manual["t"] = time.time()
    notify.send_alert(None, f"Guard alert (manual)\n{time.strftime('%b %d, %Y %I:%M:%S %p')}")
    return jsonify(ok=True)


@app.get("/api/snapshot")
def snapshot():
    """one clean JPEG from Camera 1, used by registration"""
    frame = state[1]["raw"]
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
    frame_qs = {c: mp.Queue(maxsize=1) for c in CAMERAS}
    result_qs = {c: mp.Queue(maxsize=1) for c in CAMERAS}
    mp.Process(target=worker, args=(frame_qs, result_qs), daemon=True).start()
    for c in CAMERAS:
        threading.Thread(target=camera_loop, args=(c, frame_qs[c], result_qs[c]), daemon=True).start()
    app.run(host="127.0.0.1", port=5000, threaded=True, use_reloader=False)