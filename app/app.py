"""A tiny notes app: the application this batch ships to Kubernetes.

A page you can open, a JSON API underneath it, one table, no cleverness.
Students read this file on day 5 and deploy it on day 15, so it stays small
enough to read in one sitting.

The page is plain server-rendered HTML with no JavaScript and no CDN, so it
works on classroom wifi and shows the name of the container serving it, which
is how three replicas stop being an abstraction.

Configuration comes from the environment, which is the whole point of it:
  DATABASE_URL  postgresql://user:password@host:5432/dbname   (required)
  PORT          the port to listen on                         (default 8080)
"""
import html
import os
import socket
import sys

import psycopg
from flask import Flask, jsonify, redirect, request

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


PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<title>notes</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>
:root { color-scheme: light dark; }
body {
  font-family: ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif;
  max-width: 40rem; margin: 0 auto; padding: 2.5rem 1.25rem; line-height: 1.5;
}
h1 { font-size: 2.25rem; margin: 0 0 0.25rem; letter-spacing: -0.02em; }
.served-by { font-size: 0.8rem; opacity: 0.65; margin: 0 0 2rem; }
.served-by code {
  background: #8881; padding: 0.1rem 0.35rem; border-radius: 0.25rem;
}
form { display: flex; gap: 0.5rem; margin-bottom: 2rem; }
input[type=text] {
  flex: 1; padding: 0.6rem 0.75rem; font: inherit;
  border: 1px solid #8886; border-radius: 0.4rem; background: transparent;
  color: inherit;
}
button {
  padding: 0.6rem 1.2rem; font: inherit; border: 0; border-radius: 0.4rem;
  background: #2563eb; color: #fff; cursor: pointer;
}
ol { padding-left: 1.4rem; margin: 0; }
li { margin-bottom: 0.9rem; }
time { display: block; font-size: 0.75rem; opacity: 0.55; }
.empty { opacity: 0.6; }
</style>
</head>
<body>
<h1>notes</h1>
<p class="served-by">served by <code>HOSTNAME</code></p>
<form method="post" action="/notes/new">
<input type="text" name="text" placeholder="Write a note" required autofocus>
<button type="submit">Add</button>
</form>
NOTES
</body>
</html>
"""


def render_page(rows):
    """The whole front end: no templates directory, no JavaScript, no CDN."""
    if rows:
        items = "\n".join(
            "<li>{}<time>{}</time></li>".format(
                html.escape(row[1]), row[2].strftime("%d %b %Y, %H:%M")
            )
            for row in rows
        )
        body = "<ol>" + items + "</ol>"
    else:
        body = '<p class="empty">No notes yet. Add the first one.</p>'
    return PAGE.replace("HOSTNAME", html.escape(socket.gethostname())).replace(
        "NOTES", body
    )


def create_app():
    url = database_url()
    create_table_if_absent(url)
    app = Flask(__name__)

    @app.get("/health")
    def health():
        return jsonify({"status": "ok"})

    @app.get("/")
    def home():
        with psycopg.connect(url) as conn:
            rows = conn.execute(
                "SELECT id, text, created_at FROM notes ORDER BY id DESC"
            ).fetchall()
        return render_page(rows)

    @app.post("/notes/new")
    def add_note_from_the_page():
        text = (request.form.get("text") or "").strip()
        if text:
            with psycopg.connect(url) as conn:
                conn.execute("INSERT INTO notes (text) VALUES (%s)", (text,))
        return redirect("/")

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
