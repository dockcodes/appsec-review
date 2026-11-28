#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
dir="$here/../plugins/appsec-review/skills/security-check/scripts/patterns"
LC_ALL=C awk '
  function bad(msg) { printf "%s:%d: %s\n", FILENAME, FNR, msg; errs++ }
  function balanced(r,   i, n, c, depth, inb) {
    n = length(r); depth = 0; inb = 0
    for (i = 1; i <= n; i++) {
      c = substr(r, i, 1)
      if (inb) {
        if (c == "[" && substr(r, i + 1, 1) == ":") { j = index(substr(r, i + 2), ":]"); if (j) { i += j + 2; continue } }
        if (c == "]" && i > inb + 1 && !(i == inb + 2 && substr(r, inb + 1, 1) == "^")) inb = 0
        continue
      }
      if (c == "\\") { i++; continue }
      if (c == "[") { inb = i; continue }
      if (c == "(") depth++
      if (c == ")") { depth--; if (depth < 0) return "unbalanced )" }
    }
    if (inb) return "unclosed ["
    if (depth != 0) return "unbalanced ("
    return ""
  }
  FNR == 1 && FILENAME !~ /00-core[.]txt$/ && $0 !~ /^# stack: [a-z0-9-]+(,[a-z0-9-]+)*$/ { bad("first line must be # stack: id[,id]") }
  /^[ \t]*(#|$)/ { next }
  /^@[A-Z0-9_]+[ \t]*=/ { k = index($0, "="); m = substr($0, 1, k - 1); gsub(/[ \t]/, "", m); mac[m] = 1; e = balanced(substr($0, k + 1)); if (e) bad("macro " m ": " e); next }
  {
    n = split($0, f, / ~~ /)
    if (n != 7) { bad("expected 7 fields separated by \" ~~ \", got " n); next }
    for (i = 1; i <= 7; i++) { gsub(/^[ \t]+|[ \t]+$/, "", f[i]) }
    if (f[1] !~ /^[A-Z][A-Z0-9]*[0-9]+$/) bad("bad ID " f[1])
    if (f[2] != "-" && f[2] !~ /^[imdfcra]*([wu][0-9]*)?[imdfcra]*$/) bad("unknown flags " f[2])
    if (f[2] ~ /i/) { t = f[5]; gsub(/\\x[0-9A-Fa-f][0-9A-Fa-f]|\[:[a-z]+:\]/, "", t); if (t ~ /[A-Z]/) bad("flag i but regex has uppercase (lowercase it)") }
    for (i = 3; i <= 4; i++) if (f[i] ~ /^@/) { c = split(f[i], parts, /\+/); for (j = 1; j <= c; j++) if (!(parts[j] in mac)) bad("undefined macro " parts[j]) }
    if (f[3] !~ /^(@|-$)/) { e = balanced(f[3]); if (e) bad("path: " e) }
    if (f[4] !~ /^(@|-$)/) { e = balanced(f[4]); if (e) bad("exclude: " e) }
    e = balanced(f[5]); if (e) bad("regex: " e)
    if (f[6] != "-") { e = balanced(f[6]); if (e) bad("unless: " e) }
    if (f[2] ~ /[wau]/ && f[6] == "-") bad("flags w/u/a need an unless regex")
    for (i = 3; i <= 6; i++) if (f[i] ~ /\[\[[.=]/) bad("[[. or [[= is a POSIX collating element, not a literal: use ([[]|[.])")
    if (f[5] ~ /\\[dwsbB]|\(\?/) bad("unsupported escape or group in regex (\\d \\w \\s \\b (?...))")
    if (f[7] !~ /\([^)]*[A-Z]+[0-9]+/) bad("message should end with the check ID in parentheses")
    total++
  }
  END { printf "lint: %d patterns, %d problem(s)\n", total, errs; exit errs > 0 }
' "$dir"/00-core.txt $(ls "$dir"/*.txt | grep -v '/00-core[.]txt$')
