import sys
import cv2
from face_logger import save_face

name = " ".join(sys.argv[1:]).strip() or input("Name: ").strip()

cap = cv2.VideoCapture(0)
cap.set(cv2.CAP_PROP_FRAME_WIDTH, 1280)
cap.set(cv2.CAP_PROP_FRAME_HEIGHT, 720)

saved = 0
msg = "SPACE = take photo, Q = quit"
print(msg)

while True:
    ok, frame = cap.read()
    if not ok:
        print("camera not available")
        break

    view = frame.copy()
    cv2.putText(view, f"{name}: {saved} saved", (10, 30),
                cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
    cv2.putText(view, msg, (10, 60),
                cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 255, 255), 2)
    cv2.imshow("capture face", view)

    key = cv2.waitKey(1) & 0xFF
    if key == ord(" "):
        try:
            path = save_face(frame, name)       # rejects 0 or 2+ faces
            saved += 1
            msg = f"saved {saved}"
            print("saved:", path)
        except ValueError as e:
            msg = str(e)
            print(msg)
    elif key == ord("q"):
        break

cap.release()
cv2.destroyAllWindows()