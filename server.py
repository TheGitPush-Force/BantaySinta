import os, time, threading, multiprocessing as mp
import cv2
from flask import Flask, Response, jsonify
from flask_cors import CORS
from recognize import worker          # your recognition process
import notify

BASE = os.path.dirname(os.path.abspath(__file__))
SNAP_DIR = os.path.join(BASE, "snapshots")

state = {"jpg": None, "online": False}
last_manual = {"t": 0}


def camera_loop(frame_q, result_q):
    cap = cv2.VideoCapture(0)
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, 640)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 480)
    cap.set(cv2.CAP_PROP_BUFFERSIZE, 1)
    results = []
    while True:
        ok, frame = cap.read()
        if not ok:
            state["online"] = False
            time.sleep(1)
            continue
        state["online"] = True

        try:                                   # give the worker a frame if it's free
            if frame_q.empty():
                frame_q.put_nowait(frame)
        except Exception:
            pass
        try:                                   # take the newest recognition result
            results = result_q.get_nowait()
        except Exception:
            pass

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
    return jsonify(online=state["online"])


@app.post("/api/notify")
def notify_guard():
    if time.time() - last_manual["t"] < 5:          # stops double-click spam
        return jsonify(ok=False, error="wait a few seconds"), 429
    jpg = state["jpg"]
    if jpg is None:
        return jsonify(ok=False, error="no camera frame"), 503
    last_manual["t"] = time.time()
    os.makedirs(SNAP_DIR, exist_ok=True)
    path = os.path.join(SNAP_DIR, f"manual_{int(time.time())}.jpg")
    with open(path, "wb") as f:
        f.write(jpg)
    notify.send_alert(path, f"Guard alert (manual)\n{time.strftime('%b %d, %Y %I:%M:%S %p')}")
    return jsonify(ok=True)


if __name__ == "__main__":
    mp.freeze_support()
    frame_q, result_q = mp.Queue(maxsize=1), mp.Queue(maxsize=1)
    mp.Process(target=worker, args=(frame_q, result_q), daemon=True).start()
    threading.Thread(target=camera_loop, args=(frame_q, result_q), daemon=True).start()
    app.run(host="0.0.0.0", port=5000, threaded=True, use_reloader=False)