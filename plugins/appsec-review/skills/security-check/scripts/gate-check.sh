#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh" || { echo "appsec-review: $here/lib.sh is missing; reinstall appsec-review" >&2; exit 2; }
from=${1:-agent}
[ "${APPSEC_REVIEW_GATE:-}" = off ] && exit 0
root=$(git rev-parse --show-toplevel 2>/dev/null) || exit 0
cd "$root" || exit 0

base=$(security_default_base)
docs='[.](md|mdx|rst|adoc|png|jpe?g|gif|webp|ico|bmp|avif|mp4|webm|mp3|woff2?|ttf|eot|otf|css|scss|sass|less|po|mo|pot)$|(^|/)(LICENSE|NOTICE|CHANGELOG|AUTHORS)([.](md|txt|rst))?$'
agentmd='(^|/)(CLAUDE|AGENTS|GEMINI)([.]local)?[.]md$|(^|/)[.](appsec-review|claude|codex|agents|cursor|gemini|windsurf|devin|github)/|(^|/)SKILL[.]md$'
relevant=$(security_changed_z "$base" | tr '\0\n' '\n?' | awk -v d="$docs" -v a="$agentmd" '$0 != "" && ($0 !~ d || $0 ~ a)')
[ -n "$relevant" ] || exit 0

if [ "$from" = git ]; then
  how="Then commit again. AI agents: never skip this check with --no-verify or APPSEC_REVIEW_GATE=off unless the user asks. People committing by hand can skip it once with: APPSEC_REVIEW_GATE=off git commit ..."
else
  how="Then retry. (Gate modes: APPSEC_REVIEW_GATE=auto|strict|off)"
fi

fp=$(security_fingerprint "$base")
marker="$(git rev-parse --absolute-git-dir)/appsec-review/checked"
if [ -f "$marker" ]; then
  read -r mfp mc mh _ < "$marker"
  if [ "$mfp" = "$fp" ]; then
    if [ "${mc:-0}" -gt 0 ] 2>/dev/null || [ "${mh:-0}" -gt 0 ] 2>/dev/null; then
      echo "appsec-review: the security check of this exact diff left ${mc} Critical / ${mh} High finding(s) unresolved. Fix them with a regression test and run the security-check skill again, or have the user accept the risk in .appsec-review/accepted.txt and run it again. $how" >&2
      exit 2
    fi
    exit 0
  fi
fi
conf_tmp=$(mktemp "${TMPDIR:-/tmp}/appsec-gate.XXXXXX") || conf_tmp=""
[ -n "$conf_tmp" ] && { security_blob_at "$base" .appsec-review/config "$conf_tmp" || : > "$conf_tmp"; }
mode=${APPSEC_REVIEW_GATE:-$(security_conf_file "$conf_tmp" gate auto)}
[ -n "$conf_tmp" ] && rm -f "$conf_tmp"
case $mode in off) exit 0 ;; strict) ;; *) mode=auto ;; esac
tri=""
if [ "$mode" = auto ]; then
  tri=$(bash "$here/scan.sh" diff "$base" --format triage 2>/dev/null | tail -1)
  case $tri in "risk=low "*) exit 0 ;; esac
fi
n=$(printf '%s\n' "$relevant" | wc -l | tr -d ' ')
echo "appsec-review: ${n} file(s) changed since $(git rev-parse --short "$base" 2>/dev/null || echo base) and this exact diff has not been security-checked${tri:+ (triage: $tri)}. Run the security-check skill in diff mode, focused on the listed areas (it finishes with scripts/mark-checked.sh), and fix Critical/High findings. Any edit after the check requires a new check. $how" >&2
exit 2
