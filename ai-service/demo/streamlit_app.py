from __future__ import annotations

import hashlib
import json
import os
import sys
import tempfile
import threading
import time
from pathlib import Path
from typing import Any

import cv2
import httpx
import numpy as np
import streamlit as st

# Streamlit puts the script's directory on sys.path, not the project root.
SERVICE_ROOT = Path(__file__).resolve().parent.parent
if str(SERVICE_ROOT) not in sys.path:
    sys.path.insert(0, str(SERVICE_ROOT))

DEFAULT_BASE = os.getenv("AI_BASE_URL", "http://127.0.0.1:8000").rstrip("/")
REGISTRY_PATH = Path(__file__).resolve().parent / "registry.json"
MAX_FRAMES = 8
IMAGE_TYPES = ["jpg", "jpeg", "png", "webp"]
VIDEO_TYPES = ["mp4", "mov", "avi", "mkv", "webm", "m4v"]


def _env_float(name: str, default: float) -> float:
    try:
        return float(os.getenv(name, default))
    except ValueError:
        return default


MATCH_DISTANCE = _env_float("AI_MATCH_DISTANCE", 1.05)


# --------------------------------------------------------------------------- #
# Backend
# --------------------------------------------------------------------------- #
def ping(base: str, timeout: float = 0.5) -> bool:
    try:
        return httpx.get(f"{base}/health", timeout=timeout).status_code == 200
    except httpx.HTTPError:
        return False


@st.cache_resource(show_spinner=False)
def start_local_api() -> tuple[bool, str]:
    """Start uvicorn in a daemon thread when nothing answers on port 8000."""
    if ping(DEFAULT_BASE):
        return True, "already running"
    try:
        import uvicorn

        from app.main import create_app
    except Exception as exc:
        return False, f"Could not import the service: {exc}"

    try:
        server = uvicorn.Server(
            uvicorn.Config(
                create_app(), host="127.0.0.1", port=8000, log_level="warning"
            )
        )
        threading.Thread(target=server.run, daemon=True, name="ai-api").start()
    except Exception as exc:
        return False, f"Could not start uvicorn: {exc}"

    for _ in range(40):
        if ping(DEFAULT_BASE):
            return True, "started locally"
        time.sleep(0.25)
    return False, "Timed out waiting for /health; port 8000 may already be in use."


def request(method: str, path: str, **kwargs: Any) -> httpx.Response | None:
    base = st.session_state.get("base_url", DEFAULT_BASE).rstrip("/")
    key = st.session_state.get("api_key", "")
    headers = {"X-API-Key": key} if key else {}
    try:
        return httpx.request(
            method, f"{base}{path}", headers=headers, timeout=180, **kwargs
        )
    except httpx.HTTPError as exc:
        st.error(f"Cannot reach {base}: {exc}")
        return None


def show(response: httpx.Response) -> dict[str, Any]:
    try:
        payload = response.json()
    except ValueError:
        st.error("The API returned a non-JSON response.")
        st.code(response.text)
        return {}
    if response.status_code >= 400:
        st.error(payload.get("detail", "Request failed"))
        if payload.get("code"):
            st.caption(f"code: `{payload['code']}`")
    with st.expander("Raw response", expanded=response.status_code >= 400):
        st.json(payload)
    return payload


def health_info(base: str) -> dict[str, Any] | None:
    try:
        response = httpx.get(f"{base}/health", timeout=2)
        return response.json() if response.status_code == 200 else None
    except (httpx.HTTPError, ValueError):
        return None


# --------------------------------------------------------------------------- #
# Demo identity (the name never leaves this app)
# --------------------------------------------------------------------------- #
def demo_uid(name: str) -> str:
    digest = hashlib.sha256(name.strip().lower().encode("utf-8")).hexdigest()[:12]
    return f"u_demo_{digest}"


def load_people() -> dict[str, str]:
    try:
        raw = json.loads(REGISTRY_PATH.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return {
        str(name): str(uid)
        for name, uid in raw.items()
        if isinstance(name, str) and isinstance(uid, str)
    }


def save_people(people: dict[str, str]) -> None:
    try:
        REGISTRY_PATH.write_text(json.dumps(people, indent=2), encoding="utf-8")
    except OSError:
        pass


# --------------------------------------------------------------------------- #
# Media helpers
# --------------------------------------------------------------------------- #
def decode_image(data: bytes) -> np.ndarray | None:
    image = cv2.imdecode(np.frombuffer(data, np.uint8), cv2.IMREAD_COLOR)
    return image if image is not None and image.size else None


def encode_jpeg(image: np.ndarray, max_side: int = 1280) -> tuple[bytes | None, np.ndarray]:
    height, width = image.shape[:2]
    if max(height, width) > max_side:
        scale = max_side / max(height, width)
        image = cv2.resize(
            image, (max(1, int(width * scale)), max(1, int(height * scale)))
        )
    ok, buffer = cv2.imencode(
        ".jpg", image, [int(cv2.IMWRITE_JPEG_QUALITY), 85]
    )
    return (buffer.tobytes() if ok else None), image


def video_frames(data: bytes, limit: int) -> list[np.ndarray]:
    """Sample up to `limit` frames evenly across a video."""
    handle = tempfile.NamedTemporaryFile(delete=False, suffix=".mp4")
    handle.write(data)
    handle.close()

    capture = cv2.VideoCapture(handle.name)
    frames: list[np.ndarray] = []
    try:
        if not capture.isOpened():
            return []
        total = int(capture.get(cv2.CAP_PROP_FRAME_COUNT) or 0)
        if total > 0:
            step = max(1, total // limit)
            for index in range(limit):
                position = index * step
                if position >= total:
                    break
                capture.set(cv2.CAP_PROP_POS_FRAMES, position)
                ok, frame = capture.read()
                if ok and frame is not None:
                    frames.append(frame)
        else:
            while len(frames) < limit:
                ok, frame = capture.read()
                if not ok:
                    break
                frames.append(frame)
    finally:
        capture.release()
        os.unlink(handle.name)

    return frames


def collect_frames(images: list, video: Any) -> tuple[list[dict[str, Any]], list[str]]:
    frames: list[dict[str, Any]] = []
    notes: list[str] = []

    for file in images or []:
        image = decode_image(file.getvalue())
        if image is None:
            notes.append(f"{file.name}: could not decode")
            continue
        data, processed = encode_jpeg(image)
        if data:
            frames.append({"label": file.name, "data": data, "image": processed})

    if video is not None and len(frames) < MAX_FRAMES:
        remaining = MAX_FRAMES - len(frames)
        extracted = video_frames(video.getvalue(), remaining)
        if not extracted:
            notes.append(
                "The video could not be read; try an MP4/H.264 file."
            )
        for index, frame in enumerate(extracted):
            data, processed = encode_jpeg(frame)
            if data:
                frames.append(
                    {
                        "label": f"video frame {index + 1}",
                        "data": data,
                        "image": processed,
                    }
                )

    if len(frames) > MAX_FRAMES:
        notes.append(f"Only the first {MAX_FRAMES} frames are sent (API limit).")
        frames = frames[:MAX_FRAMES]
    return frames, notes


def annotate(
    image: np.ndarray,
    detections: list[dict[str, Any]],
    names_by_uid: dict[str, str],
    accepted_ids: set[str],
) -> np.ndarray:
    canvas = image.copy()
    for detection in detections:
        box = detection["box"]
        candidates = detection["candidates"]
        best = candidates[0] if candidates else None

        if best is None or best["distance"] > MATCH_DISTANCE:
            label, color = "unknown", (40, 40, 220)
        else:
            label = names_by_uid.get(best["studentId"], best["studentId"])
            color = (40, 160, 40) if best["studentId"] in accepted_ids else (0, 150, 255)

        cv2.rectangle(
            canvas,
            (box["left"], box["top"]),
            (box["right"], box["bottom"]),
            color,
            3,
        )
        text = label.encode("ascii", "replace").decode()
        cv2.putText(
            canvas,
            text,
            (box["left"], max(26, box["top"] - 10)),
            cv2.FONT_HERSHEY_SIMPLEX,
            0.9,
            color,
            2,
            cv2.LINE_AA,
        )
    return cv2.cvtColor(canvas, cv2.COLOR_BGR2RGB)


# --------------------------------------------------------------------------- #
# UI
# --------------------------------------------------------------------------- #
def main() -> None:
    st.set_page_config(page_title="Face check-in demo", page_icon="🙂", layout="wide")

    if "people" not in st.session_state:
        st.session_state.people = load_people()
    if "base_url" not in st.session_state:
        st.session_state.base_url = DEFAULT_BASE

    people: dict[str, str] = st.session_state.people
    names_by_uid = {uid: name for name, uid in people.items()}

    with st.sidebar:
        st.header("Connection")
        base = st.text_input("API base URL", key="base_url").rstrip("/")
        st.text_input("X-API-Key (optional)", key="api_key", type="password")

        if base == DEFAULT_BASE:
            with st.spinner("Starting local API…"):
                ready, detail = start_local_api()
        else:
            ready, detail = ping(base), "manual URL"

        if ready:
            st.success("API connected")
            info = health_info(base)
            if info:
                st.caption(
                    f"{info.get('modelVersion')} · "
                    f"{info.get('templatesLoaded', 0)} templates"
                )
        else:
            st.error("API not reachable")
            st.caption(detail)
            st.caption(
                "Or start it manually: `uv run uvicorn app.main:create_app --factory --port 8000`"
            )

        if st.button("Retry connection"):
            start_local_api.clear()
            st.rerun()

        st.divider()
        st.subheader("People")
        if people:
            for name in sorted(people):
                st.caption(f"• {name}")
        else:
            st.caption("No one enrolled yet.")
        st.caption("Names stay in this demo. The API only sees anonymous ids.")

    st.title("Face check-in demo")
    st.caption(
        "Add a face once with a name, then upload photos or a video to see who "
        "is recognized. Nothing is written to attendance."
    )

    add_tab, recognize_tab, people_tab = st.tabs(
        ["1 · Add a face", "2 · Recognize", "3 · People"]
    )

    # ------------------------------------------------------------------ #
    # Add a face
    # ------------------------------------------------------------------ #
    with add_tab:
        st.subheader("Add a face")
        st.caption(
            "One good photo is enough for the demo (it is sent twice to meet the "
            "API minimum of two usable photos). Re-adding a name replaces their templates."
        )

        with st.form("enroll_form"):
            left, middle = st.columns(2)
            name = left.text_input("Name", placeholder="e.g. Dictator")
            consent = middle.text_input("Consent version", value="v1")
            photos = st.file_uploader(
                "Photos",
                type=IMAGE_TYPES,
                accept_multiple_files=True,
                key="enroll_photos",
            )
            submitted = st.form_submit_button("Add face", type="primary")

        if photos:
            st.image(
                [file.getvalue() for file in photos],
                caption=[file.name for file in photos],
                width=140,
            )

        if submitted:
            clean_name = name.strip()
            if not clean_name:
                st.warning("Enter a name.")
            elif not photos:
                st.warning("Choose at least one photo.")
            else:
                uploads = photos if len(photos) > 1 else [photos[0], photos[0]]
                response = request(
                    "POST",
                    "/face/enroll",
                    data={
                        "studentId": demo_uid(clean_name),
                        "consentVersion": consent,
                    },
                    files=[
                        ("images", (file.name, file.getvalue(), file.type or "image/png"))
                        for file in uploads
                    ],
                )
                if response is not None:
                    payload = show(response)
                    if response.status_code == 200:
                        uid = demo_uid(clean_name)
                        for existing in [
                            key for key, value in people.items() if value == uid
                        ]:
                            del people[existing]
                        people[clean_name] = uid
                        save_people(people)
                        st.success(f"Added **{clean_name}**.")
                        cols = st.columns(2)
                        cols[0].metric("Templates", payload["templateCount"])
                        cols[1].metric("Photos used", payload["accepted"])
                        st.dataframe(
                            payload["items"], hide_index=True, use_container_width=True
                        )

    # ------------------------------------------------------------------ #
    # Recognize
    # ------------------------------------------------------------------ #
    with recognize_tab:
        st.subheader("Who is in these photos or this video?")
        st.caption(
            "Videos are sampled up to 8 frames; audio is ignored. "
            f"Names are proposed only under distance {MATCH_DISTANCE:.2f}."
        )

        if not people:
            st.info("Add at least one face first.")
        else:
            with st.form("recognize_form"):
                images = st.file_uploader(
                    "Photos",
                    type=IMAGE_TYPES,
                    accept_multiple_files=True,
                    key="scan_photos",
                )
                video = st.file_uploader(
                    "Video",
                    type=VIDEO_TYPES,
                    key="scan_video",
                )
                recognize = st.form_submit_button("Recognize", type="primary")

            if recognize:
                frames, notes = collect_frames(images, video)
                for note in notes:
                    st.warning(note)

                if not frames:
                    st.warning("Add photos, a video, or both first.")
                else:
                    response = request(
                        "POST",
                        "/face/scan",
                        data={
                            "sessionId": "demo-session",
                            "classId": "demo-class",
                            "studentIds": json.dumps(list(people.values())),
                        },
                        files=[
                            ("frames", (frame["label"], frame["data"], "image/jpeg"))
                            for frame in frames
                        ],
                    )
                    if response is not None:
                        payload = show(response)
                        if response.status_code == 200:
                            proposals = payload["proposals"]
                            accepted_ids = {
                                item["studentId"]
                                for item in proposals
                                if item["accepted"]
                            }
                            unknown = sum(
                                1
                                for detection in payload["detections"]
                                if not detection["candidates"]
                                or detection["candidates"][0]["distance"]
                                > MATCH_DISTANCE
                            )

                            cols = st.columns(3)
                            cols[0].metric("Recognized", len(accepted_ids))
                            cols[1].metric("Faces found", len(payload["detections"]))
                            cols[2].metric("Frames used", payload["framesProcessed"])

                            if accepted_ids:
                                st.success(
                                    "Recognized: "
                                    + ", ".join(
                                        sorted(
                                            names_by_uid.get(uid, uid)
                                            for uid in accepted_ids
                                        )
                                    )
                                    + ". The teacher still confirms attendance."
                                )
                            else:
                                st.info("No one passed the confidence gates.")
                            if unknown:
                                st.warning(f"{unknown} face(s) are unknown.")

                            if proposals:
                                st.dataframe(
                                    [
                                        {
                                            "Name": names_by_uid.get(
                                                item["studentId"], item["studentId"]
                                            ),
                                            "Accepted": item["accepted"],
                                            "Hits": item["hits"],
                                            "Distance": round(
                                                item["bestDistance"], 3
                                            ),
                                            "Margin": round(item["margin"], 3),
                                        }
                                        for item in proposals
                                    ],
                                    hide_index=True,
                                    use_container_width=True,
                                )

                            if payload["framesRejected"]:
                                st.warning("Some frames were skipped.")
                                st.dataframe(
                                    payload["framesRejected"],
                                    hide_index=True,
                                    use_container_width=True,
                                )

                            by_frame: dict[int, list[dict[str, Any]]] = {}
                            for detection in payload["detections"]:
                                by_frame.setdefault(
                                    detection["frameIndex"], []
                                ).append(detection)

                            gallery = st.columns(3)
                            for index, frame in enumerate(frames):
                                gallery[index % 3].image(
                                    annotate(
                                        frame["image"],
                                        by_frame.get(index, []),
                                        names_by_uid,
                                        accepted_ids,
                                    ),
                                    caption=frame["label"],
                                    use_container_width=True,
                                )

    # ------------------------------------------------------------------ #
    # People
    # ------------------------------------------------------------------ #
    with people_tab:
        st.subheader("Enrolled people")
        if not people:
            st.info("No one enrolled yet.")
        else:
            st.dataframe(
                [
                    {"Name": name, "studentId": uid}
                    for name, uid in sorted(people.items())
                ],
                hide_index=True,
                use_container_width=True,
            )

            selected = st.selectbox("Select a person", sorted(people))
            left, right = st.columns(2)
            with left:
                if st.button("Check templates"):
                    response = request("GET", f"/face/{people[selected]}")
                    if response is not None:
                        payload = show(response)
                        if response.status_code == 200:
                            st.metric(
                                "Templates",
                                payload["templateCount"],
                                "enrolled"
                                if payload["enrolled"]
                                else "not enrolled",
                                delta_color="off",
                            )
            with right:
                confirm = st.checkbox("Confirm deletion")
                if st.button("Delete", disabled=not confirm):
                    response = request("DELETE", f"/face/{people[selected]}")
                    if response is not None and response.status_code == 200:
                        payload = show(response)
                        del people[selected]
                        save_people(people)
                        st.success(f"Deleted {payload['deleted']} template(s).")
                        st.rerun()


if __name__ == "__main__":
    main()
