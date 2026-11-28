#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
gate="$here/../plugins/appsec-review/hooks/gate.sh"
mark="$here/../plugins/appsec-review/skills/security-check/scripts/mark-checked.sh"
work=$(mktemp -d "${TMPDIR:-/tmp}/gate-test.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
cd "$work" && git init -q && git config user.email t@example.invalid && git config user.name t || exit 1
mkdir -p app docs other && echo '<?php echo 1;' > app/a.php && git add . && git commit -qm base
status=0
export APPSEC_REVIEW_GATE=strict
hook() {
  local json out rc
  json=$(printf '{"session_id":"s","tool_name":"Bash","tool_input":{"command":"%s","description":"d"},"cwd":"%s"}' "$2" "${3:-$work}")
  out=$(printf '%s' "$json" | bash "$gate" 2>&1); rc=$?
  if [ "$rc" != "$1" ]; then status=1; echo "FAIL${APPSEC_REVIEW_NO_JQ:+ (no jq)}: '$2' -> exit $rc, expected $1: $out"; fi
}
for nojq in "" 1; do
  export APPSEC_REVIEW_NO_JQ=$nojq
  git reset -q --hard && git clean -qfdx && mkdir -p docs other
  hook 0 "git commit -m x"
  echo '# notes' >> docs/readme.md; hook 0 "git commit -am docs"
  echo '<?php echo $_GET[1];' > app/b.php
  hook 0 "ls -la"
  hook 2 "git commit -m feature"
  hook 2 "git add -A && git commit -m feature"
  hook 2 "gh pr create --fill"
  hook 2 "glab mr create --fill"
  hook 2 "git -C $work push origin HEAD" "$work/other"
  hook 2 "cd $work && git commit -m x" /
  hook 2 "git --no-pager commit -m feature"
  hook 2 "/usr/bin/git commit -m feature"
  hook 2 "sh -c 'git push origin HEAD'"
  hook 2 "git -c core.editor=true --no-pager commit -m x"
  hook 2 "git -c user.name='A B' commit -m x"
  hook 2 "\\\\git commit -m x"
  hook 0 "git log --oneline"
  hook 0 "echo git-commit-msg"
  APPSEC_REVIEW_GATE=off hook 0 "git commit -m feature"
  bash "$mark" >/dev/null; hook 0 "git commit -m feature"
  git add -A; hook 0 "git commit -m feature"
  bash "$mark" --high 1 >/dev/null; hook 2 "git push"
  bash "$mark" >/dev/null; echo '<?php echo 2;' >> app/b.php; hook 2 "git commit -m more"
  bash "$mark" >/dev/null; mkdir -p docs; echo 'extensions = []' > docs/conf.py; hook 2 "git commit -m docs-code"
  rm -f docs/conf.py; bash "$mark" >/dev/null; echo 'flask==3.1' > requirements.txt; hook 2 "git commit -m deps"
  rm -f requirements.txt
  bash "$mark" >/dev/null; printf '<?php echo 1;' > 'app/café.php'; bash "$mark" >/dev/null; printf '<?php echo 2;' > 'app/café.php'; hook 2 "git commit -m unicode"
  rm -f 'app/café.php'
  nl=$(printf 'app/new\nline.php'); printf '1' > "$nl"; bash "$mark" >/dev/null; printf '2' > "$nl"; hook 2 "git commit -m newline-name"
  rm -f "$nl"
  mkdir -p "$work/other/sub repo" && (cd "$work/other/sub repo" && git init -q && git config user.email t@example.invalid && git config user.name t && echo 1 > a.js && git add . && git commit -qm b && echo 2 > a.js)
  hook 2 "git -C '$work/other/sub repo' commit -am x" /
  rm -rf "$work/other/sub repo"
  echo '- rule' > CLAUDE.md; bash "$mark" >/dev/null; echo '- other' >> CLAUDE.md; hook 2 "git commit -m agents"
done
export APPSEC_REVIEW_GATE=auto
git reset -q --hard && git clean -qfdx && mkdir -p src
printf 'export const label = "Save";\n' > src/labels.ts; hook 0 "git commit -m labels"
printf '<?php\n$u = DB::select("select * from users where id = $id");\n' > app/q.php; hook 2 "git commit -m sql"
rm -f app/q.php; mkdir -p app/Http/Controllers; printf '<?php\n$a = 1;\n' > app/Http/Controllers/X.php; hook 2 "git commit -m ctrl"
[ $status -eq 0 ] && echo "PASS gate"
exit $status
