from fastapi.testclient import TestClient


def test_sixty_first_request_in_a_minute_is_rate_limited(client: TestClient) -> None:
    statuses = [client.get("/health").status_code for _ in range(61)]

    assert statuses[:60] == [200] * 60
    assert statuses[60] == 429
