import os, threading, requests
import cv2
from dotenv import load_dotenv
load_dotenv()

NTFY_TOPIC = os.getenv("NTFY_TOPIC", "")


def _shrink(path, max_w=480):
    """ntfy cuts the connection on big uploads, so send a small copy"""
    img = cv2.imread(path)
    if img is None:
        return None
    h, w = img.shape[:2]
    if w > max_w:
        img = cv2.resize(img, (max_w, int(h * max_w / w)))
    out = path.rsplit(".", 1)[0] + "_small.jpg"
    cv2.imwrite(out, img, [cv2.IMWRITE_JPEG_QUALITY, 70])
    return out


def _send(photo_path, message, title):
    if not NTFY_TOPIC:
        print("ntfy not configured")
        return
    url = f"https://ntfy.sh/{NTFY_TOPIC}"
    text = message.replace("\n", " | ")        # headers can't hold newlines
    headers = {"Title": title, "Priority": "5", "Tags": "warning"}

    small = _shrink(photo_path) if photo_path else None   # no photo = skip this part
    if small:
        try:
            with open(small, "rb") as f:
                r = requests.put(url, data=f, timeout=20,
                                 headers={**headers, "Filename": "snapshot.jpg", "Message": text})
            if r.ok:
                return
            print("ntfy photo failed:", r.status_code, r.text[:100])
        except Exception as e:
            print("ntfy photo failed:", e)
        finally:
            try:
                os.remove(small)
            except OSError:
                pass

    # text only (also the fallback if a photo upload fails)
    try:
        r = requests.post(url, data=text, headers=headers, timeout=15)
        print("ntfy text:", r.status_code)
    except Exception as e:
        print("ntfy error:", e)


def send_alert(photo_path, caption, title="Guard alert"):
    """photo_path can be None for a text-only alert. Runs in a background thread."""
    threading.Thread(target=_send, args=(photo_path, caption, title), daemon=True).start()