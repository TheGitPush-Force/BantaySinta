import os, threading, requests
import cv2
from dotenv import load_dotenv
load_dotenv()

TG_TOKEN = os.getenv("TELEGRAM_TOKEN", "")
TG_CHAT_IDS = [c.strip() for c in os.getenv("TELEGRAM_CHAT_IDS", "").split(",") if c.strip()]
NTFY_TOPIC = os.getenv("NTFY_TOPIC", "")
CHANNELS = [c.strip() for c in os.getenv("NOTIFY_CHANNELS", "telegram").split(",") if c.strip()]


def _telegram(photo_path, caption):
    if not TG_TOKEN or not TG_CHAT_IDS:
        print("telegram not configured")
        return
    for chat_id in TG_CHAT_IDS:
        try:
            with open(photo_path, "rb") as f:
                r = requests.post(
                    f"https://api.telegram.org/bot{TG_TOKEN}/sendPhoto",
                    data={"chat_id": chat_id, "caption": caption},
                    files={"photo": f}, timeout=15)
            if not r.ok:
                print("telegram error:", r.text)
        except Exception as e:
            print("telegram error:", e)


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


def _ntfy(photo_path, message):
    if not NTFY_TOPIC:
        print("ntfy not configured")
        return
    url = f"https://ntfy.sh/{NTFY_TOPIC}"
    text = message.replace("\n", " | ")        # headers can't hold newlines
    headers = {"Title": "ALERT! UNIDENTIFIED PERSON", "Priority": "5", "Tags": "warning"}

    small = _shrink(photo_path)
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

    # fallback: text only, so the guard still gets alerted
    try:
        r = requests.post(url, data=text, headers=headers, timeout=15)
        print("ntfy text fallback:", r.status_code)
    except Exception as e:
        print("ntfy error:", e)


SENDERS = {"telegram": _telegram, "ntfy": _ntfy}


def _run(photo_path, message):
    for ch in CHANNELS:
        fn = SENDERS.get(ch)
        if fn:
            print("sending via", ch)
            fn(photo_path, message)
        else:
            print("unknown channel:", ch)


def send_alert(photo_path, caption):
    """runs in a background thread so it never slows down recognition"""
    threading.Thread(target=_run, args=(photo_path, caption), daemon=True).start()