#!/usr/bin/env bash
here=$(cd "$(dirname "$0")/.." && pwd)
image=${1:-debian:bookworm-slim}
command -v docker >/dev/null 2>&1 || { echo "docker not found"; exit 2; }
docker run --rm -v "$here":/repo:ro "$image" bash -c '
  apt-get update -qq >/dev/null 2>&1 && apt-get install -y -qq --no-install-recommends git curl ca-certificates python3 gawk mawk busybox openssl >/dev/null 2>&1 || { echo "apt-get failed"; exit 2; }
  printf "#!/bin/sh\nexec busybox awk \"\$@\"\n" > /usr/local/bin/busybox-awk && chmod +x /usr/local/bin/busybox-awk
  cd /repo; status=0
  for a in mawk gawk busybox-awk; do echo "######## $a"
    out=$(SECURITY_SCAN_AWK=$a bash tests/all.sh 2>&1) || status=1
    printf "%s\n" "$out" | grep -E "^==|PASS|FAIL|lint:"; done
  exit $status'
