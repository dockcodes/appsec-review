#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
AWK=$(security_awk)
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "security-tools: not inside a git repository"; exit 0; }
cd "$root" || exit 0
tmp=$(mktemp -d "${TMPDIR:-/tmp}/security-tools.XXXXXX") || exit 0
trap 'rm -rf "$tmp"' EXIT

mode=${1:-diff}; [ $# -gt 0 ] && shift
base=""; only="semgrep,gitleaks,osv,trivy"
while [ $# -gt 0 ]; do
  case $1 in --only) only=$2; shift 2 ;; *) base=$1; shift ;; esac
done
case $mode in diff|all) ;; *) echo "usage: tools.sh [diff [BASE] | all] [--only semgrep,gitleaks,osv,trivy]"; exit 0 ;; esac
[ "$mode" = diff ] && [ -z "$base" ] && base=$(security_default_base)
want() { case ",$only," in *",$1,"*) return 0 ;; esac; return 1; }
summary=""; note() { summary="$summary $1"; }
if [ "$mode" = diff ]; then security_changed_files "$base" > "$tmp/changed"; else : > "$tmp/changed"; fi
changed_match() { [ "$mode" = all ] || grep -Eq "$1" "$tmp/changed"; }

if want semgrep; then
  if command -v semgrep >/dev/null 2>&1; then
    set -- scan --config "${APPSEC_SEMGREP_CONFIG:-p/default}" --vim --quiet --metrics=off --disable-version-check
    [ "$mode" = diff ] && [ "$base" != 4b825dc642cb6eb9a060e54bf8d69288fbee4904 ] && set -- "$@" --baseline-commit "$base"
    semgrep "$@" . > "$tmp/semgrep" 2>/dev/null
    "$AWK" '{ if (!match($0, /^[^:]+:[0-9]+:[0-9]+:[A-Z]:[^:]+:/)) next
      h = substr($0, 1, RLENGTH - 1); m = substr($0, RLENGTH + 1); split(h, a, ":")
      r = a[5]; sub(/^.*[.]/, "", r)
      if (length(m) > 160) m = substr(m, 1, 157) "..."
      print a[1] ":" a[2] "  SEMGREP  " r "  " m }' "$tmp/semgrep" > "$tmp/semgrep.out"
    note "semgrep=$(wc -l < "$tmp/semgrep.out" | tr -d ' ')"
  else note "semgrep=not-installed"; fi
fi

if want gitleaks; then
  if command -v gitleaks >/dev/null 2>&1; then
    : > "$tmp/gl.csv"
    if [ "$mode" = diff ]; then
      [ "$base" != 4b825dc642cb6eb9a060e54bf8d69288fbee4904 ] && gitleaks git --no-banner --redact --log-opts="$base..HEAD" --report-format csv --report-path "$tmp/gl1.csv" . >/dev/null 2>&1
      gitleaks dir --no-banner --redact --report-format csv --report-path "$tmp/gl2.csv" . >/dev/null 2>&1
      cat "$tmp"/gl1.csv "$tmp"/gl2.csv 2>/dev/null > "$tmp/gl.csv"
    else
      gitleaks git --no-banner --redact --report-format csv --report-path "$tmp/gl.csv" . >/dev/null 2>&1
    fi
    "$AWK" -F',' 'NR == 1 || $0 ~ /^RuleID,/ { for (i = 1; i <= NF; i++) c[$i] = i; next }
      c["File"] { f = $(c["File"]); if (f == "") next; k = f ":" $(c["StartLine"]) " " $(c["RuleID"]); if (k in seen) next; seen[k] = 1
        print f ":" $(c["StartLine"]) "  GITLEAKS  " $(c["RuleID"]) "  secret detected" (c["Commit"] && $(c["Commit"]) != "" ? " in commit " substr($(c["Commit"]), 1, 10) : "") " - rotate it, then remove (value redacted)" }' "$tmp/gl.csv" > "$tmp/gitleaks.out"
    note "gitleaks=$(wc -l < "$tmp/gitleaks.out" | tr -d ' ')"
  else note "gitleaks=not-installed"; fi
fi

if want osv; then
  if ! command -v osv-scanner >/dev/null 2>&1; then note "osv=not-installed"
  elif ! changed_match '(^|/)(package(-lock)?[.]json|yarn[.]lock|pnpm-lock[.]yaml|composer[.](json|lock)|requirements[^/]*[.]txt|poetry[.]lock|Pipfile[.]lock|uv[.]lock|Gemfile[.]lock|go[.](mod|sum)|Cargo[.]lock|pom[.]xml|gradle[.]lockfile|packages[.]lock[.]json|pubspec[.]lock)$'; then note "osv=skipped(no-dependency-change)"
  else
    { osv-scanner scan source -r --format table . 2>/dev/null || osv-scanner -r --format table . 2>/dev/null; } > "$tmp/osv"
    "$AWK" -F'|' 'NF > 5 && $0 !~ /OSV URL|^[+]/ { for (i = 2; i < NF; i++) { g = $i; gsub(/^[ \t]+|[ \t]+$/, "", g); v[i] = g }
      if (v[2] == "" || v[2] ~ /^-+$/) next; print v[NF - 1] "  OSV  " v[2] "  " v[4] " " v[5] " (" v[3] ")" }' "$tmp/osv" > "$tmp/osv.out"
    note "osv=$(wc -l < "$tmp/osv.out" | tr -d ' ')"
  fi
fi

if want trivy; then
  if ! command -v trivy >/dev/null 2>&1; then note "trivy=not-installed"
  elif ! changed_match '(^|/)(Dockerfile[^/]*|(docker-)?compose[^/]*[.]ya?ml|[^/]*[.]tf|Chart[.]yaml)$|(^|/)(k8s|kubernetes|helm|charts|deploy|terraform)/'; then note "trivy=skipped(no-iac-change)"
  else
    trivy config --quiet --format template --template '{{- range . }}{{- $t := .Target }}{{- range .Misconfigurations }}{{ $t }}:{{ .CauseMetadata.StartLine }}  TRIVY  {{ .ID }}  {{ .Severity }} {{ .Title }}{{ "\n" }}{{- end }}{{- end }}' . > "$tmp/trivy.out" 2>/dev/null
    note "trivy=$(grep -c . "$tmp/trivy.out" 2>/dev/null | tr -d ' ')"
  fi
fi

for f in .gitleaks.toml .gitleaksignore .semgrepignore .semgrep.yml .semgrep.yaml .trivyignore .trivyignore.yaml .osv-scanner.toml; do
  [ -e "$f" ] && printf '%s  TOOLCFG  ignore-file  repository-provided scanner config/ignore file: findings may be muted - review it\n' "$f" >> "$tmp/zz-toolcfg.out"
done
echo "security-tools mode=$mode${base:+ base=$(git rev-parse --short "$base" 2>/dev/null)}${summary} (tool output = leads to verify)"
cat "$tmp"/*.out 2>/dev/null | sort -u
exit 0
