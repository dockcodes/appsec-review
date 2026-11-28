function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function expand(s,   n, k, parts, out) {
  if (s == "-" || s == "") return ""
  if (s !~ /^@[A-Z0-9_]+(\+@[A-Z0-9_]+)*$/) return s
  n = split(s, parts, /\+/); out = ""
  for (k = 1; k <= n; k++) {
    if (!(parts[k] in mac)) { printf "security-scan: unknown macro %s\n", parts[k] > "/dev/stderr"; continue }
    out = out (out == "" ? "" : "|") "(" mac[parts[k]] ")"
  }
  return out
}
function unhex(s,   h, v, out) {
  out = ""
  while (match(s, /\\x[0-9A-Fa-f][0-9A-Fa-f]/)) {
    h = tolower(substr(s, RSTART + 2, 2))
    v = (index("0123456789abcdef", substr(h, 1, 1)) - 1) * 16 + index("0123456789abcdef", substr(h, 2, 1)) - 1
    out = out substr(s, 1, RSTART - 1) sprintf("%c", v); s = substr(s, RSTART + 4)
  }
  return out s
}
function intervals(r,   out, n, i, j, k, c, atom, spec, lo, hi, m) {
  out = ""; n = length(r); i = 1
  while (i <= n) {
    c = substr(r, i, 1)
    if (c == "[") {
      j = i + 1
      if (substr(r, j, 1) == "^") j++
      if (substr(r, j, 1) == "]") j++
      while (j <= n) {
        if (substr(r, j, 2) == "[:" && (k = index(substr(r, j + 2), ":]")) > 0) { j += k + 3; continue }
        if (substr(r, j, 1) == "]") break
        j++
      }
      atom = substr(r, i, j - i + 1); i = j + 1
    } else if (c == "\\") { atom = substr(r, i, 2); i += 2 }
    else { atom = c; i++ }
    if (atom != ")" && substr(r, i, 1) == "{" && match(substr(r, i), /^[{][0-9]+(,[0-9]*)?[}]/)) {
      spec = substr(r, i + 1, RLENGTH - 2); i += RLENGTH
      k = index(spec, ",")
      if (k == 0) { lo = spec + 0; hi = lo }
      else { lo = substr(spec, 1, k - 1) + 0; hi = (substr(spec, k + 1) == "") ? -1 : substr(spec, k + 1) + 0 }
      for (m = 0; m < lo; m++) out = out atom
      if (hi < 0) out = out atom "*"
      else for (m = lo; m < hi; m++) out = out atom "?"
      continue
    }
    out = out atom
  }
  return out
}
function rx(s) { return intervals(unhex(s)) }
function ctxload(p,   l, rp) {
  if (ctxfile == p) return
  split("", ctx); nctx = 0; ctxfile = p
  rp = (p ~ /^\//) ? p : "./" p
  while ((getline l < rp) > 0) ctx[++nctx] = l
  close(rp)
}
function ctxhas(i, from, to,   k, t) {
  if (from < 1) from = 1
  if (to > nctx) to = nctx
  for (k = from; k <= to; k++) { t = index(fl[i], "i") ? tolower(ctx[k]) : ctx[k]; if (t ~ un[i]) return 1 }
  return 0
}
function unless_ok(i, t,   w) {
  if (un[i] == "") return 1
  if (index(fl[i], "a")) { ctxload(cur); if (!((i SUBSEP cur) in absent)) absent[i, cur] = !ctxhas(i, 1, nctx); return absent[i, cur] }
  if (index(fl[i], "w")) { w = win[i]; ctxload(cur); return !ctxhas(i, ln - w, ln + w) }
  if (index(fl[i], "u")) { w = win[i]; ctxload(cur); return !ctxhas(i, ln - w, ln) }
  return t !~ un[i]
}
function load(   line, f, n, k) {
  while ((getline line < pf) > 0) {
    if (line ~ /^[ \t]*(#|$)/) continue
    if (line ~ /^@[A-Z0-9_]+[ \t]*=/) { k = index(line, "="); mac[trim(substr(line, 1, k - 1))] = trim(substr(line, k + 1)); continue }
    n = split(line, f, / ~~ /)
    if (n != 7) { printf "security-scan: skipped malformed pattern (entry %d of the pattern set)\n", np + 1 > "/dev/stderr"; continue }
    np++
    id[np] = trim(f[1]); fl[np] = trim(f[2]); if (fl[np] == "-") fl[np] = ""
    pp[np] = expand(trim(f[3])); ex[np] = expand(trim(f[4]))
    re[np] = rx(trim(f[5])); un[np] = trim(f[6]); if (un[np] == "-") un[np] = ""; else un[np] = rx(un[np])
    msg[np] = trim(f[7])
    win[np] = 3; if (match(fl[np], /[wu][0-9]+/)) win[np] = substr(fl[np], RSTART + 1, RLENGTH - 1) + 0
  }
  close(pf)
}
function fphash(s,   h, k) { h = 5381; for (k = 1; k <= length(s); k++) h = (h * 33 + ord[substr(s, k, 1)]) % 4294967296; return sprintf("%04x%04x", int(h / 65536), h % 65536) }
function emit(i, p, n, s,   fp) {
  gsub(/[\t\n\r]/, "?", p)
  fp = fphash(id[i] "|" p "|" trim(s))
  if (s == "") s = ""
  else if (index(fl[i], "m") || maskall) s = "[masked]"
  else { s = trim(s); gsub(/\t/, " ", s); gsub(/[\001-\010\013-\037\177]/, "?", s); if (length(s) > 140) s = substr(s, 1, 137) "..." }
  printf "%s\t%s\t%d\t%s\t%s\t%s\n", id[i], p, n, msg[i], s, fp
}
function setfile(p,   i, k) {
  flush()
  cur = p; napp = 0; nrem = 0; maskall = 0
  if (p == "" || (gex != "" && p ~ gex && p !~ /(^|\/)[.]appsec-review\/(accepted[.]txt|baseline[.]tsv|patterns[.]txt|precedents[.]md|config)$/)) return
  maskall = (p ~ /(^|\/)([^\/]*[.])?env([.][a-z]+)?$/ && p !~ /example|sample|dist/)
  split("", pmatch)
  for (k = 1; k <= nprx; k++) pmatch[k] = (p ~ prx[k])
  for (i = 1; i <= np; i++) {
    if (index(fl[i], "d") && !dmode) continue
    if (exk[i] && pmatch[exk[i]]) continue
    if (index(fl[i], "f")) { if (mode != "files" && p ~ re[i]) emit(i, p, 0, ""); continue }
    if (ppk[i] && !pmatch[ppk[i]]) continue
    if (index(fl[i], "r")) { if (mode == "diff") rem[++nrem] = i }
    else app[++napp] = i
  }
}
function prxid(r) { if (r == "") return 0; if (!(r in prxk)) { prxk[r] = ++nprx; prx[nprx] = r } return prxk[r] }
function keep(kind, s) {
  if (napp + nrem == 0 || length(s) > 3000) return
  nb++; bk[nb] = kind; bl[nb] = s; bn[nb] = ln; blo[nb] = ""; if (kind == "+") added[cur, ln] = 1
  bc[nb] = (s ~ /^[ \t]*(\/\/|#([^[]|$)|\*|\/\*|<!--|\{\{--)/)
}
function runlist(list, cnt, kind,   k, i, j, t, ci, g) {
  for (k = 1; k <= cnt; k++) {
    i = list[k]; ci = index(fl[i], "i")
    for (j = 1; j <= nb; j++) {
      if (bk[j] != kind || (bc[j] && !index(fl[i], "c"))) continue
      if (ci) { if (blo[j] == "") blo[j] = tolower(bl[j]); t = blo[j] } else t = bl[j]
      if (t ~ re[i]) { ln = bn[j]; if (unless_ok(i, t)) { g = ignored(i, bl[j], bn[j])
          if (!g) emit(i, cur, bn[j], bl[j])
          else { printf "~ignored\t%s\t%d\t%s\t\t\n", cur, bn[j], id[i]
            if (g == 2 && mode == "diff" && kind == "+" && !((cur SUBSEP (bn[j] - 1)) in added)) printf "DES12\t%s\t%d\tnew line covered by an existing appsec-ignore above (%s): confirm the suppression applies (DES12)\t%s\t%s\n", cur, bn[j], id[i], substr(trim(bl[j]), 1, 140), fphash("DES12|" cur "|" trim(bl[j])) } } }
    }
  }
}
function ignored(i, s, n,   p) {
  if (id[i] == "DES12") return 0
  if (index(s, "appsec-ignore")) return ignids(i, s) ? 1 : 0
  if (n > 1) { ctxload(cur); p = ctx[n - 1]
    if (index(p, "appsec-ignore") && p ~ /^[ \t]*(\/\/|#|\*|\/\*|<!--|\{\{--|--|;)/) return ignids(i, p) ? 2 : 0 }
  return 0
}
function ignids(i, s,   r, n, a, k, found) {
  r = substr(s, index(s, "appsec-ignore") + 13)
  if (r !~ /^[ \t]*:/) return 1
  sub(/^[ \t]*:[ \t]*/, "", r)
  n = split(r, a, /[ \t,]+/); found = 0
  for (k = 1; k <= n; k++) { if (a[k] !~ /^[A-Z]+[0-9]+$/) break; found = 1; if (a[k] == id[i]) return 1 }
  return found ? 0 : 1
}
function flush() {
  if (nb > 0 && cur != "") { runlist(app, napp, "+"); runlist(rem, nrem, "-") }
  nb = 0
}
function unq(p,   o, c, k, d) {
  if (p !~ /^".*"$/) return p
  p = substr(p, 2, length(p) - 2); o = ""
  for (k = 1; k <= length(p); k++) {
    c = substr(p, k, 1)
    if (c != "\\") { o = o c; continue }
    c = substr(p, ++k, 1)
    if (c == "t") o = o "\t"; else if (c == "n") o = o "\n"; else if (c == "r") o = o "\r"
    else if (c ~ /[0-7]/) { d = (c + 0) * 64 + (substr(p, k + 1, 1) + 0) * 8 + (substr(p, k + 2, 1) + 0); k += 2; o = o sprintf("%c", d) }
    else o = o c
  }
  return o
}
BEGIN { for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i }
BEGIN { load(); for (i = 1; i <= np; i++) { ppk[i] = prxid(pp[i]); exk[i] = prxid(ex[i]) }; if (mode == "files" && map != "") loadmap() }
mode == "diff" {
  if ($0 ~ /^diff --git /) { inh = 1; old = ""; setfile(""); next }
  if (inh) {
    if ($0 ~ /^--- /) { old = unq(substr($0, 5)); old = (old ~ /^a\//) ? substr(old, 3) : ""; next }
    if ($0 ~ /^\+\+\+ /) { p = unq(substr($0, 5)); if (p ~ /^b\//) p = substr(p, 3); else if (p == "/dev/null") p = old; else p = ""
      if (p ~ /[\t\n]/) { printf "DES12\t%s\t0\tfile name with a tab/newline is not scanned: rename it (DES12)\t\t\n", p; p = "" }
      setfile(p) }
    else if ($0 ~ /^@@ /) { inh = 0; if (match($0, /\+[0-9]+/)) ln = substr($0, RSTART + 1, RLENGTH - 1) + 0 }
    next
  }
  if ($0 ~ /^@@ /) { if (match($0, /\+[0-9]+/)) ln = substr($0, RSTART + 1, RLENGTH - 1) + 0; next }
  c = substr($0, 1, 1)
  if (c == "+") { keep("+", substr($0, 2)); ln++ }
  else if (c == "-") keep("-", substr($0, 2))
  else if (c == " ") ln++
  next
}
mode == "paths" { if ($0 != "" && (gex == "" || $0 !~ gex || $0 ~ /(^|\/)[.]appsec-review\/(accepted[.]txt|baseline[.]tsv|patterns[.]txt|precedents[.]md|config)$/)) P[++nP] = $0; next }
function pathsplan(   k, j, i, ok, lst) {
  for (k = 1; k <= nprx; k++) for (j = 1; j <= nP; j++) PM[k, j] = (P[j] ~ prx[k])
  for (i = 1; i <= np; i++) if (index(fl[i], "f") && !(index(fl[i], "d") && !dmode)) for (j = 1; j <= nP; j++) if (!(exk[i] && PM[exk[i], j]) && P[j] ~ re[i]) emit(i, P[j], 0, "")
  for (j = 1; j <= nP; j++) {
    lst = ""
    for (i = 1; i <= np; i++) {
      if (index(fl[i], "d") && !dmode) continue
      if (index(fl[i], "f") || index(fl[i], "r")) continue
      if (exk[i] && PM[exk[i], j]) continue
      if (ppk[i] && !PM[ppk[i], j]) continue
      lst = lst (lst == "" ? "" : ",") i
    }
    if (lst != "") { print P[j] > list; print P[j] "\t" lst > (list ".map") }
  }
}
function loadmap(   l, k) {
  while ((getline l < map) > 0) { k = index(l, "\t"); plan[substr(l, 1, k - 1)] = substr(l, k + 1) }
  close(map)
}
function setplanned(p,   n, parts, k) {
  flush()
  cur = p; napp = 0; nrem = 0
  maskall = (p ~ /(^|\/)([^\/]*[.])?env([.][a-z]+)?$/ && p !~ /example|sample|dist/)
  if (!(p in plan)) return
  n = split(plan[p], parts, ",")
  for (k = 1; k <= n; k++) app[++napp] = parts[k] + 0
}
mode == "files" { if (FNR == 1) { fn = FILENAME; sub(/^[.]\//, "", fn); if (map != "") setplanned(fn); else setfile(fn) } ln = FNR; keep("+", $0); next }
END { if (mode == "paths") pathsplan(); else flush() }
