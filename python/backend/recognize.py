import os, time, traceback
from collections import deque, Counter
import cv2, numpy as np

APP_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.abspath(os.path.join(APP_DIR, "../.."))
MODEL = os.path.join(PROJECT_ROOT, "python", "models", "face_detection_yunet_2026may.onnx")
KNOWN_DIR = os.path.join(PROJECT_ROOT, "python", "data", "known_faces")

THRESHOLD = 0.50
SW, SH = 384, 288            # YuNet detection size (multiples of 32)
ENCODE_EVERY = 1.0           # seconds between encodings (try 2.0 if still slow)
DETECT_CONF = 0.5            # lower = detects more, higher = stricter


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


def worker(frame_q, result_q):
    try:
        run(frame_q, result_q)
    except Exception:
        print("WORKER CRASHED:")
        traceback.print_exc()


def run(frame_q, result_q):
    import face_recognition          # only this process loads dlib

    print("worker started")
    print("model file:", MODEL, "| exists:", os.path.exists(MODEL))
    print("known faces folder:", KNOWN_DIR, "| exists:", os.path.isdir(KNOWN_DIR))
    os.makedirs(KNOWN_DIR, exist_ok=True)

    # ---- load reference faces ----
    names, encodings = [], []
    for f in os.listdir(KNOWN_DIR):
        if not f.lower().endswith((".jpg", ".jpeg", ".png")):
            continue
        img = face_recognition.load_image_file(os.path.join(KNOWN_DIR, f))
        found = face_recognition.face_encodings(img, num_jitters=10)
        if not found:
            print("no face found in", f)
            continue
        names.append(os.path.splitext(f)[0].split("_")[0])
        encodings.append(found[0])
    print("loaded", len(encodings), "faces", flush=True)

    detector = cv2.FaceDetectorYN.create(MODEL, "", (SW, SH), DETECT_CONF, 0.3, 5000)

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

    tracks = []

    def smooth(loc, name, dist):
        top, right, bottom, left = loc
        c = ((left + right) / 2, (top + bottom) / 2)
        now = time.time()
        best = None
        for t in tracks:
            if abs(t["c"][0] - c[0]) < 60 and abs(t["c"][1] - c[1]) < 60:
                best = t
                break
        if best is None:
            best = {"c": c, "hist": deque(maxlen=5), "seen": now}
            tracks.append(best)
        best["c"], best["seen"] = c, now
        best["hist"].append((name, dist))
        votes = Counter(n for n, _ in best["hist"] if n != "Unknown")
        if votes:
            n, count = votes.most_common(1)[0]
            if count >= 2:
                ds = [d for nn, d in best["hist"] if nn == n]
                return n, sum(ds) / len(ds)
        return "Unknown", dist

    prev, last_encode = [], 0
    while True:
        frame = frame_q.get()
        if frame is None:
            break
        t0 = time.time()
        locs = detect(frame)
        do_encode = bool(locs) and (time.time() - last_encode > ENCODE_EVERY
                                    or len(locs) != len(prev))
        res = []
        if do_encode:
            last_encode = time.time()
            encs = face_recognition.face_encodings(
                cv2.cvtColor(frame, cv2.COLOR_BGR2RGB), locs)
            for loc, enc in zip(locs, encs):
                name, dist = "Unknown", 1.0
                if encodings:
                    d = face_recognition.face_distance(encodings, enc)
                    i = int(np.argmin(d))
                    dist = float(d[i])
                    if dist < THRESHOLD:
                        name = names[i]
                name, dist = smooth(loc, name, dist)
                res.append((loc, name, dist))
        elif locs and prev:
            for loc in locs:      # move the box, keep the nearest old label
                cx, cy = (loc[1] + loc[3]) / 2, (loc[0] + loc[2]) / 2
                near = min(prev, key=lambda r: abs((r[0][1] + r[0][3]) / 2 - cx)
                                             + abs((r[0][0] + r[0][2]) / 2 - cy))
                res.append((loc, near[1], near[2]))

        tracks[:] = [t for t in tracks if time.time() - t["seen"] < 0.7]
        prev = res
        push(result_q, res)
        print(f"pass: {time.time() - t0:.2f}s faces={len(locs)} {'(encoded)' if do_encode else ''}", flush=True)