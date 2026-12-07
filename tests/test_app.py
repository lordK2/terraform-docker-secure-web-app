"""Unit tests for the Flask app (run in the CI job, no server needed).

Run locally with:  python3 -m pytest tests/ -v
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "app"))

from app import app  # noqa: E402


def client():
    app.config["TESTING"] = True
    return app.test_client()


def test_index_returns_service_json():
    resp = client().get("/")
    assert resp.status_code == 200
    data = resp.get_json()
    assert data["service"] == "flask-app"
    assert "served through Nginx" in data["message"]
    assert "uptime_seconds" in data


def test_health_returns_ok():
    resp = client().get("/health")
    assert resp.status_code == 200
    assert resp.get_json() == {"status": "ok", "service": "flask-app"}


def test_api_info_returns_client_details():
    resp = client().get("/api/info")
    assert resp.status_code == 200
    data = resp.get_json()
    assert data["service"] == "flask-app"
    assert "client" in data
    assert "user_agent" in data


def test_unknown_route_is_404():
    resp = client().get("/does-not-exist")
    assert resp.status_code == 404
