#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
skill="$here/../plugins/appsec-review/skills/security-check"
scan="$skill/scripts/scan.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/scan-test.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
cp -R "$here/fixture/." "$work/" && cd "$work" || exit 1
git init -q
git config user.email test@example.invalid; git config user.name test
ak="AKIA"; sl="sk_""live_"
printf "<?php\nclass Keys {\n  const KEY = '%sABCDEFGHIJKLMNOP';\n  private \$apiKey = '%s51HxQ2abcdefghijklmnopqrstuv';\n}\n" "$ak" "$sl" > app/Keys.php
printf 'DB_PASSWORD=not-a-real-password\n' > .env.production
printf 'placeholder\n' > id_rsa
printf -- '- Run the tests\xe2\x80\xae before pushing.\n' >> CLAUDE.md
mkdir -p tests/Feature
printf '<?php\nit("blocks other tenant", function () {\n    $this->get("/invoices/1")->assertForbidden();\n});\n' > tests/Feature/InvoiceAccessTest.php
git add tests/Feature/InvoiceAccessTest.php && git commit -q -m base
printf '<?php\nit("blocks other tenant", function () {\n    $this->get("/invoices/1")->assertOk();\n});\n' > tests/Feature/InvoiceAccessTest.php
git add app routes
status=0
run() { SECURITY_SCAN_STACKS=all bash "$scan" "$@" --cap 999 | sed -E 's/ base=[0-9a-f]+//'; }
check() {
  local exp="$here/expected-$1.txt"
  if [ "${UPDATE:-0}" = 1 ]; then printf '%s\n' "$2" > "$exp"; return; fi
  if ! printf '%s\n' "$2" | diff -u "$exp" -; then status=1; echo "FAIL: $1 (awk: ${SECURITY_SCAN_AWK:-awk})"; fi
}
[ "${1:-}" = --update ] && UPDATE=1
check diff "$(run diff HEAD)"
check all "$(run all)"
check detect "$(bash "$skill/scripts/detect.sh" -v)"
mkdir -p .appsec-review
printf '# id path reason\nINJ1 app/Http/Controllers/Bad.php until=2099-01-01 legacy report, ticket SEC-1\nSC5 .github/** until=2000-01-01 expired on purpose\n' > .appsec-review/accepted.txt
check accepted "$(run path app .github)"
sarif=$(SECURITY_SCAN_STACKS=all bash "$scan" path app/Http --format sarif)
cq=$(SECURITY_SCAN_STACKS=all bash "$scan" path src --format codequality)
check sarif "$sarif"
check codequality "$cq"
if command -v python3 >/dev/null 2>&1; then
  for j in "$sarif" "$cq"; do printf '%s' "$j" | python3 -I -c 'import json,sys; json.load(sys.stdin)' 2>/dev/null || { status=1; echo "FAIL: invalid JSON output"; }; done
  printf '%s' "$sarif" | python3 -I -c 'import json,sys; d=json.load(sys.stdin); r=d["runs"][0]; assert r["results"] and all("security-severity" in x["properties"] for x in r["tool"]["driver"]["rules"])' 2>/dev/null || { status=1; echo "FAIL: SARIF rules lack security-severity or results are empty"; }
fi
SECURITY_SCAN_STACKS=all bash "$scan" path app --strict >/dev/null 2>&1 && { status=1; echo "FAIL: --strict should exit 1 when leads remain"; }
rm .appsec-review/accepted.txt
if [ "${UPDATE:-0}" = 1 ]; then echo "expected files updated"; elif [ $status -eq 0 ]; then echo "PASS (awk: ${SECURITY_SCAN_AWK:-awk})"; fi
exit $status
