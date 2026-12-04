from __future__ import annotations

import logging
import os
from datetime import datetime, timezone

import pymysql
from flask import Flask, jsonify

app = Flask(__name__)
logging.basicConfig(level=logging.INFO)


def database_status() -> dict[str, object]:
    try:
        connection = pymysql.connect(
            host=os.getenv("DB_HOST", "127.0.0.1"),
            port=int(os.getenv("DB_PORT", "3306")),
            user=os.environ["DB_USER"],
            password=os.environ["DB_PASS"],
            database=os.environ["DB_NAME"],
            connect_timeout=2,
            read_timeout=2,
            write_timeout=2,
        )
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
            cursor.fetchone()
        connection.close()
        return {"status": "ok"}
    except Exception as exc:
        logging.warning("Database health check failed: %s", exc)
        return {"status": "unavailable"}


@app.get("/")
def index():
    db = database_status()
    return jsonify(
        {
            "service": "webapp",
            "status": "ok",
            "database": db["status"],
            "timestamp": datetime.now(timezone.utc).isoformat(),
        }
    )


@app.get("/health")
def health():
    db = database_status()
    code = 200 if db["status"] == "ok" else 503
    return jsonify({"status": "ok" if code == 200 else "degraded", "database": db["status"]}), code
