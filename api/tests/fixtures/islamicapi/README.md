# Recorded islamicapi.com responses

Empty until Josh runs the recorder (HUMAN-PENDING H-08):

```bash
cd api
read -rs ISLAMICAPI_KEY && export ISLAMICAPI_KEY   # paste the key, press Return: nothing is echoed or kept in history
uv run python -m tests.fixtures.record
unset ISLAMICAPI_KEY
```

Only that script writes here. It strips the key from every saved request and body, and
`tests/test_fixtures_have_no_key.py` fails if a key pattern or a synthetic payload is ever found in this folder.
Until then the mock (`mock_upstream/`) serves clearly labelled synthetic payloads and nothing in this folder.
