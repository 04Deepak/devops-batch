"""A tiny notes API: the application this batch ships to Kubernetes.

Three routes, one table, no cleverness. Students read this file on day 5
and deploy it on day 15, so it stays small enough to read in one sitting.

Configuration comes from the environment, which is the whole point of it:
  DATABASE_URL  postgresql://user:password@host:5432/dbname   (required)
  PORT          the port to listen on                         (default 8080)
"""
import os
import sys

import psycopg
from flask import Flask, jsonify, request

DEFAULT_PORT = 8080


def database_url():
    """The connection string, or a message a human can act on."""
    url = os.environ.get("DATABASE_URL")
    if not url:
        raise RuntimeError(
            "DATABASE_URL is not set. This app needs a Postgres connection "
            "string, for example "
            "postgresql://notes:secret@localhost:5432/notes"
        )
    return url


def create_table_if_absent(url):
    with psycopg.connect(url) as conn:
        conn.execute(
            "CREATE TABLE IF NOT EXISTS notes ("
            "id SERIAL PRIMARY KEY, "
            "text TEXT NOT NULL, "
            "created_at TIMESTAMPTZ NOT NULL DEFAULT now())"
        )


def create_app():
    url = database_url()
    create_table_if_absent(url)
    app = Flask(__name__)

    @app.get("/health")
    def health():
        return jsonify({"status": "ok"})

    @app.get("/notes")
    def list_notes():
        with psycopg.connect(url) as conn:
            rows = conn.execute(
                "SELECT id, text, created_at FROM notes ORDER BY id"
            ).fetchall()
        return jsonify(
            [
                {"id": row[0], "text": row[1], "created_at": row[2].isoformat()}
                for row in rows
            ]
        )

    @app.post("/notes")
    def add_note():
        body = request.get_json(silent=True) or {}
        text = body.get("text")
        if not text:
            return jsonify({"error": "text is required"}), 400
        with psycopg.connect(url) as conn:
            row = conn.execute(
                "INSERT INTO notes (text) VALUES (%s) RETURNING id", (text,)
            ).fetchone()
        return jsonify({"id": row[0], "text": text}), 201

    return app


if __name__ == "__main__":
    try:
        application = create_app()
    except RuntimeError as problem:
        print(f"startup failed: {problem}", file=sys.stderr)
        sys.exit(1)
    port = int(os.environ.get("PORT", DEFAULT_PORT))
    application.run(host="0.0.0.0", port=port)
