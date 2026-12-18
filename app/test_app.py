"""Tests for the teaching app.

Day 10 adds these to a GitHub Actions workflow; they exist from the start so
the app is built against them rather than checked afterwards.
Requires DATABASE_URL pointing at a reachable Postgres.
"""
import json
import socket

import pytest
from app import create_app


@pytest.fixture
def client():
    app = create_app()
    app.config.update(TESTING=True)
    with app.test_client() as c:
        yield c


def test_health_returns_ok(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json() == {"status": "ok"}


def test_posted_note_comes_back_in_the_list(client):
    client.post(
        "/notes",
        data=json.dumps({"text": "written by the test suite"}),
        content_type="application/json",
    )
    response = client.get("/notes")
    assert response.status_code == 200
    texts = [note["text"] for note in response.get_json()]
    assert "written by the test suite" in texts


def test_post_without_text_is_rejected(client):
    response = client.post(
        "/notes", data=json.dumps({}), content_type="application/json"
    )
    assert response.status_code == 400
    assert "text" in response.get_json()["error"]


def test_home_page_is_html(client):
    response = client.get("/")
    assert response.status_code == 200
    assert "text/html" in response.content_type
    assert b"<form" in response.data


def test_home_page_lists_the_notes(client):
    client.post(
        "/notes",
        data=json.dumps({"text": "visible in a browser"}),
        content_type="application/json",
    )
    response = client.get("/")
    assert b"visible in a browser" in response.data


def test_home_page_names_the_container_it_is_running_in(client):
    response = client.get("/")
    assert socket.gethostname().encode() in response.data


def test_the_form_adds_a_note_and_redirects_home(client):
    response = client.post("/notes/new", data={"text": "typed into the page"})
    assert response.status_code == 302
    assert response.headers["Location"] == "/"
    assert b"typed into the page" in client.get("/").data
