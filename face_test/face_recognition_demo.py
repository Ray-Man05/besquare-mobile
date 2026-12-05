"""
Smart Absence Management - Face Recognition Prototype
======================================================
Folder-based enrollment + live webcam recognition.

Controls while the camera window is focused:
    Q  -> quit
    S  -> save a snapshot of the current annotated frame (debug)
"""

import os
import sys
import time
import pickle
import argparse
from pathlib import Path

import cv2
import numpy as np
import face_recognition


# ---------------------------------------------------------------------------
# CONFIG
# ---------------------------------------------------------------------------
KNOWN_DIR       = Path("known_faces")     # folder with enrollment photos
CACHE_FILE      = Path("encodings.pkl")   # cached embeddings (auto-rebuilt)
TOLERANCE       = 0.6                     # lower = stricter matching
DETECTOR_MODEL  = "hog"                   # "hog" (fast, CPU) or "cnn" (accurate, GPU/CPU)
FRAME_SCALE     = 0.25                    # downscale frames for speed (0.25 = 4x faster)
REBUILD_CACHE   = False                   # force re-embedding of photos


# ---------------------------------------------------------------------------
# ENROLLMENT
# ---------------------------------------------------------------------------
def build_encodings(known_dir: Path, cache_file: Path, force: bool = False):
    """
    Scan known_dir, compute one 128-D embedding per photo, cache to disk.
    Returns (encodings: list[np.ndarray], names: list[str]).
    """
    if cache_file.exists() and not force:
        print(f"[enroll] Loading cached encodings from {cache_file}")
        with open(cache_file, "rb") as f:
            data = pickle.load(f)
        print(f"[enroll] Loaded {len(data['names'])} embeddings.")
        return data["encodings"], data["names"]

    if not known_dir.exists():
        print(f"[enroll] ERROR: folder '{known_dir}' does not exist.")
        print("         Create it and drop one clear frontal photo per student,")
        print("         filename = student name, e.g. 'ahmed_benali.jpg'.")
        sys.exit(1)

    encodings, names = [], []
    photos = sorted(
        [p for p in known_dir.iterdir()
         if p.suffix.lower() in {".jpg", ".jpeg", ".png"}]
    )
    if not photos:
        print(f"[enroll] ERROR: no images found in '{known_dir}'.")
        sys.exit(1)

    print(f"[enroll] Processing {len(photos)} photo(s)...")
    for photo in photos:
        image = face_recognition.load_image_file(str(photo))
        # Detect + embed. model="large" -> 128-D; "small" -> 5 landmarks (faster, less accurate)
        locs = face_recognition.face_locations(image, model=DETECTOR_MODEL)
        if len(locs) == 0:
            print(f"  [skip] {photo.name}: no face detected")
            continue
        if len(locs) > 1:
            print(f"  [warn] {photo.name}: {len(locs)} faces found, using the largest")
            # pick the largest face (closest / most prominent)
            locs.sort(key=lambda r: (r[2]-r[0])*(r[1]-r[3]), reverse=True)
        enc = face_recognition.face_encodings(image, known_face_locations=[locs[0]])[0]
        encodings.append(enc)
        names.append(photo.stem)   # filename without extension
        print(f"  [ok]   {photo.name} -> {photo.stem}")

    with open(cache_file, "wb") as f:
        pickle.dump({"encodings": encodings, "names": names}, f)
    print(f"[enroll] Saved {len(encodings)} embeddings to {cache_file}")
    return encodings, names


# ---------------------------------------------------------------------------
# RECOGNITION
# ---------------------------------------------------------------------------
def recognize_frame(frame_bgr, known_encodings, known_names, tolerance=TOLERANCE):
    """
    Detect + identify faces in a BGR frame.
    Returns list of dicts: {name, confidence, box (top,right,bottom,left)}.
    """
    # 1. Downscale for speed, then upscale coordinates back
    small = cv2.resize(frame_bgr, (0, 0), fx=FRAME_SCALE, fy=FRAME_SCALE)
    rgb_small = cv2.cvtColor(small, cv2.COLOR_BGR2RGB)

    # 2. Detect faces
    boxes_small = face_recognition.face_locations(rgb_small, model=DETECTOR_MODEL)

    # 3. Embed each detected face
    encs_small = face_recognition.face_encodings(rgb_small, known_face_locations=boxes_small)

    results = []
    for (top, right, bottom, left), enc in zip(boxes_small, encs_small):
        # 4. Compare against known embeddings
        if known_encodings:
            distances = face_recognition.face_distance(known_encodings, enc)
            best_idx = int(np.argmin(distances))
            best_dist = float(distances[best_idx])
            if best_dist <= tolerance:
                name = known_names[best_idx]
                # confidence: map distance [0, tolerance] -> [1.0, 0.5]
                confidence = 1.0 - (best_dist / tolerance) * 0.5
            else:
                name = "Unknown"
                confidence = 0.0
        else:
            name, confidence = "Unknown", 0.0

        # 5. Scale box back to original frame size
        inv = 1.0 / FRAME_SCALE
        box = (int(top*inv), int(right*inv), int(bottom*inv), int(left*inv))
        results.append({"name": name, "confidence": confidence, "box": box})
    return results


# ---------------------------------------------------------------------------
# DRAWING
# ---------------------------------------------------------------------------
def draw_results(frame, results):
    for r in results:
        top, right, bottom, left = r["box"]
        name, conf = r["name"], r["confidence"]
        color = (0, 200, 0) if name != "Unknown" else (0, 0, 220)
        cv2.rectangle(frame, (left, top), (right, bottom), color, 2)
        label = f"{name}  {conf:.2f}" if name != "Unknown" else "Unknown"
        cv2.rectangle(frame, (left, bottom - 22), (right, bottom), color, -1)
        cv2.putText(frame, label, (left + 4, bottom - 6),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.55, (255, 255, 255), 1, cv2.LINE_AA)
    return frame


# ---------------------------------------------------------------------------
# MAIN
# ---------------------------------------------------------------------------
def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--rebuild", action="store_true", help="force re-embed photos")
    parser.add_argument("--camera", type=int, default=0, help="camera index")
    parser.add_argument("--tolerance", type=float, default=TOLERANCE)
    args = parser.parse_args()

    print("=" * 60)
    print(" Smart Absence Management - Face Recognition Prototype")
    print("=" * 60)

    known_encodings, known_names = build_encodings(
        KNOWN_DIR, CACHE_FILE, force=args.rebuild or REBUILD_CACHE
    )
    print(f"[ready] {len(known_names)} student(s) enrolled: {known_names}")

    cap = cv2.VideoCapture(args.camera)
    if not cap.isOpened():
        print(f"[error] Could not open camera index {args.camera}")
        sys.exit(1)

    fps_t0, fps_count, fps = time.time(), 0, 0.0
    print("[ready] Press Q in the window to quit, S to save a snapshot.")

    while True:
        ok, frame = cap.read()
        if not ok:
            print("[error] Camera read failed.")
            break

        results = recognize_frame(frame, known_encodings, known_names, args.tolerance)
        frame = draw_results(frame, results)

        # FPS counter
        fps_count += 1
        if time.time() - fps_t0 >= 1.0:
            fps = fps_count / (time.time() - fps_t0)
            fps_t0, fps_count = time.time(), 0
        cv2.putText(frame, f"FPS {fps:.1f}", (10, 25),
                    cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 0), 2)

        cv2.imshow("Face Recognition - Smart Absence", frame)

        key = cv2.waitKey(1) & 0xFF
        if key == ord("q"):
            break
        elif key == ord("s"):
            snap = f"snapshot_{int(time.time())}.jpg"
            cv2.imwrite(snap, frame)
            print(f"[snap] Saved {snap}")

    cap.release()
    cv2.destroyAllWindows()


if __name__ == "__main__":
    main()