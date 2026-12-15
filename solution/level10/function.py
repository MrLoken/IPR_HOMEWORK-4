"""HTTP entry point for Cloud Functions. Package with common.py and requirements.txt."""

import base64
import json
import uuid
from functools import lru_cache

from botocore.exceptions import BotoCoreError, ClientError

from common import create_clients, missing_object, now, settings_from_env, validate_input


@lru_cache(maxsize=1)
def services():
    settings = settings_from_env()
    sqs, s3 = create_clients()
    return settings, sqs, s3


def reply(status, body):
    return {
        "statusCode": status,
        "headers": {"Content-Type": "application/json", "Cache-Control": "no-store"},
        "body": json.dumps(body, ensure_ascii=False),
    }


def handler(event, context):
    method = event.get("httpMethod")
    path = event.get("path") or event.get("url", "").split("?", 1)[0]
    if method == "GET" and path == "/health":
        return reply(200, {"status": "ok"})

    if method == "POST" and path == "/tasks":
        body = event.get("body") or ""
        if not isinstance(body, str) or len(body) > 24 * 1024:
            return reply(413, {"error": "request_too_large"})
        try:
            raw = base64.b64decode(body, validate=True) if event.get("isBase64Encoded") else body.encode()
            if len(raw) > 16 * 1024:
                return reply(413, {"error": "request_too_large"})
            text, delay = validate_input(json.loads(raw))
        except ValueError:
            return reply(400, {"error": "invalid_task"})
        task = {"task_id": uuid.uuid4().hex, "text": text, "delay_seconds": delay, "created_at": now()}
        try:
            settings, sqs, _ = services()
            sqs.send_message(QueueUrl=settings.queue_url, MessageBody=json.dumps(task, ensure_ascii=False))
        except (BotoCoreError, ClientError, ValueError):
            return reply(503, {"error": "queue_unavailable"})
        return reply(202, {"task_id": task["task_id"], "status": "accepted"})

    if method == "GET" and path.startswith("/tasks/"):
        try:
            task_id = uuid.UUID(path.removeprefix("/tasks/")).hex
        except ValueError:
            return reply(400, {"error": "invalid_task_id"})
        try:
            settings, _, s3 = services()
            response = s3.get_object(Bucket=settings.result_bucket, Key=settings.result_key(task_id))
            with response["Body"] as stream:
                return reply(200, json.load(stream))
        except ClientError as error:
            if missing_object(error):
                return reply(404, {"task_id": task_id, "status": "not_ready_or_unknown"})
            return reply(503, {"error": "storage_unavailable"})
        except (BotoCoreError, ValueError):
            return reply(503, {"error": "storage_unavailable"})

    return reply(404, {"error": "not_found"})
