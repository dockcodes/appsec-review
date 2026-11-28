function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function glob2re(g,   out, i, c) {
  out = ""
  for (i = 1; i <= length(g); i++) {
    c = substr(g, i, 1)
    if (c == "*") { if (substr(g, i + 1, 1) == "*") { out = out ".*"; i++ } else out = out "[^/]*" }
    else if (c == "?") out = out "[^/]"
    else if (index(".[]()+{}^$|\\", c)) out = out "[" (c == "\\" ? "\\\\" : (c == "^" ? "\\^" : c)) "]"
    else out = out c
  }
  return "^" out "$"
}
function loadaccepted(   line, n, f, k, p, rest) {
  if (accepted == "") return
  while ((getline line < accepted) > 0) {
    line = trim(line)
    if (line == "" || line ~ /^#/) continue
    n = split(line, f, /[ \t]+/)
    if (n < 2) continue
    na++; aid[na] = f[1]; p = f[2]; aline[na] = ""
    if (match(p, /:[0-9]+$/)) { aline[na] = substr(p, RSTART + 1); p = substr(p, 1, RSTART - 1) }
    apath[na] = glob2re(p); auntil[na] = ""; rest = ""
    for (k = 3; k <= n; k++) {
      if (f[k] ~ /^until=[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/) auntil[na] = substr(f[k], 7)
      else rest = rest (rest == "" ? "" : " ") f[k]
    }
    araw[na] = line; areason[na] = rest
  }
  close(accepted)
}
function idmatch(pat, id) {
  if (pat == "*" || pat == id) return 1
  if (substr(pat, length(pat)) == "*" && index(id, substr(pat, 1, length(pat) - 1)) == 1) return 1
  return 0
}
function suppressed(id, p, l,   k) {
  for (k = 1; k <= na; k++) {
    if (!idmatch(aid[k], id) || p !~ apath[k]) continue
    if (aline[k] != "" && aline[k] + 0 != l + 0) continue
    if (auntil[k] != "" && auntil[k] < today) { expired[k] = 1; continue }
    used[k] = 1
    return 1
  }
  return 0
}
function js(s,   out, i, c, o) {
  out = ""
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (c == "\\") out = out "\\\\"
    else if (c == "\"") out = out "\\\""
    else if (c == "\t") out = out " "
    else { o = ord[c]; if (o < 32 || o == 127) out = out "?"; else out = out c }
  }
  return out
}
function hash(s,   h, i) {
  h = 5381
  for (i = 1; i <= length(s); i++) h = (h * 33 + ord[substr(s, i, 1)]) % 4294967296
  return sprintf("%04x%04x", int(h / 65536), h % 65536)
}
function loadbase(   l, k) {
  if (baseline == "" || writebase != "") return
  while ((getline l < baseline) > 0) { k = index(l, "\t"); if (k) l = substr(l, 1, k - 1); if (l != "" && l !~ /^#/) { inbase[l]++; nbaseline++ } }
  close(baseline)
}
function area(id,   p) {
  p = id; sub(/[0-9]+$/, "", p)
  if (p == "AC") return "access-control"; if (p == "BL") return "abuse-cases"; if (p == "INJ") return "injection"
  if (p == "XSS") return "xss"; if (p == "AUTH") return "auth-session"; if (p == "CRY") return "crypto-data"
  if (p == "CFG") return "config"; if (p == "SC") return "supply-chain"; if (p == "INT") return "integrity"
  if (p == "RF") return "request-forgery"; if (p == "FILE") return "files"; if (p == "LOG") return "logging"
  if (p == "ERR") return "errors-resilience"; if (p == "DES") return "design"; if (p == "AI") return "llm-agents"
  if (p == "AGT") return "agent-config"
  return "stack:" p
}
function addarea(a) { if (a != "" && !(a in hasarea)) { hasarea[a] = 1; arealist = arealist (arealist == "" ? "" : ",") a } }
function highid(id) { return id ~ /^(INJ|AUTH|AGT)[0-9]/ || id ~ /^(AC2|AC4|AC5|CRY2|CRY6|RF1|INT1|INT2|FILE3|FILE7|BL1|BL2|BL3|BL4|BL6|BL7|BL9|BL11|DES11|DES12)$/ }
function cwe(id,   n, k, cw, kv) {
  if (!cwemap_loaded) {
    n = split("INJ1:89 INJ2:943 INJ3:78 INJ4:94 INJ5:611 INJ6:93 INJ7:1333 INJ8:20 INJ9:89 INJ10:117 INJ11:1321 INJ12:174 XSS1:79 XSS2:79 XSS3:79 XSS4:79 XSS5:79 XSS6:79 XSS7:1021 XSS8:79 XSS10:79 AC1:862 AC2:639 AC3:285 AC4:915 AC5:639 AC6:639 AC7:841 AC8:269 AC9:538 AC10:269 AC11:203 AUTH1:916 AUTH2:521 AUTH3:307 AUTH4:204 AUTH5:308 AUTH6:384 AUTH7:614 AUTH8:640 AUTH9:347 AUTH10:522 AUTH11:287 AUTH12:306 AUTH14:798 AUTH16:347 AUTH17:308 CRY1:359 CRY2:295 CRY3:327 CRY4:328 CRY5:330 CRY6:798 CRY7:208 CRY8:347 CRY9:524 CRY11:327 CFG1:489 CFG2:693 CFG3:942 CFG4:538 CFG5:250 CFG8:348 SC1:1395 SC3:1357 SC4:829 SC5:829 SC7:829 INT1:502 INT2:345 INT3:602 INT4:565 INT6:367 INT9:524 RF1:918 RF3:352 RF5:601 RF6:1021 RF7:346 FILE1:434 FILE2:552 FILE3:22 FILE4:639 FILE5:79 FILE6:400 FILE7:98 LOG1:778 LOG2:532 LOG4:117 ERR1:755 ERR2:209 ERR4:770 ERR6:362 ERR7:681 ERR9:400 BL1:915 BL2:269 BL3:602 BL4:384 BL5:287 BL6:308 BL7:348 BL8:524 BL9:639 BL10:204 BL11:1188 BL12:639 BL13:770 BL14:840 BL15:749 BL16:359 AI1:77 AI3:116 AI4:200 AGT4:451", cw, " ")
    for (k = 1; k <= n; k++) { split(cw[k], kv, ":"); CWE[kv[1]] = kv[2] }
    cwemap_loaded = 1
  }
  return (id in CWE) ? CWE[id] : ""
}
function sev(id) { return highid(id) ? "7.5" : "5.0" }
function prec(id) { return highid(id) ? "high" : "medium" }
function md(s,   o, k) { gsub(/`/, "'", s); o = ""; while ((k = index(s, "|")) > 0) { o = o substr(s, 1, k - 1) "\\|"; s = substr(s, k + 1) } return o s }
BEGIN {
  FS = "\t"
  for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i
  loadaccepted(); loadbase()
  n0 = split(areas, pa, ","); for (i = 1; i <= n0; i++) addarea(pa[i])
}
$1 == "~ignored" { nign++; next }
{
  fp = ($6 != "") ? $6 : hash($1 "|" $2 "|" $5)
  if ($1 != "DES12" && suppressed($1, $2, $3)) { nsup++; next }
  if ($1 != "DES12" && nbaseline && inbase[fp] > 0) { inbase[fp]--; nbase++; next }
  nl++; lid[nl] = $1; lp[nl] = $2; ll[nl] = $3 + 0; lm[nl] = $4; ls[nl] = $5; lfp[nl] = fp
}
END {
  for (k = 1; k <= na; k++) if (expired[k] && !used[k]) warn[++nw] = "accepted risk expired (" auntil[k] "): " araw[k]
  high = 0; for (i = 1; i <= nl; i++) { a = area(lid[i]); if (a !~ /^stack:/) addarea(a); if (highid(lid[i])) high = 1 }
  if (areas ~ /(^|,)(auth-session|abuse-cases|agent-config)(,|$)/) high = 1
  if (enginerr + 0) { high = 1; warn[++nw] = "scanner engine error: results are incomplete - treat this change as unreviewed" }
  risk = high ? "high" : ((nl > 0 || nign > 0 || areas != "" || changedn + 0 > quickmax + 0) ? "elevated" : "low")
  stale = 0; if (nbaseline && mode == "all") for (k in inbase) stale += inbase[k]
  extra = (nsup ? " accepted=" nsup : "") (nbase ? " baselined=" nbase : "") (stale ? " baseline-stale=" stale : "") (nign ? " ignored=" nign : "")
  if (writebase != "") {
    printf "# appsec-review baseline (fingerprint, ID, path) - leads listed here are hidden until the code changes\n" > writebase
    for (i = 1; i <= nl; i++) if (lid[i] != "DES12") printf "%s\t%s\t%s\n", lfp[i], lid[i], lp[i] > writebase
    close(writebase)
    printf "security-scan: baseline written to %s (%d leads)\n", writebase, nl
    exit 0
  }
  if (fmt == "triage") {
    printf "risk=%s leads=%d areas=%s changed=%s files=%d%s\n", risk, nl, (arealist == "" ? "-" : arealist), (changed == "" ? "-" : changed), nfiles, extra
  } else if (fmt == "tsv") {
    for (i = 1; i <= nl; i++) print lid[i] "\t" lp[i] "\t" ll[i] "\t" lm[i] "\t" ls[i]
  } else if (fmt == "sarif") {
    printf "{\"version\":\"2.1.0\",\"$schema\":\"https://json.schemastore.org/sarif-2.1.0.json\",\"runs\":[{\"tool\":{\"driver\":{\"name\":\"appsec-review\",\"version\":\"%s\",\"rules\":[", version
    nr = 0
    for (i = 1; i <= nl; i++) if (!(lid[i] in rule)) { rule[lid[i]] = 1; c = cwe(lid[i]); printf "%s{\"id\":\"%s\",\"shortDescription\":{\"text\":\"%s\"},\"properties\":{\"tags\":[\"security\",\"%s\"%s],\"security-severity\":\"%s\",\"precision\":\"%s\"}}", (nr++ ? "," : ""), js(lid[i]), js(lm[i]), js(area(lid[i])), (c != "" ? ",\"external/cwe/cwe-" c "\"" : ""), sev(lid[i]), prec(lid[i]) }
    printf "]}},\"results\":["
    for (i = 1; i <= nl; i++) {
      printf "%s{\"ruleId\":\"%s\",\"level\":\"%s\",\"message\":{\"text\":\"%s%s\"},\"locations\":[{\"physicalLocation\":{\"artifactLocation\":{\"uri\":\"%s\"}", (i > 1 ? "," : ""), js(lid[i]), (highid(lid[i]) ? "error" : "warning"), js(lm[i]), (ls[i] != "" ? " | " js(ls[i]) : ""), js(lp[i])
      if (ll[i] > 0) printf ",\"region\":{\"startLine\":%d}", ll[i]
      printf "}}],\"partialFingerprints\":{\"appsecReview/v1\":\"%s\"}}", lfp[i]
    }
    print "]}]}"
  } else if (fmt == "codequality") {
    printf "["
    for (i = 1; i <= nl; i++)
      printf "%s{\"type\":\"issue\",\"check_name\":\"%s\",\"description\":\"%s %s\",\"categories\":[\"Security\"],\"severity\":\"%s\",\"fingerprint\":\"%s\",\"location\":{\"path\":\"%s\",\"lines\":{\"begin\":%d}}}", (i > 1 ? "," : ""), js(lid[i]), js(lid[i]), js(lm[i]), (highid(lid[i]) ? "critical" : "major"), hash(lid[i] "|" lp[i] "|" ls[i]), js(lp[i]), (ll[i] > 0 ? ll[i] : 1)
    print "]"
  } else if (fmt == "markdown") {
    printf "### appsec-review: %d lead%s (risk: %s)\n\n", nl, (nl == 1 ? "" : "s"), risk
    if (nl == 0) print "No red flags in the scanned scope. Leads are hints for review, not a security verdict."
    else {
      print "| Location | Check | Lead |"; print "|---|---|---|"
      for (i = 1; i <= nl && i <= cap; i++) printf "| `%s%s` | %s | %s%s |\n", md(lp[i]), (ll[i] > 0 ? ":" ll[i] : ""), lid[i], md(lm[i]), (ls[i] != "" ? " - `" md(ls[i]) "`" : "")
      if (nl > cap) printf "\n...and %d more (run `scan.sh` locally for the full list).\n", nl - cap
    }
    if (extra != "") printf "\n<sub>%s</sub>\n", substr(extra, 2)
  } else {
    printf "security-scan mode=%s%s files=%d leads=%d%s stacks=%s%s (leads need verification; 0 leads != safe)\n", mode, (info != "" ? " " info : ""), nfiles, nl, extra, (stacks == "" ? "-" : stacks), (mode == "diff" ? " risk=" risk " areas=" (arealist == "" ? "-" : arealist) " changed=" changed : "")
    for (i = 1; i <= nl; i++) {
      n[lid[i]]++
      if (n[lid[i]] > cap) continue
      out = (ll[i] > 0 ? lp[i] ":" ll[i] : lp[i]) "  " lid[i] "  " lm[i]
      if (ls[i] != "") out = out "  | " ls[i]
      print out
    }
    for (k in n) if (n[k] > cap) printf "... +%d more %s (use --cap or path mode)\n", n[k] - cap, k
  }
  for (k = 1; k <= nw; k++) { if (fmt == "text") print "security-scan: " warn[k]; else print "security-scan: " warn[k] > "/dev/stderr" }
  if (strict && (nl > 0 || enginerr + 0)) exit 1
}
