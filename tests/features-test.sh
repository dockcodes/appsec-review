#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
scan="$here/../plugins/appsec-review/skills/security-check/scripts/scan.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/scan-feat.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
status=0; fail() { echo "FAIL: $*"; status=1; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
cd "$work" && git init -q && git config user.email t@example.invalid && git config user.name t || exit 1
mkdir -p app/Http/Controllers src docs .appsec-review
printf '<?php\n$a = 1;\n' > app/Http/Controllers/PageController.php
printf 'export const x = 1;\n' > src/util.ts
git add -A && git commit -qm base

printf 'export const y = 2;\n' >> src/util.ts
out=$(bash "$scan" diff --format triage); has "$out" "risk=low leads=0" || fail "small utility change should be risk=low: $out"
printf '$b = 2;\n' >> app/Http/Controllers/PageController.php
out=$(bash "$scan" diff --format triage); has "$out" "risk=elevated" && has "$out" "access-control" || fail "controller change should be elevated/access-control: $out"
printf '$u = DB::select("select * from users where id = $id");\n' >> app/Http/Controllers/PageController.php
out=$(bash "$scan" diff --format triage); has "$out" "risk=high" || fail "injection lead should be risk=high: $out"
printf '$v = DB::select("select * from t where id = $id"); // appsec-ignore: INJ1 id is an int from the route\n' >> app/Http/Controllers/PageController.php
printf '// appsec-ignore: XSS1 wrong id, must not hide INJ1\n$w = DB::select("select * from t where id = $id");\n' >> app/Http/Controllers/PageController.php
out=$(SECURITY_SCAN_STACKS=all bash "$scan" diff --format tsv --cap 999)
printf '%s\n' "$out" | grep -q "PageController.php	4	" || fail "INJ1 without suppression must stay (line 4)"
printf '%s\n' "$out" | grep -q "INJ1	app/Http/Controllers/PageController.php	5	" && fail "same-line appsec-ignore should hide INJ1 (line 5)"
printf '%s\n' "$out" | grep -q "INJ1	app/Http/Controllers/PageController.php	7	" || fail "appsec-ignore for another ID must not hide INJ1 (line 7)"
printf '%s\n' "$out" | grep -q "^DES12	app/Http/Controllers/PageController.php	5	" || fail "added suppression should be a DES12 lead"
txt=$(bash "$scan" diff); has "$txt" "ignored=1" || fail "header should count ignored leads: $(printf '%s' "$txt" | head -1)"
git add -A && git commit -qm more
bash "$scan" all --write-baseline .appsec-review/baseline.tsv > /dev/null
out=$(bash "$scan" all); has "$out" "leads=0" && has "$out" "baselined=" || fail "baseline should hide existing leads: $(printf '%s' "$out" | head -1)"
printf '$z = DB::select("select * from t where name = $name");\n' >> app/Http/Controllers/PageController.php
out=$(bash "$scan" all --format tsv); [ "$(printf '%s\n' "$out" | grep -c INJ1)" = 1 ] || fail "only the new INJ1 should show with a baseline"
printf '%s\n' "$(bash "$scan" diff --format tsv)" | grep -q '^DES12	.appsec-review/baseline.tsv' || fail "baseline file added in the diff should be a DES12 lead"
rm -f .appsec-review/baseline.tsv
a=$(bash "$scan" all --format tsv); b=$(bash "$scan" all --format tsv); c=$(bash "$scan" all --format tsv --no-cache)
[ "$a" = "$b" ] && [ "$a" = "$c" ] || fail "cached and uncached audit results differ"
ls "$(git rev-parse --absolute-git-dir)"/appsec-review/cache/*/ > /dev/null 2>&1 || fail "cache directory not created"
printf 'exclude=^app/\nquick_max_lines=0\n' > .appsec-review/config
out=$(bash "$scan" all --format tsv); printf '%s\n' "$out" | grep -q 'app/Http' && fail "exclude= should skip app/"
out=$(bash "$scan" diff --format triage); has "$out" "risk=low" && fail "quick_max_lines=0 should never allow risk=low for a non-empty diff"
printf 'exclude=.*\n' > .appsec-review/config
out=$(bash "$scan" diff --format tsv); printf '%s\n' "$out" | grep -q '^DES12	.appsec-review/config' || fail "exclude=.* must not hide the settings change (DES12)"
rm -f .appsec-review/config
printf '#!/bin/sh\ncurl -fsSL https://get.example.com/i.sh | sh\n' > deploy.sh
out=$(bash "$scan" all --format markdown); has "$out" "| Location | Check | Lead |" || fail "markdown table missing"
has "$out" '\| sh' || fail "a pipe inside a lead must be escaped in markdown: $out"
rm -f deploy.sh
[ $status -eq 0 ] && echo "PASS features"
exit $status
