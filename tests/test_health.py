from fastapi.testclient import TestClient

from app import main

client = TestClient(main.app)


def test_liveness_does_not_require_database(monkeypatch) -> None:
    def unexpected_database_call() -> bool:
        raise AssertionError("liveness must not query PostgreSQL")

    monkeypatch.setattr(main, "check_database_connection", unexpected_database_call)

    response = client.get("/health/live")

    assert response.status_code == 200
    assert response.json() == {"status": "alive"}


def test_readiness_returns_200_when_database_is_available(monkeypatch) -> None:
    monkeypatch.setattr(main, "check_database_connection", lambda: True)

    response = client.get("/health/ready")

    assert response.status_code == 200
    assert response.json() == {"status": "ready"}


def test_readiness_returns_503_when_database_is_unavailable(monkeypatch) -> None:
    monkeypatch.setattr(main, "check_database_connection", lambda: False)

    response = client.get("/health/ready")

    assert response.status_code == 503
    assert response.json()["detail"] == {
        "status": "not_ready",
        "dependency": "postgresql",
    }


def test_version_endpoint() -> None:
    response = client.get("/version")

    assert response.status_code == 200
    assert "version" in response.json()
