import os, re
import cv2, numpy as np

APP_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.abspath(os.path.join(APP_DIR, "../.."))
KNOWN_FACES_DIR = os.path.join(PROJECT_ROOT, "python", "data", "known_faces")
MAX_WIDTH = 1000          # big phone photos are shrunk so loading stays fast


def _clean(name):
    # "_" separates the name from the photo number in recognize_mp.py, so keep it out of names
    return re.sub(r"[^A-Za-z0-9]+", "-", name.strip()).strip("-")


def _to_bgr(image):
    """file path (str), raw bytes, or a BGR frame -> BGR frame, shrunk to MAX_WIDTH"""
    if isinstance(image, str):
        img = cv2.imread(image)
    elif isinstance(image, (bytes, bytearray)):
        img = cv2.imdecode(np.frombuffer(image, np.uint8), cv2.IMREAD_COLOR)
    else:
        img = image
    if img is None:
        raise ValueError("could not read the image")

    h, w = img.shape[:2]
    if w > MAX_WIDTH:
        img = cv2.resize(img, (MAX_WIDTH, int(h * MAX_WIDTH / w)))
    return img


def encode_face(image):
    """
    image: file path (str), raw bytes, or a BGR numpy frame
    returns the face embedding as a list of 128 floats
            (PHP stores this in face_tbl.embedding)
    raises ValueError if the photo has no face or more than one face
    """
    import face_recognition              # loaded here so importing this file stays fast

    img = _to_bgr(image)
    rgb = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)

    locs = face_recognition.face_locations(rgb)
    if len(locs) != 1:
        raise ValueError(f"need exactly 1 face in the photo, found {len(locs)}")

    # num_jitters=10 matches how recognize.py encodes the reference faces
    enc = face_recognition.face_encodings(rgb, locs, num_jitters=10)[0]
    return [float(x) for x in enc]


def save_face(image, name, check_face=True):
    """
    image: file path (str), raw bytes, or a BGR numpy frame
    name:  person's name, e.g. "Juan Dela Cruz"
    returns the saved file path, or raises ValueError
    """
    img = _to_bgr(image)

    base = _clean(name)
    if not base:
        raise ValueError("name is empty")

    if check_face:                       # reject photos with no face or several faces
        import face_recognition
        n = len(face_recognition.face_locations(cv2.cvtColor(img, cv2.COLOR_BGR2RGB)))
        if n != 1:
            raise ValueError(f"need exactly 1 face in the photo, found {n}")

    os.makedirs(KNOWN_FACES_DIR, exist_ok=True)
    path = os.path.join(KNOWN_FACES_DIR, f"{base}.jpg")
    n = 1
    while os.path.exists(path):          # Juan.jpg, Juan_2.jpg, Juan_3.jpg ...
        n += 1
        path = os.path.join(KNOWN_FACES_DIR, f"{base}_{n}.jpg")

    cv2.imwrite(path, img, [cv2.IMWRITE_JPEG_QUALITY, 92])
    return path


if __name__ == "__main__":
    import sys
    if len(sys.argv) != 3:
        sys.exit('usage: python face_logger.py photo.jpg "Juan Dela Cruz"')
    print("saved:", save_face(sys.argv[1], sys.argv[2]))