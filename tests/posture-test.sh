#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
posture="$here/../plugins/appsec-review/skills/security-check/scripts/posture.sh"
command -v python3 > /dev/null 2>&1 || { echo "SKIP posture-test: python3 not found (needed for the local fixture server)"; exit 0; }
command -v curl > /dev/null 2>&1 || { echo "SKIP posture-test: curl not found"; exit 0; }
work=$(mktemp -d "${TMPDIR:-/tmp}/posture-test.XXXXXX") || exit 1
pids=""
trap 'for p in $pids; do kill "$p" 2>/dev/null; wait "$p" 2>/dev/null; done; rm -rf "$work"' EXIT
status=0
fail() { echo "FAIL: $*"; status=1; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
SECRETS="posture-fake-secret-7f3a fake-posture-key-not-real base64:fake"
no_secrets() { local s; for s in $SECRETS; do has "$2" "$s" && fail "$1: secret value '$s' printed"; done; }
wait_port() {
  local i p
  for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38 39 40 41 42 43 44 45 46 47 48 49 50; do
    p=$(sed -n 's/.* port \([0-9][0-9]*\).*/\1/p; s/^\([0-9][0-9]*\)$/\1/p' "$1" 2>/dev/null | head -1)
    [ -n "$p" ] && { echo "$p"; return 0; }
    sleep 0.1
  done
  return 1
}

cp -R "$here/fixture-posture/site" "$work/site" && mv "$work/site/dot-git" "$work/site/.git" || exit 1
(cd "$work/site" && exec python3 -u -m http.server 0 --bind 127.0.0.1) > "$work/site.log" 2>&1 &
pids="$!"
python3 -I -u "$here/fixture-posture/catchall.py" > "$work/catch.port" 2> "$work/catch.log" &
pids="$pids $!"
port=$(wait_port "$work/site.log") || { fail "static fixture server did not start: $(head -3 "$work/site.log")"; exit 1; }
cport=$(wait_port "$work/catch.port") || { fail "catch-all server did not start: $(head -3 "$work/catch.log")"; exit 1; }
url="http://127.0.0.1:$port"; curl="http://127.0.0.1:$cport"
requests_logged() { grep -c '"[A-Z]* /' "$work/site.log"; }

before=$(requests_logged)
out=$(bash "$posture" "$url" --stack laravel 2>&1); rc=$?
[ $rc -eq 0 ] || fail "(a) refusal must exit 0 (got $rc)"
has "$out" "refusing to run without --authorized" || fail "(a) no refusal message: $out"
[ "$(requests_logged)" = "$before" ] || fail "(a) a request reached the server without --authorized"
out=$(bash "$posture" --authorized "http://user:pw@127.0.0.1:$port" 2>&1)
has "$out" "credentials in the URL" || fail "(a) URL with credentials must be refused"
[ "$(requests_logged)" = "$before" ] || fail "(a) a request reached the server for a refused URL"

out=$(bash "$posture" --authorized "$url" --stack laravel --delay 0 --timeout 5 2>&1); rc=$?
[ $rc -eq 0 ] || fail "(b) exit code $rc"
first=$(printf '%s\n' "$out" | head -1)
printf '%s\n' "$first" | grep -Eq "^security-posture target=$url requests=[0-9]+ findings=[0-9]+ stacks=" || fail "(b) header line: $first"
n=$(printf '%s\n' "$first" | sed -n 's/.* requests=\([0-9]*\) .*/\1/p')
[ "${n:-999}" -le 120 ] || fail "(b) request budget exceeded: $n"
for want in "[C] AC9 $url/.env - .env file exposed: 6 KEY=value lines, 2 secret-like names (values not shown)" \
            "[C] AC9 $url/.git/HEAD - " "[C] AC9 $url/.git/config - " "[H] CFG1 $url/phpinfo.php - phpinfo page" \
            "[H] AC9 $url/storage/logs/laravel.log - " "[M] AC9 $url/uploads/ - directory listing" \
            "[L] AC9 $url/js/app.js.map - public source map" "[L] CFG7 $url/.well-known/security.txt - " \
            "[L] CFG2 $url/ - no Content-Security-Policy" "[M] CFG2 $url/ - no CSP frame-ancestors" \
            "[L] CFG2 $url/ - Server header discloses version"; do
  has "$out" "$want" || fail "(b) missing: $want"
done
for bad in "$url/info.php" "$url/telescope" "$url/backup.zip" "$url/.svn/entries" "CFG3" "INJ6" "INT9" "[I] CFG7"; do
  has "$out" "$bad" && fail "(b) unexpected finding: $bad"
done
no_secrets "(b)" "$out"
[ "$(printf '%s\n' "$out" | grep -c '^\[[CHMLI]\] ')" = "$(printf '%s\n' "$first" | sed -n 's/.* findings=\([0-9]*\) .*/\1/p')" ] \
  || fail "(b) findings count does not match the finding lines"

tsv=$(bash "$posture" --authorized "$url" --stack laravel --delay 0 --format tsv 2>/dev/null)
printf '%s\n' "$tsv" | awk -F'\t' 'NF != 4 || $1 !~ /^[CHMLI]$/ || $2 == "" || $3 !~ /^http/ || $4 == "" { bad = 1 } END { exit bad }' \
  || fail "(c) malformed TSV line"
has "$tsv" "$(printf 'C\tAC9\t%s/.env\t' "$url")" || fail "(c) .env missing in TSV"
no_secrets "(c)" "$tsv"

out=$(bash "$posture" --authorized "$curl" --stack laravel --delay 0 --timeout 5 2>&1)
has "$out" "security-posture target=$curl " || fail "(d) header line missing: $(printf '%s\n' "$out" | head -2)"
for bad in "/.env " "/.git/HEAD" "/.git/config" "/phpinfo.php" "/info.php" "/storage/logs/laravel.log" "/backup.zip" "app.js.map"; do
  has "$out" "$bad" && fail "(d) soft-404 page reported as exposure: $bad"
done
has "$out" "[L] CFG7 $curl/.well-known/security.txt" || fail "(d) catch-all page must not count as a security.txt"

if [ $status -eq 0 ]; then echo "PASS posture-test"; else printf '%s\n' "--- last output:" "$out"; fi
exit $status
