"""Identify the JPEG sequence used by the publisher and recorded in run metadata."""

import hashlib
import json
from pathlib import Path


def image_paths(directory: str | Path) -> list[Path]:
    paths = sorted(path for path in Path(directory).glob("*.jpg") if not path.name.startswith("."))
    if not paths:
        raise ValueError(f"No .jpg images found in dataset: {directory}")
    return paths


def fingerprint(directory: str | Path) -> dict[str, str | int]:
    """SHA-256 of the ordered (filename, SHA-256 of contents) JSON records."""
    records = []
    for path in image_paths(directory):
        digest = hashlib.sha256()
        with path.open("rb") as image:
            for chunk in iter(lambda: image.read(1024 * 1024), b""):
                digest.update(chunk)
        records.append((path.name, digest.hexdigest()))
    return {
        "schema": "ordered-jpeg-sha256-v1",
        "image_count": len(records),
        "sha256": hashlib.sha256(json.dumps(records, separators=(",", ":")).encode("utf-8")).hexdigest(),
    }
