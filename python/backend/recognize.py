import os, time, traceback
from collections import deque
import cv2, numpy as np

APP_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.abspath(os.path.join(APP_DIR, "../.."))
MODEL = os.path.join(PROJECT_ROOT, "python", "models", "face_detection_yunet_2026may.onnx")

DB = dict(host="localhost", port=5432, dbname="BantaySintaDB",
          user="postgres", password="sam", connect_timeout=3)

THRESHOLD = 0.45             # lower = stricter
SW, SH = 384, 288            # YuNet detection size (multiples of 32)
ENCODE_EVERY = 1.0           # seconds between encodings, per camera
DETECT_CONF = 0.5
RELOAD_EVERY = 30            # seconds, picks up new registrations
TRACK_DISTANCE = 120
TRACK_TIMEOUT = 4.0          # must be longer than the gap between two scans
PENDING = "Checking"         # face seen, but two scans have not agreed yet (not logged)


def load_faces():
    """student numbers + embeddings from the database"""
    import psycopg2
    conn = psycopg2.connect(**DB)
    try:
        cur = conn.cursor()
        cur.execute("""SELECT s.student_no, f.embedding
                       FROM face_tbl f JOIN student_tbl s ON s.student_id = f.student_id""")
        rows = cur.fetchall()
    finally:
        conn.close()
    return [r[0] for r in rows], [np.array(r[1], dtype=float) for r in rows]


def push(q, item):
    """keep only the newest item in the queue"""
    try:
        while True:
            q.get_nowait()
    except Exception:
        pass
    try:
        q.put_nowait(item)
    except Exception:
        pass


def worker(frame_qs, result_qs):
    try:
        run(frame_qs, result_qs)
    except Exception:
        print("WORKER CRASHED:", flush=True)
        traceback.print_exc()


def smooth(tracks, loc, name, dist):
    """only accept a name when the last two scans agree"""
    top, right, bottom, left = loc
    c = ((left + right) / 2, (top + bottom) / 2)
    now = time.time()
    best = None
    for t in tracks:
        if abs(t["c"][0] - c[0]) < TRACK_DISTANCE and abs(t["c"][1] - c[1]) < TRACK_DISTANCE:
            best = t
            break
    if best is None:
        best = {"c": c, "hist": deque(maxlen=2), "seen": now}
        tracks.append(best)
    best["c"], best["seen"] = c, now
    best["hist"].append((name, dist))
    if len(best["hist"]) == 2:
        (n1, d1), (n2, d2) = best["hist"]
        if n1 == n2:                       # two scans agree: a student, or confirmed Unknown
            return n1, (d1 + d2) / 2
    return PENDING, dist                   # first scan or scans disagree: not decided yet


def run(frame_qs, result_qs):
    import face_recognition          # only this process loads dlib

    print("worker started")
    print("model file:", MODEL, "| exists:", os.path.exists(MODEL))

    names, encodings, last_load = [], [], 0
    detector = cv2.FaceDetectorYN.create(MODEL, "", (SW, SH), DETECT_CONF, 0.3, 5000)
    # each camera keeps its own tracking, so faces don't get mixed up
    cams = {c: {"tracks": [], "prev": [], "last_encode": 0} for c in frame_qs}

    def detect(frame):
        h, w = frame.shape[:2]
        fx, fy = w / SW, h / SH
        _, faces = detector.detect(cv2.resize(frame, (SW, SH)))
        boxes = []
        if faces is not None:
            for f in faces:
                x, y, bw, bh = f[:4]
                left, top = max(0, int(x * fx)), max(0, int(y * fy))
                right, bottom = min(w, int((x + bw) * fx)), min(h, int((y + bh) * fy))
                if right > left and bottom > top:
                    boxes.append((top, right, bottom, left))
        return boxes

    def process(cam, frame, s):
        locs = detect(frame)
        prev = s["prev"]
        res = []
        if locs and (time.time() - s["last_encode"] > ENCODE_EVERY or len(locs) != len(prev)):
            s["last_encode"] = time.time()
            encs = face_recognition.face_encodings(cv2.cvtColor(frame, cv2.COLOR_BGR2RGB), locs)
            for loc, enc in zip(locs, encs):
                name, dist = "Unknown", 1.0
                if encodings:
                    d = face_recognition.face_distance(encodings, enc)
                    i = int(np.argmin(d))
                    dist = float(d[i])
                    if dist < THRESHOLD:
                        name = names[i]
                match = name
                name, dist = smooth(s["tracks"], loc, name, dist)
                print(f"cam {cam}: match={match} shown={name} distance={dist:.2f}", flush=True)
                res.append((loc, name, dist))
        elif locs and prev:
            for loc in locs:      # move the box, keep the nearest old label
                cx, cy = (loc[1] + loc[3]) / 2, (loc[0] + loc[2]) / 2
                near = min(prev, key=lambda r: abs((r[0][1] + r[0][3]) / 2 - cx)
                                             + abs((r[0][0] + r[0][2]) / 2 - cy))
                res.append((loc, near[1], near[2]))
        s["tracks"][:] = [t for t in s["tracks"] if time.time() - t["seen"] < TRACK_TIMEOUT]
        s["prev"] = res
        return res

    while True:
        if time.time() - last_load > RELOAD_EVERY:
            last_load = time.time()
            try:
                names, encodings = load_faces()
                print("loaded", len(encodings), "faces", flush=True)
            except Exception as e:
                print("could not load faces:", e, flush=True)

        idle = True
        for cam, q in frame_qs.items():          # take turns between cameras
            try:
                frame = q.get_nowait()
            except Exception:
                continue
            idle = False
            push(result_qs[cam], process(cam, frame, cams[cam]))
        if idle:
            time.sleep(0.01)