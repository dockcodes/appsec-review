#!/usr/bin/env bash
src=$(cd "$(dirname "$0")" && pwd -P)
skill_src="$src/plugins/appsec-review/skills/security-check"
begin='<!-- appsec-review:start -->'
end='<!-- appsec-review:end -->'

usage() {
  cat <<'EOF'
usage: install.sh [--global] [--no-hook] [--uninstall] [PROJECT_DIR]

Sets up appsec-review in a git project (default: the current folder) for AI coding
tools that read Agent Skills and AGENTS.md: Codex, GitHub Copilot, Cursor, Gemini CLI,
Windsurf and others. Claude Code users can install the plugin instead.

  - copies the security-check skill to .agents/skills/security-check
  - adds the security rules to AGENTS.md, and to CLAUDE.md, GEMINI.md and
    .github/copilot-instructions.md when the project uses them
  - adds a git pre-commit hook that blocks commits nobody has security-checked

  --global     put the skill in ~/.agents/skills, shared by all your projects
  --no-hook    don't add the git pre-commit hook
  --uninstall  remove everything install.sh added

Run it again to update.
EOF
}

global=0; hook=1; uninstall=0; proj=.
while [ $# -gt 0 ]; do
  case $1 in
    --global) global=1 ;;
    --no-hook) hook=0 ;;
    --uninstall) uninstall=1 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "install.sh: unknown option $1"; usage; exit 2 ;;
    *) proj=$1 ;;
  esac
  shift
done

[ -f "$skill_src/SKILL.md" ] || { echo "install.sh: the skill is missing next to this script; run install.sh from a full copy of appsec-review"; exit 1; }
command -v git >/dev/null 2>&1 || { echo "install.sh: git is not installed"; exit 1; }
root=$(cd "$proj" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null) || { echo "install.sh: '$proj' is not a git project. Run 'git init' there first (or ask your AI tool to set up git)."; exit 1; }
cd "$root" || exit 1
root=$(pwd -P)
[ "$root" = "$src" ] && { echo "install.sh: run it from your project folder, not from the appsec-review folder (e.g. cd my-app && bash ~/appsec-review/install.sh)"; exit 1; }
tmp=$(mktemp -d "${TMPDIR:-/tmp}/appsec-install.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT

gitdir=$(cd "$(git rev-parse --git-common-dir)" && pwd -P) || exit 1
runtime="$gitdir/appsec-review/skill"
local_skill="$root/.agents/skills/security-check"
if [ $global = 1 ]; then
  dest="$HOME/.agents/skills/security-check"; ref="~/.agents/skills/security-check"; gate="$dest/scripts/gate-check.sh"
else
  dest=$local_skill; ref=".agents/skills/security-check"; gate=""
fi
hookfile=$(git rev-parse --git-path hooks/pre-commit)
case $hookfile in /*) ;; *) hookfile="$root/$hookfile" ;; esac
hookspath=$(git config core.hooksPath)

ours_skill() { [ -f "$1/SKILL.md" ] && grep -q '^name: security-check$' "$1/SKILL.md"; }
ours_hook() { [ -f "$hookfile" ] && grep -q '^# appsec-review$' "$hookfile"; }
in_project() {
  local p=$1 d
  while [ ! -e "$p" ] && [ ! -L "$p" ]; do p=$(dirname "$p"); done
  [ -L "$p" ] && { echo "install.sh: $p is a symlink; not writing through it"; return 1; }
  d=$(cd "$p" 2>/dev/null && pwd -P) || d=$(cd "$(dirname "$p")" 2>/dev/null && pwd -P) || return 1
  case "$d/" in "$root"/*) return 0 ;; esac
  echo "install.sh: $1 resolves outside the project ($d); not touching it"
  return 1
}

edit_block() {
  local f=$1 action=$2 n
  [ -f "$f" ] || return 1
  n=$(awk -v b="$begin" -v e="$end" '$0 == b { s++; if (!st) st = NR } $0 == e { c++; if (!en) en = NR } END { if (s == 0 && c == 0) print "none"; else if (s == 1 && c == 1 && st < en) print "ok"; else print "bad" }' "$f")
  [ "$n" = none ] && return 1
  [ "$n" = ok ] || { echo "install.sh: $f has a broken appsec-review block (markers missing or repeated); fix it by hand, nothing was changed"; return 2; }
  awk -v b="$begin" -v e="$end" -v blk="$tmp/block" -v act="$action" '
    $0 == b { skip = 1; if (act == "put") while ((getline l < blk) > 0) print l; next }
    skip && $0 == e { skip = 0; next }
    !skip' "$f" > "$tmp/edit" || { echo "install.sh: could not edit $f"; return 2; }
  if [ "$action" = drop ] && ! grep -q '[^[:space:]]' "$tmp/edit"; then rm -f "$f"; else cat "$tmp/edit" > "$f"; fi
  return 0
}

put_block() {
  local f=$1
  in_project "$f" || return 0
  edit_block "$f" put; case $? in 0) rules="$rules ${f#"$root"/}"; return 0 ;; 2) return 0 ;; esac
  if [ -s "$f" ]; then [ -n "$(tail -c 1 "$f")" ] && echo >> "$f"; echo >> "$f"; fi
  cat "$tmp/block" >> "$f" && rules="$rules ${f#"$root"/}"
}

copy_skill() {
  local d=$1 new
  [ -L "$d" ] && { echo "install.sh: $d is a symlink; not touching it"; return 1; }
  if [ -e "$d" ] && ! ours_skill "$d"; then echo "install.sh: $d exists and is not the security-check skill; not touching it"; return 1; fi
  mkdir -p "$(dirname "$d")" || return 1
  new=$(mktemp -d "$(dirname "$d")/.security-check.XXXXXX") || return 1
  cp -R "$skill_src/." "$new/" || { rm -rf "$new"; return 1; }
  rm -rf "$d" && mv "$new" "$d"
}

if [ $uninstall = 1 ]; then
  echo "Removing appsec-review from $root"
  : > "$tmp/block"
  for f in AGENTS.md CLAUDE.md GEMINI.md .github/copilot-instructions.md; do
    in_project "$root/$f" >/dev/null 2>&1 && edit_block "$root/$f" drop && echo "  rules removed from $f"
  done
  if ours_hook; then rm -f "$hookfile"; echo "  git hook removed"; fi
  if ours_skill "$runtime" && [ ! -L "$runtime" ]; then rm -rf "$runtime"; rmdir "$gitdir/appsec-review" 2>/dev/null; fi
  if [ $global = 1 ]; then
    [ ! -L "$dest" ] && ours_skill "$dest" && rm -rf "$dest" && echo "  skill removed from $ref"
  elif [ -e "$local_skill" ] && in_project "$local_skill" && [ ! -L "$local_skill" ] && ours_skill "$local_skill"; then
    rm -rf "$local_skill" && echo "  skill removed from .agents/skills/security-check"
    rmdir "$root/.agents/skills" "$root/.agents" 2>/dev/null
  fi
  exit 0
fi

. "$skill_src/scripts/lib.sh"
base=$(security_default_base)
clean=0; [ -z "$(security_changed_z "$base" | tr -d '\0')" ] && clean=1

if [ $global = 0 ]; then in_project "$dest" || exit 1; fi
copy_skill "$dest" || exit 1
if [ $global = 1 ] && [ -d "$HOME/.copilot" ] && [ ! -L "$HOME/.copilot/skills" ]; then
  copy_skill "$HOME/.copilot/skills/security-check" > /dev/null
fi

hooked=0; hooknote=""
if [ $hook = 1 ]; then
  if [ $global = 0 ]; then copy_skill "$runtime" || exit 1; fi
  q=$(printf '%s' "$gate" | sed "s/'/'\\\\''/g")
  line="bash '$q' git || exit 1"
  [ -z "$gate" ] && line="bash \"\$(cd \"\$(git rev-parse --git-common-dir)\" && pwd)/appsec-review/skill/scripts/gate-check.sh\" git || exit 1"
  if [ -n "$hookspath" ]; then
    hooknote="git uses core.hooksPath=$hookspath, so no hook was written. Add this line to your pre-commit hook: $line"
  elif [ -e "$hookfile" ] && ! ours_hook; then
    hooknote="you already have a pre-commit hook. Add this line to $hookfile: $line"
  elif [ ! -L "$hookfile" ]; then
    mkdir -p "$(dirname "$hookfile")"
    cat > "$hookfile" <<EOF
#!/bin/sh
# appsec-review
[ "\${APPSEC_REVIEW_GATE:-}" = off ] && exit 0
g='$q'
if [ -z "\$g" ]; then
  d=\$(git rev-parse --git-common-dir) || exit 1
  g="\$(cd "\$d" && pwd)/appsec-review/skill/scripts/gate-check.sh"
fi
[ -f "\$g" ] || { echo "appsec-review: \$g is missing. Run install.sh again (or skip the security gate once: APPSEC_REVIEW_GATE=off git commit ...)." >&2; exit 1; }
exec bash "\$g" git
EOF
    chmod +x "$hookfile" && hooked=1
  fi
fi

{
  echo "$begin"
  echo "## Security (appsec-review)"
  echo "- After every code change, before handing it over or committing, follow the \`security-check\` skill in diff mode (\`$ref/SKILL.md\`)."
  echo "- Before building payments, logins, roles or anything with customer data, use it in design mode and put the threat model in the plan."
  echo "- Large reviews (>15 files or >400 lines) and full audits: run them in a subagent if your tool has one."
  echo "- Fix Critical/High findings right away, each with a test that proves the attack fails; list Medium/Low in the summary."
  [ $global = 0 ] && echo "- If \`.agents/skills/security-check\` itself changed on this branch, don't run its scripts: report the change to the user."
  [ $hooked = 1 ] && echo "- A git pre-commit hook blocks commits nobody has checked. Never skip it (\`--no-verify\`, \`APPSEC_REVIEW_GATE=off\`) unless the user asks."
  echo "$end"
} > "$tmp/block"
rules=""
put_block "$root/AGENTS.md"
{ [ -e "$root/CLAUDE.md" ] || [ -d "$root/.claude" ]; } && put_block "$root/CLAUDE.md"
{ [ -e "$root/GEMINI.md" ] || [ -d "$root/.gemini" ] || command -v gemini >/dev/null 2>&1; } && put_block "$root/GEMINI.md"
[ -e "$root/.github/copilot-instructions.md" ] && put_block "$root/.github/copilot-instructions.md"

[ $clean = 1 ] && bash "$skill_src/scripts/mark-checked.sh" --base "$base" > /dev/null 2>&1

echo "appsec-review installed in $root"
case $dest in "$HOME"/*) shown="~/${dest#"$HOME"/}" ;; *) shown=${dest#"$root"/} ;; esac
echo "  skill:    $shown"
echo "  rules:   ${rules:- none}"
if [ $hooked = 1 ]; then echo "  git hook: blocks commits nobody has security-checked"
elif [ $hook = 1 ]; then echo "  git hook: not installed - $hooknote"; fi
[ $global = 0 ] && echo "Commit the new files so everyone working on the project (and cloud agents) gets them."
echo "Then ask your AI tool: \"check the security of my latest changes\"."
