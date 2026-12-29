#!/usr/bin/env bash
set -euo pipefail
image=$1
test "$(podman --cgroup-manager=cgroupfs image inspect --format '{{.Os}}/{{.Architecture}} {{.Config.User}} {{.Config.WorkingDir}}' "$image")" = 'linux/amd64 1000:1000 /app'
# Run the baked-in command with the production security restrictions and no external network.
cid=$(podman --cgroup-manager=cgroupfs run --cgroups=disabled -d --network none --cap-drop ALL --security-opt no-new-privileges "$image")
trap 'podman --cgroup-manager=cgroupfs rm -f "$cid" >/dev/null' EXIT
podman --cgroup-manager=cgroupfs exec -i "$cid" python - <<'PY'
import http.client
import os
import time

assert os.getuid() == 1000
assert open("/proc/1/cmdline", "rb").read().split(b"\0")[:6] == [
    b"python", b"-m", b"gunicorn", b"--bind", b"0.0.0.0:5000", b"main:app"
]
for attempt in range(30):
    try:
        conn = http.client.HTTPConnection("127.0.0.1", 5000, timeout=5)
        conn.connect()
        break
    except ConnectionRefusedError:
        time.sleep(0.5)
else:
    raise SystemExit("Gunicorn failed to listen")

for host, path, status, marker in [
    ("uneat.space", "/", 200, b"Infrastructure,"),
    ("www.uneat.space", "/", 200, b"Infrastructure,"),
    ("uneat.space", "/portfolio", 200, b"Engineering portfolio"),
    ("uneat.space", "/aboutme", 200, b"Andrew Duke"),
    ("uneat.space", "/storage", 200, b"build log."),
    ("uneat.space", "/build-log", 200, b"build log."),
    ("uneat.space", "/storage/why-uneat-storage", 200, b"UNEAT Storage"),
    ("uneat.space", "/build-log/why-uneat-storage", 200, b"UNEAT Storage"),
    ("uneat.space", "/blog1.html", 200, b"ZooKeeper"),
    ("uneat.space", "/blog2.html", 200, b"<article"),
    ("uneat.space", "/static/css/landing.css", 200, b"{"),
    ("uneat.space", "/static/kpluszk.jpeg", 200, b"\xff\xd8"),
    ("uneat.space", "/missing-smoke-probe", 404, b"404"),
    ("uneat.space", "/dashboard", 404, b"404"),
]:
    conn.request("GET", path, headers={"Host": host})
    response = conn.getresponse()
    body = response.read()
    print(host, path, response.status, len(body))
    assert response.status == status and marker in body
# The dashboard is an isolated WSGI entrypoint, not a public route.
from unittest.mock import patch
from dashboard import app as private_app
with patch("dashboard.nelson", return_value=None), patch("dashboard.betweenus", return_value=None):
    private = private_app.test_client()
    assert private.get("/healthz").status_code == 204
    assert private.get("/admin").status_code == 404
    response = private.get("/dashboard")
    assert response.status_code == 200 and b"Operations dashboard" in response.data
print("Private dashboard entrypoint verified")
PY
