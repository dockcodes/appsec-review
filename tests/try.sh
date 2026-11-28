#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
scripts="$here/../plugins/appsec-review/skills/security-check/scripts"
src=${1:?usage: tests/try.sh DIR [scan args]}; shift
[ -d "$src" ] || { echo "no such directory: $src"; exit 1; }
work=$(mktemp -d "${TMPDIR:-/tmp}/scan-try.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
cp -R "$src/." "$work/" && cd "$work" && git init -q || exit 1
echo "detect: $(bash "$scripts/detect.sh")"
SECURITY_SCAN_STACKS=all bash "$scripts/scan.sh" "${@:-all}" --cap 999
