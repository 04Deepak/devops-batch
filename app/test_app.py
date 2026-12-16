"""Tests for the teaching app.

Day 10 adds these to a GitHub Actions workflow; they exist from the start so
the app is built against them rather than checked afterwards.
Requires DATABASE_URL pointing at a reachable Postgres.
"""
import json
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
