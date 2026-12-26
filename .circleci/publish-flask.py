"""Publish one Docker v2 manifest under three tags without rebuilding or recompressing."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen

REPO = "andrewduke51/app"
BASE = f"https://registry-1.docker.io/v2/{REPO}/manifests/"
FORMAT = "application/vnd.docker.distribution.manifest.v2+json"
SHA = os.environ["CIRCLE_SHA1"]
VERSION = "1." + os.environ["PIPELINE_NUMBER"]
REVISION = "sha-" + SHA
PODMAN = ["podman", "--cgroup-manager=cgroupfs"]


def output(*args):
    return subprocess.check_output(args, text=True).strip()


def registry_token():
    auths = json.loads(Path(os.environ["REGISTRY_AUTH_FILE"]).read_text())["auths"]
    auth = auths["docker.io"]["auth"]
    url = f"https://auth.docker.io/token?service=registry.docker.io&scope=repository:{REPO}:pull,push"
    with urlopen(Request(url, headers={"Authorization": "Basic " + auth}), timeout=30) as response:
        return json.load(response)["token"]


def manifest(tag, data=None):
    request = Request(BASE + tag, data=data, method="GET" if data is None else "PUT",
                      headers={"Authorization": "Bearer " + token, "Accept": FORMAT,
                               "Content-Type": FORMAT})
    try:
        with urlopen(request, timeout=45) as response:
            body = response.read() if data is None else data
            digest = "sha256:" + hashlib.sha256(body).hexdigest()
            if response.headers["Docker-Content-Digest"] != digest:
                raise SystemExit("Registry digest verification failed")
            return digest, body
    except HTTPError as error:
        if error.code == 404 and data is None and any(
            item["code"] == "MANIFEST_UNKNOWN" for item in json.load(error)["errors"]
        ):
            return None
        raise


def verify(tag, expected):
    if manifest(tag) != expected:
        raise SystemExit(f"Registry verification failed for {tag}")
    print(f"{REPO}:{tag} {expected[0]}", flush=True)


def require_current_main():
    head = output("git", "ls-remote", "https://github.com/andrewduke51/kubernetes-cluster.git",
                  "refs/heads/main").split()[0]
    if head != SHA:
        raise SystemExit("Refusing to publish a superseded main revision")


def require_pinned_deployment():
    deployment = json.loads(output("kubectl", "-n", "app", "get", "deployment",
                                   "app-deployment", "-o", "json"))
    images = [c["image"] for c in deployment["spec"]["template"]["spec"]["containers"]]
    if not images or not all(re.fullmatch(r"(docker.io/)?andrewduke51/app@sha256:[a-f0-9]{64}", i)
                             for i in images):
        raise SystemExit("Production image must be pinned by digest")


require_current_main()
require_pinned_deployment()
token = registry_token()
numbered, revision = manifest(VERSION), manifest(REVISION)
if numbered and revision and numbered != revision:
    raise SystemExit("Existing tags disagree")
candidate = revision or numbered
if candidate:
    # A rerun reuses the exact immutable bytes and repeats the smoke tests.
    image = output(*PODMAN, "pull", "--quiet", f"docker.io/{REPO}@{candidate[0]}")
else:
    start = time.monotonic()
    subprocess.run([*PODMAN, "build", "--format", "docker", "--platform", "linux/amd64",
                    "--label", "org.opencontainers.image.revision=" + SHA,
                    "--label", "org.opencontainers.image.version=" + VERSION,
                    "--iidfile", "flask.iid", sys.argv[1]], check=True)
    print(f"Build seconds: {time.monotonic() - start:.1f}", flush=True)
    image = Path("flask.iid").read_text().strip()

info = json.loads(output(*PODMAN, "image", "inspect", image))[0]
if info["Config"]["Labels"]["org.opencontainers.image.revision"] != SHA:
    raise SystemExit("Image revision mismatch")
subprocess.run(["bash", ".circleci/smoke-flask.sh", image], check=True)
require_current_main()
if not candidate:
    if manifest(VERSION) or manifest(REVISION):
        raise SystemExit("Tag appeared during the build")
    subprocess.run([*PODMAN, "push", "--format", "v2s2", image,
                    f"docker://docker.io/{REPO}:{VERSION}"], check=True)
    candidate = manifest(VERSION)
if not candidate or json.loads(candidate[1])["config"]["digest"] != "sha256:" + info["Id"].removeprefix("sha256:"):
    raise SystemExit("Remote config differs from the tested linux/amd64 image")
print("Verified linux/amd64 config", info["Id"], flush=True)
for tag in (VERSION, REVISION):
    if not manifest(tag):
        manifest(tag, candidate[1])
    verify(tag, candidate)
require_pinned_deployment()
require_current_main()
manifest("latest", candidate[1])
verify("latest", candidate)
