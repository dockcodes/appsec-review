#!/usr/bin/env bash
[ "${APPSEC_REVIEW_GATE:-}" = off ] && exit 0
here=$(cd "$(dirname "$0")" && pwd)
input=$(cat)

if [ -z "${APPSEC_REVIEW_NO_JQ:-}" ] && command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
  cwd=$(printf '%s' "$input" | jq -r '.cwd // empty' 2>/dev/null)
else
  cmd=$(printf '%s' "$input" | sed -nE 's/.*"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' | head -1 | sed 's/\\"/"/g')
  cwd=$(printf '%s' "$input" | sed -nE 's/.*"cwd"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | head -1)
fi

trigger='(^|[;&|(`"'"'"'[:space:]/\\])git([[:space:]]+(-[cC][[:space:]]+([^[:space:]"'"'"']|"[^"]*"|'"'"'[^'"'"']*'"'"')+|--[a-z-]+(=([^[:space:]"'"'"']|"[^"]*"|'"'"'[^'"'"']*'"'"')+)?|-[a-zA-Z]+))*[[:space:]]+(commit|push)([[:space:]"'"'"';&|)]|$)|(^|[;&|(`"'"'"'[:space:]/\\])(gh[[:space:]]+pr[[:space:]]+create|glab[[:space:]]+mr[[:space:]]+create)([[:space:]"'"'"';&|)]|$)'
printf '%s\n' "$cmd" | grep -Eq "$trigger" || exit 0

dir=$(printf '%s\n' "$cmd" | sed -nE "s/.*git([[:space:]]+--?[a-zA-Z-]+(=[^[:space:]]+)?)*[[:space:]]+-C[[:space:]]+(\"[^\"]*\"|'[^']*'|[^[:space:]]+).*/\3/p" | head -1)
[ -n "$dir" ] || dir=$(printf '%s\n' "$cmd" | sed -nE "s/^[[:space:]]*cd[[:space:]]+(\"[^\"]*\"|'[^']*'|[^[:space:];&]+)[[:space:]]*(&&|;).*/\1/p" | head -1)
dir=$(printf '%s' "$dir" | sed -E "s/^[\"'](.*)[\"']$/\1/")
case $dir in "~") dir=$HOME ;; "~/"*) dir="$HOME/${dir#\~/}" ;; esac
unresolved() {
  echo "appsec-review: could not resolve the repository for this command (${1}). Run git from the repository root without shell variables, or set APPSEC_REVIEW_GATE=off for this environment." >&2
  exit 2
}
[ -n "$cwd" ] && cd "$cwd" 2>/dev/null
[ -n "$dir" ] && { cd "$dir" 2>/dev/null || unresolved "cannot enter $dir"; }
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || unresolved "not inside a git work tree"
cd "$(git rev-parse --show-toplevel)" || exit 0
[ -f "$here/../skills/security-check/scripts/gate-check.sh" ] || { echo "appsec-review: the plugin is incomplete (scripts/gate-check.sh missing); reinstall it or set APPSEC_REVIEW_GATE=off" >&2; exit 2; }
exec bash "$here/../skills/security-check/scripts/gate-check.sh" agent
