#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
AWK=${SECURITY_SCAN_AWK:-awk}
usage() {
  cat <<'EOF'
usage: surface.sh [--format tsv|text] [PATH...]

Lists HTTP routes, server actions, RPC, websocket channels, webhooks, CLI commands and jobs
(default: the whole repository, without dependencies and tests).
tsv columns: method, route, kind (route|action|rpc|ws|cli|webhook|job), file:line, auth hint.
The auth hint is "?" when nothing auth-related is visible near the route.
EOF
}

fmt=tsv; paths=()
while [ $# -gt 0 ]; do
  case $1 in --format) fmt=${2:-}; shift; [ $# -gt 0 ] && shift ;; -h|--help) usage; exit 0 ;; *) paths+=("$1"); shift ;; esac
done
case $fmt in tsv|text) ;; *) echo "surface: unknown format '$fmt' (tsv|text)" >&2; exit 2 ;; esac
TESTS='(^|/)(tests?|spec|specs|__tests__|__mocks__|fixtures|e2e|cypress|testdata|src/test)/|[.](test|spec)[.][a-z]+$|(^|/)test_[^/]*[.]py$|_test[.](go|py)$|Tests?[.](php|cs|java|kt)$|_spec[.]rb$'
EXT='[.](php|py|rb|m?js|cjs|jsx|ts|tsx|mts|java|kt|cs|go|rs|graphql|gql|proto)$|[.]routing[.]yml$|(^|/)etc/webapi[.]xml$'
tmp=$(mktemp -d "${TMPDIR:-/tmp}/security-surface.XXXXXX") || exit 1
trap 'rm -rf "$tmp"' EXIT
if root=$(git rev-parse --show-toplevel 2>/dev/null); then
  [ ${#paths[@]} -gt 0 ] || cd "$root" || exit 1
  git -c core.quotepath=false ls-files --cached --others --exclude-standard -- "${paths[@]}" > "$tmp/ls"
else
  [ ${#paths[@]} -gt 0 ] || paths=(.)
  find "${paths[@]}" -type f | sed 's|^\./||' > "$tmp/ls"
fi
"$AWK" -v gex="$SECURITY_GEX" -v tx="$TESTS" -v ext="$EXT" '$0 !~ gex && $0 !~ tx && $0 ~ ext && !seen[$0]++' "$tmp/ls" \
  | while IFS= read -r f; do { [ -f "$f" ] && [ ! -L "$f" ]; } || continue; case $f in /*) printf '%s\0' "$f" ;; *) printf './%s\0' "$f" ;; esac; done > "$tmp/files"

cat > "$tmp/surface.awk" <<'AWK'
function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
function q1(s) { return match(s, /"[^"]*"|'[^']*'|`[^`]*`/) ? substr(s, RSTART + 1, RLENGTH - 2) : "" }
function lastw(s) { sub(/[^A-Za-z0-9_]+$/, "", s); return match(s, /[A-Za-z0-9_]+$/) ? substr(s, RSTART) : "" }
function apath(s) {
  if (match(s, /(value|path|url)[ \t]*[=:][ \t]*[{[]?[ \t]*["'`]/)) return q1(substr(s, RSTART))
  return match(s, /[(][ \t]*[{[]?[ \t]*["'`]/) ? q1(substr(s, RSTART)) : "" }
function join(a, b,   r) { r = (b ~ /^\/?$/) ? a : a "/" b; gsub(/\/\/+/, "/", r); return r ~ /^\// ? r : "/" r }
function addh(a, b) { if (b == "" || index(" " a " ", " " b " ")) return a; return a == "" ? b : a " " b }
function clean(t,   o, c) {
  gsub(/["' \t]/, "", t); sub(/^[.]/, "", t); sub(/^#[[]/, "", t)
  o = gsub(/[(]/, "(", t); c = gsub(/[)]/, ")", t); while (c++ < o) t = t ")"
  if (t ~ /^(without)?[Mm]iddleware/) { gsub(/[][]/, "", t); if (sub(/^middleware=>/, "middleware(", t)) t = t ")" }
  if (t ~ /^permission_callback/) t = (t ~ /__return_true/) ? "public(__return_true)" : "permission_callback"
  return substr(t, 1, 60) }
function hints(s,   o) { o = ""; while (match(s, HRX)) { o = addh(o, clean(substr(s, RSTART, RLENGTH))); s = substr(s, RSTART + RLENGTH) } return o }
function argh(s,   o, t) { o = ""; while (match(s, ARX)) { t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); o = addh(o, clean(t)) } return o }
function verbs(s, dflt,   o, t) {
  o = ""
  while (match(s, /GET|POST|PUT|PATCH|DELETE|HEAD|OPTIONS/)) { t = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); if (!index("|" o "|", "|" t "|")) o = (o == "") ? t : o "|" t }
  return o == "" ? dflt : o }
function mlist(s, dflt,   r, i) {
  if (!match(s, /methods?['"]?[ \t]*(=>|=|:)[ \t]*/)) return dflt
  r = substr(s, RSTART + RLENGTH)
  i = (r ~ /^(array[(]|[[{(])/) ? match(r, /[])}]/) : match(r, /[,)]/)
  return verbs(toupper(i ? substr(r, 1, i) : r), dflt) }
function kebab(s,   i, c, o) { o = ""; for (i = 1; i <= length(s); i++) { c = substr(s, i, 1); if (c ~ /[A-Z]/) { if (i > 1) o = o "-"; c = tolower(c) } o = o c } return o }
function seg(p,   n, a, i, r) {
  n = split(p, a, "/"); r = ""
  for (i = 1; i <= n; i++) {
    if (a[i] == "" || a[i] ~ /^[(].*[)]$/ || a[i] ~ /^@/ || a[i] == "index") continue
    gsub(/[[]+([.][.][.])?/, "{", a[i]); gsub(/[]]+/, "}", a[i]); sub(/=[^}]*}/, "}", a[i]); r = r "/" a[i] }
  return r == "" ? "/" : r }
function remix(p,   n, a, i, r, s) {
  sub(/\/route[.][a-z]+$/, "", p); sub(/[.][a-z]+$/, "", p); gsub(/[.]/, "/", p); n = split(p, a, "/"); r = ""
  for (i = 1; i <= n; i++) {
    s = a[i]; gsub(/[()]/, "", s)
    if (s == "" || s == "index" || s ~ /^_/) continue
    sub(/_$/, "", s); if (s == "$") s = "{splat}"; else if (s ~ /^[$]/) s = "{" substr(s, 2) "}"
    r = r "/" s }
  return r == "" ? "/" : r }
function emit(m, r, k, ln, h,   n, a, i) {
  if (k == "route" && tolower(r) ~ /webhook|callback|notify|(^|[^a-z])ipn([^a-z]|$)/) k = "webhook"
  n = split(m, a, "|")
  for (i = 1; i <= n; i++) { on++; om[on] = (a[i] ~ /^(ALL|ANY|HANDLE|HANDLEFUNC)$/) ? "ANY" : (a[i] == "WEBSOCKET") ? "WS" : a[i]; or_[on] = r; ok[on] = k; ol[on] = ln; oh[on] = h; of[on] = !nofh } }
function endfile(   i, h, key) {
  if (dn && dpath != "") emit(dm, dpath, "route", dln, dh)
  if (fb ~ /^(pages|nuxt)$/) emit(fm, fr, "route", fdl ? fdl : 1, "")
  for (i = 1; i <= on; i++) {
    key = om[i] SUBSEP or_[i] SUBSEP ol[i]; if (key in done) continue; done[key] = 1
    h = oh[i]; if (of[i] && (h == "" || h ~ /^(logged-in|admin-app)/)) h = addh(h, fh)
    print om[i] "\t" or_[i] "\t" ok[i] "\t" curf ":" ol[i] "\t" (h == "" ? "?" : h) }
  on = 0; delete done }
function init(f,   p, b) {
  lang = ""; base = ""; fb = ""; fr = ""; fm = "ANY"; fdl = 0; yiic = ""; psr = ""; jo = ""
  if (f ~ /[.]php$/) lang = "php"; else if (f ~ /[.]py$/) lang = "py"; else if (f ~ /[.]rb$/) lang = "rb"
  else if (f ~ /[.](m?js|cjs|jsx|ts|tsx|mts)$/) lang = "ts"; else if (f ~ /[.](java|kt)$/) lang = "java"
  else if (f ~ /[.]cs$/) lang = "cs"; else if (f ~ /[.]go$/) lang = "go"; else if (f ~ /[.]rs$/) lang = "rs"
  else if (f ~ /[.](graphql|gql)$/) lang = "gql"; else if (f ~ /[.]proto$/) lang = "proto"
  else if (f ~ /[.]routing[.]yml$/) lang = "drupal"; else if (f ~ /webapi[.]xml$/) lang = "magento"
  deco = (lang ~ /^(py|php|ts|java|cs|rs)$/)
  pn = 0; ph = ""; pcls = ""; pmr = ""; cpre = ""; ch = ""; cn = ""; depth = 0; gn = 0; rn = 0; ck = ""; on = 0; fh = ""; nfh = 0
  waitsig = 0; gq = ""; svc = ""; pkg = ""; dn = 0; mgu = ""; code = 0; sa = 0; lastfn = ""; isres = 0; inact = 0
  delete vp; delete vh
  b = f; sub(/^.*\//, "", b)
  if (f ~ /(^|\/)routes\/api[.]php$/) base = "/api"
  if (lang == "php" && f ~ /(^|\/)controllers\/[A-Za-z0-9]+Controller[.]php$/) {
    yiic = b; sub(/Controller[.]php$/, "", yiic); yiic = kebab(yiic)
    if (match(f, /(^|\/)modules\/[^\/]+\/controllers\//)) { p = substr(f, RSTART, RLENGTH); sub(/^\/?modules\//, "", p); sub(/\/controllers\/$/, "", p); yiic = p "/" yiic } }
  if (lang == "php" && match(f, /(^|\/)modules\/[^\/]+\/controllers\/front\//)) { p = substr(f, RSTART, RLENGTH); sub(/^\/?modules\//, "", p); sub(/\/.*/, "", p); psr = "/index.php?fc=module&module=" p "&controller=" b; sub(/[.]php$/, "", psr) }
  if (lang == "php" && match(f, /(^|\/)components\/com_[a-z0-9_]+\//) && f ~ /\/(src\/Controller\/[A-Za-z0-9]+|controllers\/[a-z0-9_]+|controller)[.]php$/) {
    jo = substr(f, RSTART, RLENGTH); sub(/^.*components\//, "", jo); sub(/\/$/, "", jo)
    jctl = (b == "controller.php") ? "" : tolower(b); sub(/(controller)?[.]php$/, "", jctl); jadm = (f ~ /(^|\/)administrator\//) }
  if (lang == "py" && match(f, /(^|\/)management\/commands\/[a-z0-9_]+[.]py$/) && b != "__init__.py") { sub(/[.]py$/, "", b); emit("CLI", "manage.py " b, "cli", 1, "") }
  if (lang != "ts") return
  if (match(f, /(^|\/)app\/routes\//)) { fb = "remix"; fr = remix(substr(f, RSTART + RLENGTH)) }
  else if (match(f, /(^|\/)app\//) && f ~ /\/route[.](m?[jt]s|[jt]sx)$/) { p = substr(f, RSTART + RLENGTH); sub(/route[.][a-z]+$/, "", p); fb = "next"; fr = seg(p) }
  else if (match(f, /(^|\/)pages\/api\//)) { p = "api/" substr(f, RSTART + RLENGTH); sub(/[.][a-z]+$/, "", p); fb = "pages"; fr = seg(p) }
  else if (match(f, /(^|\/)server\/(api|routes)\//)) {
    p = substr(f, RSTART + RLENGTH); sub(/[.][a-z]+$/, "", p); if (f ~ /server\/api\//) p = "api/" p
    if (match(p, /[.](get|post|put|patch|delete|head|options)$/)) { fm = toupper(substr(p, RSTART + 1)); p = substr(p, 1, RSTART - 1) }
    fb = "nuxt"; fr = seg(p) }
  else if (match(f, /(^|\/)src\/routes\//) && f ~ /\/[+](server|page[.]server)[.][jt]s$/) { p = substr(f, RSTART + RLENGTH); fb = (p ~ /[+]server/) ? "sk" : "skp"; sub(/[^\/]*$/, "", p); fr = seg(p) } }
function push(m, r, k) { pn++; pm_[pn] = m; pr_[pn] = r; pk_[pn] = k; pl_[pn] = FNR }
function anno(l) {
  if (lang == "py") return l ~ /^[ \t]*@/
  if (lang == "php" || lang == "rs") return l ~ /^[ \t]*(#[[]|[*])/
  if (lang == "cs") return l ~ /^[ \t]*[[][A-Za-z]/
  return l ~ /^[ \t]*(@[A-Za-z]|[*])/ }
function annoline(l,   v, i) {
  ph = addh(ph, hints(l))
  if (lang == "py") {
    if (match(l, /@[A-Za-z_][A-Za-z0-9_]*[.](route|get|post|put|patch|delete|head|options|websocket|api_route)[(]/)) {
      v = substr(l, RSTART + 1, RLENGTH - 2); i = index(v, ".")
      push((substr(v, i + 1) ~ /route$/) ? mlist(l, "GET") : toupper(substr(v, i + 1)), join(vp[substr(v, 1, i - 1)], apath(l)), (v ~ /websocket$/) ? "ws" : "route")
      ph = addh(ph, vh[substr(v, 1, i - 1)])
    } else if (l ~ /@([A-Za-z_]+[.])?(shared_task|task|periodic_task)([(]|[ \t]*$)/) push("JOB", "=fn", "job")
  } else if (lang == "php") {
    if (l ~ /(#[[]|@)Route[(]/) push(mlist(l, "ANY"), apath(l), "route")
    else if (l ~ /#[[]AsCommand[(]/) push("CLI", q1(l), "cli")
  } else if (lang == "ts") {
    if (match(l, /@(Get|Post|Put|Patch|Delete|All|Options|Head)[(]/)) push(toupper(substr(l, RSTART + 1, RLENGTH - 2)), apath(l), "route")
    else if (l ~ /@Controller[(]/) pcls = apath(l)
    else if (l ~ /@Resolver[(]/) isres = 1
    else if (isres && match(l, /@(Query|Mutation|Subscription)[(]/)) push(toupper(substr(l, RSTART + 1, RLENGTH - 2)), "=fn", "rpc")
    else if (l ~ /@SubscribeMessage[(]/) push("EVENT", q1(l), "ws")
    else if (l ~ /@(MessagePattern|EventPattern)[(]/) push("RPC", q1(l) == "" ? "=fn" : q1(l), "rpc")
  } else if (lang == "java") {
    if (match(l, /@(Get|Post|Put|Patch|Delete|Request)Mapping([(]|[ \t]*$)/)) { v = substr(l, RSTART + 1); v = substr(v, 1, index(v, "Mapping") - 1); push(v == "Request" ? mlist(l, "ANY") : toupper(v), apath(l), "route") }
    else if (l ~ /@(MessageMapping|SubscribeMapping)[(]/) push("EVENT", apath(l), "ws")
    else if (l ~ /@(Scheduled|KafkaListener|RabbitListener|JmsListener|SqsListener)/) push("JOB", "=fn", "job")
  } else if (lang == "cs") {
    if (match(l, /[[]Http(Get|Post|Put|Patch|Delete|Head|Options)/)) push(toupper(substr(l, RSTART + 5, RLENGTH - 5)), apath(substr(l, RSTART)), "route")
    if (match(l, /[[ ,]Route[(]/)) pmr = apath(substr(l, RSTART))
  } else if (lang == "rs") {
    if (match(l, /#[[](get|post|put|patch|delete|head|options)[(]/)) push(toupper(substr(l, RSTART + 2, RLENGTH - 3)), apath(l), "route")
    else if (l ~ /#[[]route[(]/) push(mlist(l, "ANY"), apath(l), "route") } }
function classline(l,   i) {
  cn = l; sub(/^.*(class|interface|record|object)[ \t]+/, "", cn); match(cn, /^[A-Za-z0-9_]*/); cn = substr(cn, 1, RLENGTH)
  if (lang == "py") { pn = 0; ph = ""; cpre = ""; ch = ""; return }
  ch = ph; cpre = pcls
  for (i = 1; i <= pn; i++) if (pk_[i] == "route") { if (cpre == "") cpre = pr_[i] } else emit(pm_[i], pr_[i] == "=fn" ? cn : pr_[i], pk_[i], pl_[i], ph)
  if (cpre == "") cpre = pmr
  pn = 0; ph = ""; pcls = ""; pmr = ""
  if (lang == "cs" && l ~ /:[ \t]*Hub([<{ \t]|$)/) emit("WS", cn, "ws", FNR, ch) }
function flush(name,   i, r, c) {
  if (lang == "cs" && pmr != "") { if (pn == 0) push("ANY", pmr, "route"); for (i = 1; i <= pn; i++) if (pr_[i] == "") pr_[i] = pmr }
  c = cn; sub(/Controller$/, "", c)
  for (i = 1; i <= pn; i++) {
    r = pr_[i]
    if (r == "=fn") r = name
    else if (lang != "py") {
      if (lang == "cs" && r ~ /^~?\//) { sub(/^~/, "", r) } else r = join(cpre, r)
      gsub(/[[]controller[]]/, c, r); gsub(/[[]action[]]/, name, r) }
    emit(pm_[i], r, pk_[i], pl_[i], addh(ch, ph)) }
  pn = 0; ph = ""; pmr = "" }
function fname(l,   i) { i = index(l, "("); if (i) l = substr(l, 1, i - 1); return lastw(l) }
function sigline(l) { ph = addh(ph, hints(l)); if (lang == "rs") ph = addh(ph, argh(l)) }
function lpre(   i, p) { p = base; for (i = 1; i <= gn; i++) p = p "/" gp[i]; return p }
function lmw(   i, h) { h = ""; for (i = 1; i <= gn; i++) h = addh(h, gh[i]); return h }
function lar(s, ln,   m, r, v, h) {
  h = hints(s)
  if (s ~ /Broadcast::channel[(]/) { emit("CHANNEL", q1(substr(s, index(s, "channel("))), "ws", ln, "callback"); return }
  if (s ~ /Artisan::command[(]/) { emit("CLI", q1(substr(s, index(s, "command("))), "cli", ln, ""); return }
  if (s ~ /(->|Route::)group[(]/) {
    if (s ~ /[{][ \t]*$/) { gn++; gd[gn] = depth; gh[gn] = h; gp[gn] = match(s, /prefix[(][ \t]*["']|'prefix'[ \t]*=>[ \t]*["']/) ? q1(substr(s, RSTART + RLENGTH - 1)) : "" }
    return }
  if (!match(s, /(Route::|->)(get|post|put|patch|delete|options|any|match|resource|apiResource|view)[ \t]*[(]/)) return
  v = substr(s, RSTART, RLENGTH); sub(/^(Route::|->)/, "", v); sub(/[ \t]*[(]$/, "", v); r = substr(s, RSTART + RLENGTH)
  if (v == "match") { m = verbs(toupper(substr(r, 1, index(r, "]"))), "ANY"); r = substr(r, index(r, "]") + 1) }
  else m = (v ~ /esource$/) ? "RESOURCE" : (v == "view") ? "GET" : toupper(v)
  emit(m, join(lpre(), q1(r)), "route", ln, addh(lmw(), h)) }
function wprest(s, ln,   a, ns, i, m) {
  a = substr(s, index(s, "register_rest_route") + 19); sub(/^[ \t]*[(]/, "", a); i = index(a, ",")
  ns = substr(a, 1, i - 1); a = substr(a, i + 1); ns = (ns ~ /["']/) ? q1(ns) : "{namespace}"
  m = ""; if (s ~ /READABLE/) m = "GET"; if (s ~ /CREATABLE|EDITABLE/) m = m "|POST"; if (s ~ /EDITABLE/) m = m "|PUT|PATCH"; if (s ~ /DELETABLE/) m = m "|DELETE"
  sub(/^[|]/, "", m); if (s ~ /ALLMETHODS/) m = "ANY"; if (m == "") m = mlist(s, "GET")
  emit(m, join("/wp-json/" ns, q1(a)), "route", ln, hints(s)) }
function csmap(s, ln,   a, v, rv, m, p, h) {
  a = s; v = ""
  if (match(a, /^[ \t]*(var[ \t]+|[A-Za-z_<>.]+[ \t]+)?[A-Za-z_][A-Za-z0-9_]*[ \t]*=[ \t]*/)) { v = substr(a, 1, RLENGTH); sub(/[ \t]*=[ \t]*$/, "", v); sub(/^.*[ \t]/, "", v); a = substr(a, RLENGTH + 1) }
  match(a, /[A-Za-z_][A-Za-z0-9_]*/); rv = substr(a, RSTART, RLENGTH)
  if (!match(a, /[.]Map[A-Za-z]+/)) return
  m = substr(a, RSTART + 4, RLENGTH - 4); a = substr(a, RSTART + RLENGTH); p = q1(a); h = addh(vh[rv], hints(s))
  if (m == "Group") { if (v != "") { vp[v] = join(vp[rv], p); vh[v] = h } return }
  emit(m == "Hub" ? "WS" : (m == "Methods") ? verbs(a, "ANY") : toupper(m), join(vp[rv], p), m == "Hub" ? "ws" : "route", ln, h) }
function rcall(l,   s, v, rv, p, rest, m, chain) {
  if (!match(l, VRX)) return 0
  s = substr(l, 1, RSTART - 1); v = substr(l, RSTART + 1, RLENGTH - 1); sub(/[ \t]*[(].*$/, "", v)
  rest = substr(l, RSTART + RLENGTH - 1); p = q1(rest); rest = substr(rest, length(p) + 3)
  chain = ""; if (match(s, /([.][A-Za-z_$][A-Za-z0-9_$]*[(][^()]*[)])+$/)) { chain = substr(s, RSTART); s = substr(s, 1, RSTART - 1) }
  rv = match(s, /[A-Za-z_$][A-Za-z0-9_$]*$/) ? substr(s, RSTART) : ""
  if (rv == "" || (rv ~ (lang == "go" ? GORECV : NORECV) && v !~ /^Handle/)) return 0
  m = toupper(v)
  if (v ~ /^Handle/) { if (match(p, /^[A-Z]+[ \t]+\//)) { m = substr(p, 1, index(p, " ") - 1); p = substr(p, RLENGTH) } if (match(l, /[.]Methods[(][^)]*/)) m = verbs(substr(l, RSTART, RLENGTH), "ANY") }
  if (p !~ /^[\/*]/) return 0
  sub(/,[^,]*$/, "", rest); nofh = 1
  emit(m, join(vp[rv] lpre(), p), "route", FNR, addh(addh(vh[rv], lmw()), argh(chain rest)))
  nofh = 0; return 1 }
function rails(l,   t, w, arg, p, h, i) {
  if (l ~ /^[ \t]*end([ \t]|$)/) { if (rn) rn--; return }
  t = trim(l); w = t; sub(/[ \t(].*$/, "", w)
  arg = t; sub(/^[A-Za-z_]+[ \t(]*/, "", arg); arg = (arg ~ /^["']/) ? q1(arg) : match(arg, /^:[A-Za-z0-9_]+/) ? substr(arg, 2, RLENGTH - 1) : ""
  p = ""; h = ""
  for (i = 1; i <= rn; i++) { if (rp[i] ~ /^@/) sub(/\/:[a-z_]+_id$/, rp[i] == "@m" ? "/:id" : "", p); else p = p rp[i]; h = addh(h, rh[i]) }
  if (w ~ /^resources?$/) emit("RESOURCE", join(p, arg), "route", FNR, h)
  else if (w ~ /^(get|post|put|patch|delete|match)$/) emit(w == "match" ? verbs(toupper(substr(t, index(t, "via"))), "ANY") : toupper(w), join(p, arg), "route", FNR, h)
  else if (w == "root") emit("GET", join(p, ""), "route", FNR, h)
  else if (w == "devise_for") emit("ANY", join(p, arg), "route", FNR, addh(h, "devise"))
  else if (w == "mount" && match(t, /(=>|at:)[ \t]*["']/)) emit("ANY", join(p, q1(substr(t, RSTART))), "route", FNR, h)
  if (t !~ /[ \t]do([ \t]*[|][^|]*[|])?[ \t]*$/) return
  rn++; rp[rn] = ""; rh[rn] = ""
  if (w == "resources") { rp[rn] = "/" arg "/:" arg "_id"; sub(/ies_id$/, "y_id", rp[rn]); sub(/s_id$/, "_id", rp[rn]) }
  else if (w == "resource" || w == "namespace") rp[rn] = "/" arg
  else if (w == "scope") rp[rn] = match(t, /path:[ \t]*["']/) ? "/" q1(substr(t, RSTART)) : (t ~ /module:|as:|constraints/) ? "" : "/" arg
  else if (w == "member") rp[rn] = "@m"
  else if (w == "collection") rp[rn] = "@c"
  else if (w ~ /^authenticated?$/) rh[rn] = "authenticate(" arg ")"
  else if (w == "constraints" && t ~ /admin|auth|role/) rh[rn] = "constraints" }
function braces(l,   t, o, c) {
  t = l; gsub(/"[^"]*"|'[^']*'|`[^`]*`/, "", t); o = gsub(/[{]/, "", t); c = gsub(/[}]/, "", t); depth += o - c
  while (gn > 0 && depth <= gd[gn]) gn--
  if (inact && depth <= adepth) inact = 0 }
function cdone(l,   t, o, c) {
  if (ck == "csm") return (l ~ /;[ \t]*$/ || cc >= 40)
  t = cs; gsub(/"[^"]*"|'[^']*'/, "", t)
  if (ck == "lar") { o = gsub(/[{]/, "", t); c = gsub(/[}]/, "", t); return ((o == c && l ~ /;[ \t]*$/) || (cs ~ /group[(]/ && l ~ /[{][ \t]*$/) || cc >= 40) }
  o = gsub(/[(]/, "", t); c = gsub(/[)]/, "", t)
  return (o <= c || cc >= 30) }
BEGIN {
  HRX = "(without)?[Mm]iddleware[(][^)]*[)]|'middleware'[ \t]*=>[ \t]*([[][^]]*[]]|[^,)]*)|@(UseGuards|PreAuthorize|PostAuthorize|Secured|RolesAllowed|PermitAll|DenyAll|Public|Roles|Auth|IsGranted|Security|login_required|permission_required|staff_member_required|user_passes_test|jwt_required|auth_required|requires_auth|roles_required|roles_accepted|admin_required|[a-z_]+[.]login_required)([(][^)]*[)])?|#[[]IsGranted[(][^)]*[)]|[[](Authorize|AllowAnonymous)[^]]*[]]|(login_required|staff_member_required|permission_required)[(][^)]*[)]?|(Depends|Security)[(][^)]*(user|User|auth|Auth|token|Token|admin|Admin|perm|Perm|role|Role|scope|Scope|session|Session|current|Current|login|Login)[^)]*[)]|[.](RequireAuthorization|AllowAnonymous)[(][^)]*[)]|permission_callback[^,)]*"
  ARX = "[A-Za-z0-9_$.]*(auth|Auth|AUTH|jwt|Jwt|JWT|login|Login|guard|Guard|protect|Protect|role|Role|admin|Admin|permission|Permission|session|Session|verify|Verify|ensure|Ensure|require|Require|Identity|Claims|Bearer|signed|Signed)[A-Za-z0-9_$.]*([(][^)]*[)])?"
  FHRX = "getServerSession|auth[(][)]|currentUser|requireUser|requireAuth|getUser[(]|locals[.]user|context[.]user|requireUserSession|getUserSession|withAuth|isAuthenticated|verifySession|validateRequest|AccessControl|[$]auth[ \t]*=[ \t]*true|isLogged[(]|->authorise[(]|current_user_can[(]|denyAccessUnlessGranted[(]|->authorize[(]|Gate::(allows|authorize|denies)|permission_classes|current_user[.]is_|request[.]user[.]is_|before_action[^#]*(authenticate|authorize|require)[A-Za-z_!]*"
  VRX = "[.](get|post|put|patch|delete|all|options|head|GET|POST|PUT|PATCH|DELETE|OPTIONS|HEAD|Any|Get|Post|Put|Patch|Delete|All|Options|Head|Handle|HandleFunc)[ \t]*[(][ \t]*[\"'`]"
  NORECV = "^(api|apiClient|http|https|axios|client|instance|request|req|res|this|fetcher|ky|got|superagent|agent|rest|cy|mock|nock|cache|redis|map|params|headers|searchParams|url|cookies|session|store|config|httpClient|c|ctx)$"
  GORECV = "^(client|httpClient|c|ctx|req|resp|res)$"
  CLASSRX = "(^|[ \t])(class|interface|record|object)[ \t]+[A-Za-z_]"
  CMT = "^[ \t]*(//|#[^[]|#$|/[*]|<!--)" }
FNR == 1 { if (curf != "") endfile(); curf = FILENAME; sub(/^[.]\//, "", curf); init(curf) }
{ mainline() }
function mainline(   a, h, i, m, p, rv, t, w, v) {
  line = $0; sub(/\r$/, "", line)
  if (lang == "" || line ~ /^[ \t]*$/ || line ~ CMT) return
  if (nfh < 3 && lang ~ /^(php|ts|py|rb)$/ && match(line, FHRX)) { t = clean(substr(line, RSTART, RLENGTH)); if (!index(fh, t)) { fh = addh(fh, "in-file:" t); nfh++ } }
  if (ck == "") {
    if (lang == "php" && line ~ /(Route|Broadcast)::[a-zA-Z]+[ \t]*[(]|Artisan::command[(]/) ck = "lar"
    else if (lang == "php" && line ~ /register_rest_route[ \t]*[(]/) ck = "wp"
    else if (lang == "py" && line ~ /^[ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]*=[ \t]*(Blueprint|APIRouter)[(]/) ck = "pyv"
    else if (lang == "cs" && line ~ /[.]Map(Get|Post|Put|Patch|Delete|Methods|Group|Hub)[ \t]*(<[A-Za-z0-9_.]+>)?[(]/) ck = "csm"
    if (ck != "") { cl = FNR; cs = ""; cc = 0 } }
  if (ck != "") {
    cs = cs " " line; cc++
    if (cdone(line)) {
      if (ck == "lar") lar(cs, cl); else if (ck == "wp") wprest(cs, cl); else if (ck == "csm") csmap(cs, cl)
      else { match(cs, /[A-Za-z_][A-Za-z0-9_]*/); v = substr(cs, RSTART, RLENGTH); vh[v] = hints(cs); vp[v] = match(cs, /(url_)?prefix[ \t]*=[ \t]*["']/) ? join("", q1(substr(cs, RSTART + RLENGTH - 1))) : "" }
      ck = "" }
    braces(line); return }
  if (deco) {
    if (waitsig) { sigline(line); if (line ~ /:[ \t]*(#.*)?$/ || ++waitsig > 15) { flush(signame); waitsig = 0 } return }
    if (anno(line)) { annoline(line); braces(line); return }
    if (line ~ CLASSRX) classline(line)
    else if (pn || ph != "" || pcls != "" || pmr != "") {
      if (lang == "py" && line !~ /^[ \t]*(async[ \t]+)?def[ \t]/) { pn = 0; ph = "" }
      else { signame = fname(line); sigline(line); if (lang == "py" && line !~ /:[ \t]*(#.*)?$/) waitsig = 1; else flush(signame) } }
  } else if (line ~ CLASSRX) { cn = line; sub(/^.*class[ \t]+/, "", cn); sub(/[^A-Za-z0-9_].*$/, "", cn) }
  if (lang == "php") {
    if (match(line, /add_action[ \t]*[(][ \t]*["'](wp_ajax_|admin_post_)[A-Za-z0-9_-]+/)) {
      a = q1(substr(line, RSTART)); u = (a ~ /^wp_ajax_/) ? "/wp-admin/admin-ajax.php?action=" : "/wp-admin/admin-post.php?action="
      sub(/^(wp_ajax_|admin_post_)/, "", a); h = "logged-in(any-role)"; if (sub(/^nopriv_/, "", a)) h = "public(nopriv)"
      emit("ANY", u a, "action", FNR, h) }
    if (yiic != "" && match(line, /public[ \t]+function[ \t]+action[A-Z][A-Za-z0-9]*/)) { a = substr(line, RSTART, RLENGTH); sub(/.*function[ \t]+action/, "", a); emit("ANY", "/" yiic "/" kebab(a), "route", FNR, "") }
    if (psr != "" && line ~ /class[ \t]+[A-Za-z0-9_]+ModuleFrontController/) emit("ANY", psr, "route", FNR, "")
    if (psr != "" && match(line, /function[ \t]+displayAjax[A-Za-z0-9_]+/)) { a = substr(line, RSTART, RLENGTH); sub(/.*displayAjax/, "", a); emit("ANY", psr "&ajax=1&action=" a, "action", FNR, "") }
    if (jo != "" && match(line, /public[ \t]+function[ \t]+[A-Za-z][A-Za-z0-9_]*[ \t]*[(]/)) { a = fname(substr(line, RSTART)); if (a !~ /^(getModel|getView|allow[A-Z]|getRedirect|postSaveHook)/) emit("ANY", "/index.php?option=" jo "&task=" (jctl == "" ? "" : jctl ".") a, "route", FNR, jadm ? "admin-app(login)" : "") }
    if (line ~ /class[ \t].*implements.*ShouldQueue/) emit("JOB", cn, "job", FNR, "")
    if (match(line, /[$]signature[ \t]*=[ \t]*["']/)) { a = q1(substr(line, RSTART)); sub(/[ \t].*$/, "", a); emit("CLI", a, "cli", FNR, "") }
  } else if (lang == "py") {
    if (curf ~ /(^|\/)urls([.]py$|\/)/ && match(line, /^[ \t]*(re_path|path|url)[(][ \t]*r?["']/) && (line !~ /include[(]/ || line ~ /admin[.]site/)) {
      p = q1(substr(line, RSTART)); if (substr(p, 1, 1) == "^") p = substr(p, 2); sub(/[$]$/, "", p)
      emit("ANY", join("", p), "route", FNR, addh(hints(line), (line ~ /admin[.]site/) ? "admin.site(staff)" : ""))
    } else if (curf ~ /(^|\/)urls([.]py$|\/)/ && match(line, /[.]register[(][ \t]*r?["']/)) emit("RESOURCE", join("", q1(substr(line, RSTART))), "route", FNR, "")
  } else if (lang == "rb") {
    if (curf ~ /(^|\/)config\/routes([.]rb$|\/)/) rails(line)
    else if (match(line, /^[ \t]*class[ \t]+[A-Za-z0-9_:]+[ \t]*<[ \t]*(ApplicationCable::Channel|ApplicationJob|ActiveJob::Base)/)) emit(line ~ /Cable/ ? "CHANNEL" : "JOB", cn, line ~ /Cable/ ? "ws" : "job", FNR, "")
    else if (line ~ /include[ \t]+Sidekiq::(Job|Worker)/) emit("JOB", cn, "job", FNR, "")
  } else if (lang == "ts") {
    if (line ~ /^[ \t]*["']use server["']/) { if (code == 0) sa = 1; else if (lastfn != "") emit("POST", "action:" lastfn, "action", lastfl, "") }
    if (line !~ /^[ \t]*[*]/) code++
    if (match(line, /(async[ \t]+)?function[ \t]+[A-Za-z0-9_]+|(const|let)[ \t]+[A-Za-z0-9_]+[ \t]*=[ \t]*async/)) { a = substr(line, RSTART, RLENGTH); sub(/[ \t]*=[ \t]*async$/, "", a); lastfn = lastw(a); lastfl = FNR }
    if (sa && match(line, /^export[ \t]+(default[ \t]+)?(async[ \t]+function|const)[ \t]+[A-Za-z0-9_]+/)) emit("POST", "action:" lastw(substr(line, RSTART, RLENGTH)), "action", FNR, "")
    if (fb ~ /^(next|sk)$/ && match(line, /^export[ \t]+((async[ \t]+)?function|const|let)[ \t]+(GET|POST|PUT|PATCH|DELETE|HEAD|OPTIONS|fallback)[^A-Za-z0-9_]/)) { a = lastw(substr(line, RSTART, RLENGTH - 1)); emit(a == "fallback" ? "ANY" : a, fr, "route", FNR, "") }
    if (fb == "next" && line ~ /^export[ \t]*[{]/) { t = line; while (match(t, /as[ \t]+(GET|POST|PUT|PATCH|DELETE)/)) { emit(lastw(substr(t, RSTART, RLENGTH)), fr, "route", FNR, ""); t = substr(t, RSTART + RLENGTH) } }
    if (fb ~ /^(remix|skp)$/ && match(line, /^export[ \t]+((async[ \t]+)?function|const|let)[ \t]+(loader|action|load)[^A-Za-z0-9_]/)) { a = lastw(substr(line, RSTART, RLENGTH - 1)); if (a != "action") emit("GET", fr, "route", FNR, ""); else emit("POST", fr, "action", FNR, "") }
    if (fb == "skp" && line ~ /^export[ \t]+const[ \t]+actions[^A-Za-z0-9_]/) { inact = 1; adepth = depth }
    else if (inact && depth == adepth + 1 && match(line, /^[ \t]*(async[ \t]+)?[A-Za-z_][A-Za-z0-9_]*[ \t]*(:|[(])/)) { a = substr(line, RSTART, RLENGTH); sub(/[ \t]*(:|[(])$/, "", a); a = lastw(a); emit("POST", a == "default" ? fr : fr "?/" a, "action", FNR, "") }
    if (fb ~ /^(pages|nuxt)$/ && !fdl && line ~ /^export[ \t]+default/) fdl = FNR
    if (match(line, /^[ \t]*[A-Za-z_$][A-Za-z0-9_$]*[.]use[(][ \t]*[^ \t"'`]/)) { v = trim(substr(line, 1, index(line, ".") - 1)); vh[v] = addh(vh[v], argh(substr(line, RSTART + RLENGTH - 1))) }
    else if (match(line, /(io|wss|nsp|server|[A-Za-z]*[Nn]amespace)[.]on[(][ \t]*["']connection/)) emit("WS", "connection", "ws", FNR, vh["io"])
    else if (match(line, /socket[.]on[(][ \t]*["'][^"']+/) && line !~ /["'](disconnect|disconnecting|error)["']/) emit("EVENT", q1(substr(line, RSTART)), "ws", FNR, vh["io"])
    else rcall(line)
  } else if (lang == "go") {
    if (match(line, /[A-Za-z_][A-Za-z0-9_]*[ \t]*:?=[ \t]*[A-Za-z_][A-Za-z0-9_]*[.](Group|PathPrefix)[(][ \t]*"/)) {
      a = substr(line, RSTART, RLENGTH); i = RSTART + RLENGTH; v = a; sub(/[ \t]*:?=.*$/, "", v); rv = a; sub(/^[^=]*=[ \t]*/, "", rv); sub(/[.].*$/, "", rv)
      p = q1(substr(line, i - 1)); vp[v] = join(vp[rv], p); vh[v] = addh(vh[rv], argh(substr(line, i + length(p))))
    } else if (match(line, /[.](Route|Group)[(]("[^"]*"[ \t]*,[ \t]*)?func/) && line ~ /[{][ \t]*$/) { gn++; gd[gn] = depth; gh[gn] = ""; gp[gn] = q1(substr(line, RSTART)) }
    else if (match(line, /^[ \t]*[A-Za-z_][A-Za-z0-9_]*[.]Use[(]/)) { v = trim(substr(line, 1, index(line, ".") - 1)); a = argh(substr(line, RSTART + RLENGTH)); if (gn) gh[gn] = addh(gh[gn], a); else vh[v] = addh(vh[v], a) }
    else rcall(line)
  } else if (lang == "rs" && match(line, /[.]route[(][ \t]*"/)) {
    a = substr(line, RSTART + RLENGTH - 1); p = q1(a); a = substr(a, length(p) + 3); m = ""; t = a
    while (match(t, /(^|[^A-Za-z0-9_])(get|post|put|patch|delete|head|options|any)[(]/)) { w = substr(t, RSTART, RLENGTH); t = substr(t, RSTART + RLENGTH); sub(/^[^a-z]/, "", w); w = toupper(substr(w, 1, length(w) - 1)); if (!index("|" m "|", "|" w "|")) m = (m == "") ? w : m "|" w }
    emit(m == "" ? "ANY" : m, join("", p), "route", FNR, argh(a))
  } else if (lang == "gql") {
    if (match(line, /^[ \t]*(extend[ \t]+)?type[ \t]+(Query|Mutation|Subscription)([^A-Za-z0-9_]|$)/)) { gq = substr(line, RSTART, RLENGTH); sub(/^.*type[ \t]+/, "", gq); gq = toupper(lastw(gq)) }
    else if (gq != "" && line ~ /^[ \t]*[}]/) gq = ""
    else if (gq != "" && match(line, /^[ \t]*[A-Za-z_][A-Za-z0-9_]*[ \t]*[(:]/)) {
      a = trim(substr(line, 1, RLENGTH - 1)); h = ""; t = line
      while (match(t, /@(auth|guard|can|hasRole|hasPermission|requiresAuth|isAuthenticated|authenticated|aws_[a-z_]+|public|allow)([(][^)]*[)])?/)) { h = addh(h, clean(substr(t, RSTART, RLENGTH))); t = substr(t, RSTART + RLENGTH) }
      emit(gq, a, "rpc", FNR, h) }
  } else if (lang == "proto") {
    if (match(line, /^[ \t]*package[ \t]+[A-Za-z0-9_.]+/)) { pkg = substr(line, RSTART, RLENGTH); sub(/^[ \t]*package[ \t]+/, "", pkg) }
    if (match(line, /^[ \t]*service[ \t]+[A-Za-z0-9_]+/)) svc = lastw(substr(line, RSTART, RLENGTH))
    if (match(line, /^[ \t]*rpc[ \t]+[A-Za-z0-9_]+/)) emit("RPC", "/" (pkg == "" ? "" : pkg ".") svc "/" lastw(substr(line, RSTART, RLENGTH)), "rpc", FNR, "")
  } else if (lang == "drupal") {
    if (line ~ /^[A-Za-z0-9_.-]+:[ \t]*$/) { if (dn && dpath != "") emit(dm, dpath, "route", dln, dh); dn = 1; dln = FNR; dpath = ""; dm = "ANY"; dh = "" }
    else if (dn && match(line, /^[ \t]+path:[ \t]*/)) { dpath = substr(line, RLENGTH + 1); gsub(/["' \t]/, "", dpath) }
    else if (dn && line ~ /^[ \t]+methods:/) dm = verbs(toupper(line), "ANY")
    else if (dn && match(line, /^[ \t]+_(permission|access|role|entity_access|entity_create_access|custom_access|user_is_logged_in|access_[a-z_]+|csrf_token|csrf_request_header_token)[ \t]*:/)) {
      a = trim(substr(line, 1, RLENGTH - 1)); v = substr(line, RLENGTH + 1); gsub(/["'\t]/, "", v); v = trim(v)
      dh = addh(dh, (a == "_access" && toupper(v) == "TRUE") ? "public(_access)" : a "(" v ")") }
  } else if (lang == "magento") {
    if (match(line, /<route[ \t][^>]*url="[^"]*"/)) { a = substr(line, RSTART, RLENGTH); sub(/.*url="/, "", a); mgu = substr(a, 1, length(a) - 1); mgm = "ANY"; mgl = FNR; mgh = ""; if (match(line, /method="[A-Za-z]+"/)) mgm = toupper(substr(line, RSTART + 8, RLENGTH - 9)) }
    if (mgu != "" && match(line, /<resource[ \t]+ref="[^"]*"/)) { a = substr(line, RSTART, RLENGTH); sub(/.*ref="/, "", a); a = substr(a, 1, length(a) - 1); mgh = addh(mgh, a == "anonymous" ? "public(anonymous)" : a == "self" ? "self" : "acl(" a ")") }
    if (mgu != "" && line ~ /<\/route>/) { emit(mgm, mgu, "route", mgl, mgh); mgu = "" } }
  braces(line) }
END { if (curf != "") endfile() }
AWK

per=""; "$AWK" --version 2>/dev/null | head -1 | grep -q '^GNU Awk' && per="-n 1"
[ -s "$tmp/files" ] && xargs -0 $per "$AWK" -f "$tmp/surface.awk" < "$tmp/files" > "$tmp/out"
: >> "$tmp/out"
if [ "$fmt" = tsv ]; then cat "$tmp/out"; exit 0; fi
"$AWK" -F'\t' '
  { n++; if ($5 == "?") q++; if ($5 ~ /public/) pub++; printf "%-8s %-46s %-8s %-44s %s\n", $1, $2, $3, $4, $5 }
  END { printf "%d entry points; %d without a visible auth hint (?); %d marked public\n", n, q, pub }' "$tmp/out"
