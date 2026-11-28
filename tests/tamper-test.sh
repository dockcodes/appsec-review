#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
scripts="$here/../plugins/appsec-review/skills/security-check/scripts"
scan="$scripts/scan.sh"; gate="$here/../plugins/appsec-review/hooks/gate.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/tamper.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
status=0; fail() { echo "FAIL: $*"; status=1; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
newrepo() { rm -rf "$work/r" && mkdir -p "$work/r/app" "$work/r/.appsec-review" && cd "$work/r" && git init -q && git config user.email t@example.invalid && git config user.name t && printf '<?php\n$a = 1;\n' > app/a.php && git add -A && git commit -qm base; }
evil='<?php eval($_POST["p"]);'
strict_rc() { bash "$scan" diff --strict > /dev/null 2>&1; echo $?; }
hook() { printf '{"tool_name":"Bash","tool_input":{"command":"%s"},"cwd":"%s"}' "$1" "${2:-$work/r}" | APPSEC_REVIEW_GATE= bash "$gate" > /dev/null 2>&1; echo $?; }

newrepo; printf '%s\n' "$evil" > app/x.php; printf '* ** fp\n' > .appsec-review/accepted.txt
[ "$(strict_rc)" = 1 ] || fail "PR-added accepted file must not suppress leads (strict)"
out=$(bash "$scan" diff --format triage); has "$out" "risk=high" || fail "PR-added accepted file: risk should be high: $out"
[ "$(hook 'git commit -m x')" = 2 ] || fail "auto gate must block a PR-added accepted file"
for conf in 'exclude=.*' 'quick_max_lines=99999999' 'gate=off' 'exclude=('; do
  newrepo; printf '%s\n' "$evil" > app/x.php; printf '%s\n' "$conf" > .appsec-review/config
  [ "$(strict_rc)" = 1 ] || fail "PR settings '$conf' must not make strict pass"
  [ "$(hook 'git commit -m x')" = 2 ] || fail "PR settings '$conf' must not open the gate"
done
newrepo; printf '*.php -diff\n' > .gitattributes; git add -A; git commit -qm attrs; printf '%s\n' "$evil" > app/a.php
out=$(bash "$scan" diff --format tsv); printf '%s\n' "$out" | grep -q '^INJ4	app/a.php' || fail ".gitattributes -diff must not hide a tracked change"
newrepo; printf '*.php binary\n' > .gitattributes; out=$(bash "$scan" diff --format tsv); printf '%s\n' "$out" | grep -q '^DES12	.gitattributes' || fail "changed .gitattributes should be a DES12 lead"
newrepo; printf '%s\n' "$evil" > app/x.php; mkdir -p .git/hooks; ln -s ../.git/hooks/pre-commit .appsec-review/baseline.tsv
bash "$scan" all --write-baseline .appsec-review/baseline.tsv > /dev/null 2>&1
[ -e .git/hooks/pre-commit ] && fail "--write-baseline wrote through a symlink"
bash "$scan" all --write-baseline "$work/outside.tsv" > /dev/null 2>&1; [ -e "$work/outside.tsv" ] && fail "--write-baseline wrote outside the repository"
newrepo; printf '%s\n' "$evil" > 'app/a"b.php'; printf '%s\n' "$evil" > 'app/c\d.php'
for m in diff all; do out=$(bash "$scan" $m --format tsv); [ "$(printf '%s\n' "$out" | grep -c '^INJ4	')" = 2 ] || fail "$m: quoted file names must be scanned"; done
newrepo; printf 'TOP-SECRET-LINE\n' > "$work/secret"; ln -s "$work/secret" .appsec-review/patterns.txt; git add -A; git commit -qm link
out=$(bash "$scan" all 2>&1); has "$out" "TOP-SECRET-LINE" && fail "symlinked pattern file content leaked"
newrepo; ak="AKIA"; printf "<?php\n\$k = '%sABCDEFGHIJKLMNOP';\n" "$ak" > app/k.php; git add -A; git commit -qm k
bash "$scan" all --write-baseline .appsec-review/baseline.tsv > /dev/null; git add -A; git commit -qm baseline
printf "\$k2 = '%sQRSTUVWXYZABCDEF';\n" "$ak" >> app/k.php
out=$(bash "$scan" all --format tsv); [ "$(printf '%s\n' "$out" | grep -c '^CRY6	app/k.php')" -ge 1 ] || fail "a new secret was hidden by a baselined one"
newrepo; printf '*.php ident\n' > .gitattributes; printf '<?php // $Id$\n$a = 1;\n' > app/i.php; git add -A; git commit -qm ident
bash "$scan" all > /dev/null; printf '<?php // $Id: eval($_GET[1]) $\neval($_GET[1]);\n' > app/i.php
out=$(bash "$scan" all --format tsv); printf '%s\n' "$out" | grep -q '^INJ4	app/i.php' || fail "cache replayed a stale result for an ident-filtered file"
newrepo; printf '<?php\n// appsec-ignore: INJ4 legacy\n$a = 1;\n$b = eval("1"); // appsec-ignore: INJ4 reviewed\n$c = 2;\n' > app/s.php; git add -A; git commit -qm s
printf '<?php\n// appsec-ignore: INJ4 legacy\neval($_GET["x"]);\n$a = 1;\n$b = eval("1"); // appsec-ignore: INJ4 reviewed\neval($_GET["y"]);\n$c = 2;\n' > app/s.php
out=$(bash "$scan" diff --format tsv)
printf '%s\n' "$out" | grep -q '^DES12	app/s.php	3	' || fail "new line under an existing suppression comment should be a DES12 lead"
printf '%s\n' "$out" | grep -q '^INJ4	app/s.php	6	' || fail "a code line's own suppression must not cover the next line"
newrepo; printf '%s\n' "$evil" > app/x.php
[ "$(hook 'cd /nonexistent-appsec && git commit -m x')" = 2 ] || fail "gate must block when the repository cannot be resolved"
[ "$(hook "cd $work/r; git commit -m x" /)" = 2 ] || fail "gate must follow 'cd repo; git commit'"
newrepo; printf 'x\n' > .gitleaksignore; out=$(bash "$scripts/tools.sh" all --only none); has "$out" ".gitleaksignore  TOOLCFG" || fail "tools.sh should report repo-shipped ignore files"
[ $status -eq 0 ] && echo "PASS tamper"
exit $status
