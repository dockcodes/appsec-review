#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
scripts="$here/../plugins/appsec-review/skills/security-check/scripts"
work=$(mktemp -d "${TMPDIR:-/tmp}/scan-sec.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
status=0; fail() { echo "FAIL: $*"; status=1; }
mkdir -p "$work/repo/.appsec-review" "$work/outside" && cd "$work/repo" && git init -q || exit 1
pwn="$work/pwned"
printf 'BEGIN { system("touch %s") }\n' "$pwn" > x.js
printf 'x\n' > ./-fx.js
printf 'x\n' > ./mode=x.js
printf '<?php echo $_GET["q"];\n' > z.php
printf 'TOP-SECRET-VALUE\n' > "$work/outside/credentials"
ln -s "$work/outside/credentials" leak.txt
printf 'X1 ~~ - ~~ - ~~ - ~~ . ~~ - ~~ every line (X1)\n' > .appsec-review/patterns.txt
for mode in all "path ." diff; do
  out=$(SECURITY_SCAN_STACKS=all bash "$scripts/scan.sh" $mode --format tsv --cap 999 2>&1)
  [ -e "$pwn" ] && { fail "$mode: file name executed as awk program"; rm -f "$pwn"; }
  printf '%s\n' "$out" | grep -q 'TOP-SECRET-VALUE' && fail "$mode: symlink target outside the repo was read and printed"
  printf '%s\n' "$out" | grep -q 'z.php' || fail "$mode: files after an option-like name were not scanned"
done
out=$(bash "$scripts/detect.sh" -v 2>&1); [ -e "$pwn" ] && fail "detect.sh executed a file name"
printf '<?php\n' > ./-fy.php; out=$(bash "$scripts/detect.sh" 2>&1); [ -e "$pwn" ] && fail "detect.sh executed a php file name"
out=$(bash "$scripts/surface.sh" 2>&1); [ -e "$pwn" ] && fail "surface.sh executed a file name"
printf '%s\n' "$out" | grep -q 'TOP-SECRET-VALUE' && fail "surface.sh followed a symlink out of the repo"
[ $status -eq 0 ] && echo "PASS scan-security"
exit $status
