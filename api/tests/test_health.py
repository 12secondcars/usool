from fastapi.testclient import TestClient

from app import __version__
from app.schemas.health import HealthResponse


def test_health_returns_ok_and_version(client: TestClient) -> None:
    response = client.get("/health")

    assert response.status_code == 200
    body = HealthResponse.model_validate(response.json())
    assert body.status == "ok"
    assert body.version == __version__


def test_health_rejects_unknown_query_params(client: TestClient) -> None:
    assert client.get("/health", params={"lat": "43.65"}).status_code == 422
