"""
Resize menu images uploaded under s3://<bucket>/uploads/ and write thumbnails to thumbnails/.

Triggered by S3 ObjectCreated events (serverless requirement for the course lab).
"""

from __future__ import annotations

import io
import logging
import os
import urllib.parse

import boto3
from PIL import Image

logger = logging.getLogger()
logger.setLevel(logging.INFO)

s3 = boto3.client("s3")

THUMB_MAX_SIDE = int(os.environ.get("THUMB_MAX_SIDE", "512"))
THUMB_PREFIX = os.environ.get("THUMB_PREFIX", "thumbnails/")


def lambda_handler(event: dict, _context: object) -> dict:
    bucket = os.environ["BUCKET_NAME"]
    processed: list[str] = []

    for record in event.get("Records", []):
        key = urllib.parse.unquote_plus(record["s3"]["object"]["key"])
        if not key.startswith("uploads/"):
            continue
        if key.endswith("/"):
            continue

        body = s3.get_object(Bucket=bucket, Key=key)["Body"].read()
        image = Image.open(io.BytesIO(body))
        image.thumbnail((THUMB_MAX_SIDE, THUMB_MAX_SIDE))

        buf = io.BytesIO()
        fmt = image.format or "JPEG"
        save_format = "JPEG" if fmt.upper() in {"JPG", "JPEG"} else "PNG"
        image.save(buf, format=save_format, optimize=True)
        buf.seek(0)

        stem = key.removeprefix("uploads/").rsplit(".", 1)[0]
        ext = ".jpg" if save_format == "JPEG" else ".png"
        dest_key = f"{THUMB_PREFIX}{stem}{ext}"

        s3.put_object(
            Bucket=bucket,
            Key=dest_key,
            Body=buf.getvalue(),
            ContentType="image/jpeg" if save_format == "JPEG" else "image/png",
            Metadata={"source-key": key},
        )
        logger.info("thumbnail_written", extra={"source": key, "dest": dest_key})
        processed.append(dest_key)

    return {"thumbnails": processed}