"""Download the YuNet and SFace ONNX models into ai-service/models/."""

from __future__ import annotations

import hashlib
import os
import tempfile
import urllib.request
from pathlib import Path

MODELS_DIR = Path(__file__).resolve().parent.parent / "models"
ZOO = "https://github.com/opencv/opencv_zoo/raw/main/models"

# name -> (url, sha256)
MODELS = {
    "face_detection_yunet_2023mar.onnx": (
        f"{ZOO}/face_detection_yunet/face_detection_yunet_2023mar.onnx",
        "8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4",
    ),
    "face_recognition_sface_2021dec.onnx": (
        f"{ZOO}/face_recognition_sface/face_recognition_sface_2021dec.onnx",
        "0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79",
    ),
}


def sha256_of(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def fetch(name: str, url: str, expected: str) -> None:
    target = MODELS_DIR / name
    if target.is_file() and sha256_of(target) == expected:
        print(f"{name}: ok")
        return

    print(f"{name}: downloading")
    fd, tmp_name = tempfile.mkstemp(dir=MODELS_DIR, suffix=".part")
    tmp = Path(tmp_name)
    try:
        with os.fdopen(fd, "wb") as out, urllib.request.urlopen(url) as response:
            out.write(response.read())
        if sha256_of(tmp) != expected:
            raise SystemExit(f"{name}: SHA-256 mismatch, download discarded")
        tmp.replace(target)
    finally:
        tmp.unlink(missing_ok=True)
    print(f"{name}: saved")


def main() -> None:
    MODELS_DIR.mkdir(exist_ok=True)
    for name, (url, expected) in MODELS.items():
        fetch(name, url, expected)


if __name__ == "__main__":
    main()
