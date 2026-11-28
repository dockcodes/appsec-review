#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "mark-checked: not inside a git repository"; exit 0; }
cd "$root" || exit 0
c=0; h=0; base=""
while [ $# -gt 0 ]; do
  case $1 in
    --critical) c=${2:-0}; shift 2 ;;
    --high) h=${2:-0}; shift 2 ;;
    --base) base=$2; shift 2 ;;
    *) echo "usage: mark-checked.sh [--critical N] [--high N] [--base REF]"; exit 0 ;;
  esac
done
case "$c$h" in *[!0-9]*) echo "mark-checked: counts must be numbers"; exit 0 ;; esac
[ -n "$base" ] || base=$(security_default_base)
dir="$(git rev-parse --absolute-git-dir)/appsec-review"
fail() { echo "mark-checked: cannot write $dir/checked. Some agent sandboxes keep .git read-only: run this command again with write access to .git." >&2; exit 1; }
mkdir -p "$dir" 2>/dev/null || fail
fp=$(security_fingerprint "$base")
printf '%s %s %s %s\n' "$fp" "$c" "$h" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$dir/checked" 2>/dev/null || fail
echo "security-check: diff $(printf '%s' "$fp" | cut -c1-12) marked as reviewed (unresolved C=$c H=$h)"
