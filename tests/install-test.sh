#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
inst="$here/../install.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/install-test.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
status=0; fail() { echo "FAIL: $*"; status=1; }
has() { printf '%s\n' "$1" | grep -qF -- "$2"; }
newrepo() {
  rm -rf "$work/p" && mkdir -p "$work/p/app" && cd "$work/p" && git init -q && git config user.email t@example.invalid && git config user.name t
  printf '<?php\n$a = 1;\n' > app/a.php && git add -A && git commit -qm base
}
commit() { git add -A >/dev/null 2>&1; git commit -qm "$1" > "$work/out" 2>&1; }
skill=.agents/skills/security-check
mark() { bash "$skill/scripts/mark-checked.sh" "$@" > /dev/null; }

mkdir -p "$work/nogit"; out=$(bash "$inst" "$work/nogit" 2>&1); [ $? = 1 ] && has "$out" "not a git project" || fail "a folder without git must be refused"
out=$(cd "$here/.." && bash "$inst" 2>&1); [ $? = 1 ] || fail "installing into the appsec-review folder itself must be refused: $out"

newrepo
out=$(bash "$inst" 2>&1) || fail "install failed: $out"
[ -f "$skill/SKILL.md" ] && [ -f "$skill/scripts/gate-check.sh" ] || fail "skill not copied"
[ "$(grep -c 'appsec-review:start' AGENTS.md)" = 1 ] || fail "AGENTS.md block missing"
grep -q "$skill/SKILL.md" AGENTS.md || fail "AGENTS.md must point to the skill file"
[ -e CLAUDE.md ] && fail "CLAUDE.md created in a project without Claude"
grep -q '^# appsec-review$' .git/hooks/pre-commit || fail "pre-commit hook not installed"
commit install || fail "committing a fresh install must pass: $(cat "$work/out")"

printf '# Team notes\nKeep it short.\n' > AGENTS.md; printf '# Claude\n' > CLAUDE.md; git add -A; git commit -qm notes --no-verify
bash "$inst" > /dev/null 2>&1; bash "$inst" > /dev/null 2>&1
[ "$(grep -c 'appsec-review:start' AGENTS.md)" = 1 ] || fail "reinstall duplicated the AGENTS.md block"
grep -q '^Keep it short[.]$' AGENTS.md || fail "reinstall lost existing AGENTS.md content"
grep -q 'appsec-review:start' CLAUDE.md || fail "existing CLAUDE.md did not get the rules"
git add -A; git commit -qm reinstall --no-verify

printf '<?php\n$u = DB::select("select * from users where id = $id");\n' > app/q.php
commit sql && fail "an unchecked risky change must be blocked"
has "$(cat "$work/out")" "has not been security-checked" || fail "block message missing: $(cat "$work/out")"
mark --critical 0 --high 1; commit sql && fail "unresolved High must block"
mark; commit sql || fail "a checked change must pass: $(cat "$work/out")"
printf 'export const label = "Save";\n' > app/labels.ts; commit labels || fail "a low-risk change must pass: $(cat "$work/out")"
printf '<?php\n$v = $_GET["v"]; eval($v);\n' >> app/a.php; mark
git commit -qam tracked > "$work/out" 2>&1 || fail "commit -am after the check must pass: $(cat "$work/out")"
printf '<?php\nsystem($_GET["c"]);\n' > app/c.php; mark; git add app/c.php
git commit -qm staged > "$work/out" 2>&1 || fail "staging after the check must not change the fingerprint: $(cat "$work/out")"
printf '<?php\nshell_exec($_GET["c"]);\n' > app/d.php; git add -A
APPSEC_REVIEW_GATE=off git commit -qm off > /dev/null 2>&1 || fail "APPSEC_REVIEW_GATE=off must let a commit through"

printf 'x\n' > "$skill/checks/injection.md"
out=$(bash "$skill/scripts/scan.sh" diff --format tsv 2>&1)
printf '%s\n' "$out" | grep -q "^DES12	$skill/SKILL.md" || fail "a hand edit of the installed skill must be a DES12 lead: $out"
git checkout -q -- "$skill"
out=$(bash "$skill/scripts/scan.sh" all --format tsv 2>&1)
printf '%s\n' "$out" | grep -q "^[A-Z0-9]*	$skill/" && fail "the installed skill's own files must not be scanned"

newrepo; printf '#!/bin/sh\necho mine\n' > .git/hooks/pre-commit; chmod +x .git/hooks/pre-commit
out=$(bash "$inst" 2>&1); grep -q mine .git/hooks/pre-commit || fail "an existing hook was overwritten"
has "$out" "already have a pre-commit hook" || fail "conflict with an existing hook not reported: $out"
grep -q 'never skip it' AGENTS.md && fail "the rules must not promise a hook that was not installed"
newrepo; git config core.hooksPath .husky; out=$(bash "$inst" 2>&1); [ -e .git/hooks/pre-commit ] && fail "hook written despite core.hooksPath"
has "$out" "core.hooksPath" || fail "core.hooksPath not reported: $out"
newrepo; printf 'target\n' > "$work/elsewhere.md"; ln -s "$work/elsewhere.md" AGENTS.md; bash "$inst" > /dev/null 2>&1
grep -q appsec-review "$work/elsewhere.md" && fail "wrote through a symlinked AGENTS.md"

newrepo; printf '# Notes\n' > AGENTS.md; git add -A; git commit -qm notes; bash "$inst" > /dev/null 2>&1
bash "$inst" --uninstall > /dev/null 2>&1
[ -e "$skill" ] || [ -e .git/hooks/pre-commit ] && fail "uninstall left the skill or the hook"
grep -q appsec-review AGENTS.md && fail "uninstall left the rules in AGENTS.md"
grep -q '^# Notes$' AGENTS.md || fail "uninstall removed the user's own AGENTS.md content"

newrepo; mkdir -p "$work/home"
out=$(HOME="$work/home" bash "$inst" --global 2>&1) || fail "global install failed: $out"
[ -f "$work/home/.agents/skills/security-check/SKILL.md" ] || fail "global skill not installed"
[ -e .agents ] && fail "global install must not copy the skill into the project"
grep -q '~/.agents/skills/security-check/SKILL.md' AGENTS.md || fail "AGENTS.md must point to the global skill"
printf '<?php\npassthru($_GET["c"]);\n' > app/e.php; commit global && fail "the global hook must block an unchecked risky change"
HOME="$work/home" bash "$work/home/.agents/skills/security-check/scripts/mark-checked.sh" > /dev/null; commit global || fail "the global hook must pass a checked change: $(cat "$work/out")"

newrepo; bash "$inst" > /dev/null 2>&1; commit install
printf '#!/usr/bin/env bash\nexit 0\n' > "$skill/scripts/gate-check.sh"
printf '<?php\nexec($_GET["c"]);\n' > app/f.php; commit tampered && fail "a branch that edits the in-repo skill must not switch the hook off"
has "$(cat "$work/out")" "has not been security-checked" || fail "tampered skill: block message missing: $(cat "$work/out")"
git checkout -q -- "$skill"; rm -f app/f.php
rm -rf .git/appsec-review/skill; printf '<?php\nexec($_GET["c"]);\n' > app/f.php
commit missing && fail "the hook must block when its gate script is missing"
has "$(cat "$work/out")" "is missing" || fail "missing gate: message missing: $(cat "$work/out")"
bash "$inst" > /dev/null 2>&1; rm -f app/f.php

newrepo; mkdir -p public/uploads tests/Feature; printf 'Deny from all\n' > public/uploads/.htaccess
printf '<?php\nit("blocks other tenant", function () {\n    $this->get("/invoices/1")->assertForbidden();\n});\n' > tests/Feature/InvoiceAccessTest.php
git add -A; git commit -qm files; bash "$inst" > /dev/null 2>&1; commit install
git rm -q public/uploads/.htaccess; commit deny && fail "deleting a security config file must need a check"
git reset -q --hard; git rm -q tests/Feature/InvoiceAccessTest.php; commit tests && fail "deleting a security test must need a check"
out=$(bash "$skill/scripts/scan.sh" diff --format tsv 2>&1); printf '%s\n' "$out" | grep -q '^DES11	tests/Feature/InvoiceAccessTest.php' || fail "a deleted security test must be a DES11 lead: $out"
git reset -q --hard

newrepo; printf '# Rules\n<!-- appsec-review:start -->\nold\n## Deploy rules\nnever deploy on Friday\n' > AGENTS.md; printf '# Claude\n<!-- appsec-review:start -->\nnever disable CSRF\n' > CLAUDE.md
git add -A; git commit -qm broken; out=$(bash "$inst" 2>&1)
grep -q 'never deploy on Friday' AGENTS.md || fail "a broken marker pair must not truncate AGENTS.md"
has "$out" "broken appsec-review block" || fail "a broken marker pair must be reported: $out"
bash "$inst" --uninstall > /dev/null 2>&1; [ -f CLAUDE.md ] && grep -q 'never disable CSRF' CLAUDE.md || fail "uninstall must not delete or truncate a file with a broken block"

newrepo; mkdir -p "$work/outside/.github" "$work/outside/agents/skills/security-check"; printf 'mine\n' > "$work/outside/.github/copilot-instructions.md"
cp "$here/../plugins/appsec-review/skills/security-check/SKILL.md" "$work/outside/agents/skills/security-check/SKILL.md"
ln -s "$work/outside/.github" .github; bash "$inst" > /dev/null 2>&1
grep -q appsec-review "$work/outside/.github/copilot-instructions.md" && fail "wrote through a symlinked .github folder"
rm -rf .agents .github; ln -s "$work/outside/agents" .agents; bash "$inst" --uninstall > /dev/null 2>&1
[ -f "$work/outside/agents/skills/security-check/SKILL.md" ] || fail "uninstall deleted a skill outside the project through a symlink"

[ $status -eq 0 ] && echo "PASS install"
exit $status
