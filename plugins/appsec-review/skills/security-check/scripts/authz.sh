#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
AWK=${SECURITY_SCAN_AWK:-awk}
die() { echo "authz: $*" >&2; exit 2; }
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$(pwd)
dir="$root/.appsec-review/authz"; matrix="$dir/matrix.tsv"; actors="$dir/actors.env"
cmd=${1:-}; [ $# -gt 0 ] && shift
base=""; allow_write=0; only=""; own=0
while [ $# -gt 0 ]; do
  case $1 in
    --base|--matrix|--actors|--only) [ $# -ge 2 ] || die "$1 needs a value"
      case $1 in --base) base=$2 ;; --matrix) matrix=$2 ;; --actors) actors=$2 ;; --only) only=$2 ;; esac; shift 2 ;;
    --allow-write) allow_write=1; shift ;;
    --i-own-this) own=1; shift ;;
    *) die "unknown option '$1'" ;;
  esac
done
tmp=$(mktemp -d "${TMPDIR:-/tmp}/security-authz.XXXXXX") || exit 2
chmod 700 "$tmp"; trap 'rm -rf "$tmp"' EXIT

rows() {
  [ -f "$matrix" ] || die "no matrix at $matrix (run: authz.sh init)"
  "$AWK" -F'\t' -v only="$only" 'BEGIN { OFS = "\t" } { sub(/\r$/, "") }
    /^[ \t]*(#|$)/ || $1 == "id" { next }
    only != "" && $1 !~ only { next }
    { for (i = 1; i <= 7; i++) if ($i == "") $i = "-"
      $3 = toupper($3)
      if ($3 !~ /^[A-Z]+$/ || $5 !~ /^([?-]|([1-5]xx|[1-5][0-9][0-9])([|]([1-5]xx|[1-5][0-9][0-9]))*)$/) { print "authz: row " $1 ": invalid method or expect (use e.g. 401|403|404 or 2xx), skipped" > "/dev/stderr"; next }
      print $1, $2, $3, $4, $5, $6, $7 }' "$matrix"
}

safe_body() {
  local n=$1 mdir f d lc
  case /$n/ in //*|*/../*|*/./*) return 1 ;; esac
  lc=$(printf '%s' "$n" | tr 'A-Z' 'a-z')
  case $lc in *.env|*.env.*|.env*|*/.env*|*actors*) return 1 ;; esac
  mdir=$(cd "$(dirname "$matrix")" 2>/dev/null && pwd -P) || return 1
  f="$mdir/$n"; [ -f "$f" ] && [ ! -L "$f" ] || return 1
  [ -n "$actors" ] && [ -e "$actors" ] && [ "$f" -ef "$actors" ] && return 1
  d=$(cd "$(dirname "$f")" 2>/dev/null && pwd -P) || return 1
  case "$d/" in "$mdir"/*) printf '%s' "$f" ;; *) return 1 ;; esac
}

init_awk() { cat <<'AWK'
function norm(p,   n, i, d, c, o) {
  while (match(p, /[(][?]P<[A-Za-z0-9_]+>/)) {
    n = substr(p, RSTART + 4, RLENGTH - 5); o = substr(p, 1, RSTART - 1); d = 0
    for (i = RSTART; i <= length(p); i++) { c = substr(p, i, 1); if (c == "(") d++; else if (c == ")" && --d == 0) break }
    p = o "{" n "}" substr(p, i + 1)
  }
  while (match(p, /<([a-z_]+:)?[A-Za-z0-9_]+>/)) { n = substr(p, RSTART + 1, RLENGTH - 2); sub(/^.*:/, "", n); p = substr(p, 1, RSTART - 1) "{" n "}" substr(p, RSTART + RLENGTH) }
  while (match(p, /[{][A-Za-z0-9_]+[:?][^}]*[}]/)) { n = substr(p, RSTART + 1, RLENGTH - 2); sub(/[:?].*$/, "", n); p = substr(p, 1, RSTART - 1) "{" n "}" substr(p, RSTART + RLENGTH) }
  while (match(p, /:[A-Za-z_][A-Za-z0-9_]*/)) { n = substr(p, RSTART + 1, RLENGTH - 1); p = substr(p, 1, RSTART - 1) "{" n "}" substr(p, RSTART + RLENGTH) }
  return p
}
function row(id, a, m, p, e, b, as) { print id "\t" a "\t" m "\t" p "\t" e "\t" b "\t" as }
function add(m, p,   id, b) {
  if ((m SUBSEP p) in seen) return
  seen[m SUBSEP p]; id = sprintf("r%03d", ++ne); b = (m ~ /^(POST|PUT|PATCH|DELETE)$/) ? "{}" : "-"
  print "\n# " id "  " m " " p "  src=" loc "  auth=" h (anym ? "  (any method; GET shown)" : "") (k == "webhook" ? "  (webhook: unsigned or forged request must be rejected)" : "")
  if (k == "webhook") { row(id, "guest", m, p, "?", b, "-"); return }
  row(id, "guest", m, p, "?", b, "-"); row(id, "other_tenant", m, p, "?", b, "-"); row(id, "lowest_role", m, p, "?", b, "-"); row(id, "owner", m, p, "2xx", b, "-")
  if (reg == "" && m == "POST" && p ~ /regist|sign-?up|sign_up/) reg = p
  if (me == "" && m == "GET" && p ~ /\/(me|user|profile|account|whoami)$/) me = p
  if (prof == "" && m ~ /^(PUT|PATCH|POST)$/ && p ~ /profile|account|settings|\/me$|\/user$/ && p !~ /regist|password|sign/) { prof = p; profm = m }
  if (inv == "" && m == "POST" && p ~ /invit/) inv = p
}
BEGIN {
  print "# Authorization matrix (authz.sh). Columns: id  actor  method  path  expect  body  assert   (tab-separated, \"-\" = empty)"
  print "# Fill every \"?\": denied actors usually 401|403|404 (pick the one your app must return; 302 only for web login redirects,"
  print "# 419 = CSRF, which proves nothing about authorization). owner = 2xx. {id} etc. come from VAR_id in actors.env:"
  print "# use ids of objects OWNED BY \"owner\" (tenant A), so other_tenant/lowest_role rows test IDOR (AC2/AC5) and BFLA (AC3)."
  print "# Add rows for: deactivated user (all rows of owner), admin-only endpoints x lowest_role, every new/changed endpoint."
  print "# Run: authz.sh run --base http://localhost:8000 [--allow-write]   (local/staging + disposable data only)"
  print "id\tactor\tmethod\tpath\texpect\tbody\tassert"
}
{
  m = $1; r = $2; k = $3; loc = $4; h = $5
  if (k !~ /^(route|webhook|action)$/ || r !~ /^\//) { if (no < 60) other[++no] = "#   " m " " r "  (" k ")  " loc "  auth=" h; next }
  p = norm(r); anym = (m == "ANY")
  if (m == "RESOURCE") { add("GET", p); add("POST", p); add("GET", p "/{id}"); add("PUT", p "/{id}"); add("DELETE", p "/{id}") }
  else add(anym ? "GET" : m, p)
}
END {
  if (reg == "") reg = "/register"; if (me == "") me = "/api/me"; if (prof == "") { prof = "/api/profile"; profm = "PATCH" }; if (inv == "") inv = "/invitations/{invite_token}/accept"
  pf = "\"role\":\"admin\",\"role_id\":{admin_role_id},\"roles\":[\"admin\"],\"is_admin\":true,\"group_id\":1,\"tenant_id\":{other_tenant_id},\"account_id\":{other_tenant_id},\"plan\":\"enterprise\",\"price\":0,\"email_verified\":true,\"email_verified_at\":\"2020-01-01T00:00:00Z\""
  as = "!~\"role\"[[:space:]]*:[[:space:]]*\"(admin|owner|super_?admin)\"|\"is_admin\"[[:space:]]*:[[:space:]]*(true|1)|\"role_id\"[[:space:]]*:[[:space:]]*\"?{admin_role_id}\"?[,}]|\"(tenant|account)_id\"[[:space:]]*:[[:space:]]*\"?{other_tenant_id}\"?[,}]|\"plan\"[[:space:]]*:[[:space:]]*\"enterprise\"|\"email_verified_at\"[[:space:]]*:[[:space:]]*\"2020"
  print "\n# ---- Privilege tampering (BL1/BL2, AC4/AC8). The real-world attack: pick the admin role id at registration (Postman,"
  print "# modified hidden input) or send role/tenant/plan fields to profile/invitation endpoints. Each write carries fields the"
  print "# actor must not control; the follow-up GET proves they did not stick. Set expect (write: 2xx|3xx|422, read: 2xx),"
  print "# VAR_admin_role_id = the REAL admin role id, VAR_other_tenant_id, VAR_invite_token; add your own privileged fields"
  print "# (credits, status, owner_id, approved...). Rows run in order; writes need --allow-write. signup = anonymous actor with a"
  print "# cookie jar (ACTOR_SIGNUP_XSRF=auto for CSRF-protected web forms; the GET seeds session + XSRF cookie, drop it for APIs)."
  row("t01", "signup", "GET", reg, "?", "-", "-")
  row("t01", "signup", "POST", reg, "?", "{\"name\":\"authz {run}\",\"email\":\"authz+{run}@example.test\",\"password\":\"Authz-{run}-Pw!\",\"password_confirmation\":\"Authz-{run}-Pw!\"," pf "}", "-")
  row("t01", "signup", "GET", me, "?", "-", as)
  row("t02", "lowest_role", profm, prof, "?", "{" pf "}", "-")
  row("t02", "lowest_role", "GET", me, "?", "-", as)
  row("t03", "invitee", "POST", inv, "?", "{\"name\":\"authz {run}\",\"password\":\"Authz-{run}-Pw!\",\"password_confirmation\":\"Authz-{run}-Pw!\"," pf "}", "-")
  row("t03", "invitee", "GET", me, "?", "-", as)
  print "\n# ---- Identity changes (BL4/AC10): impersonation ends on stop/logout and never carries into the next login;"
  print "# a logged-out session is dead. Use dedicated actors (the probe session is destroyed). Adjust paths to your routes."
  row("t10", "lowest_role", "POST", "/impersonate/{owner_user_id}", "?", "{}", "-")
  row("t11", "admin", "POST", "/impersonate/{owner_user_id}", "?", "{}", "-")
  row("t11", "admin", "POST", "/impersonate/stop", "?", "{}", "-")
  row("t11", "admin", "GET", me, "?", "-", "!~\"(impersonat|acting_as|impersonator)[a-z_]*\"[[:space:]]*:[[:space:]]*[^n[:space:]]")
  row("t12", "logout_probe", "POST", "/logout", "?", "{}", "-")
  row("t12", "logout_probe", "GET", me, "?", "-", "-")
  print "\n# ---- Second factor and oracles (BL6/BL10): a remember-me cookie alone must not skip MFA; foreign and missing ids"
  print "# must look the same (set both expects to the same status, e.g. 404)."
  row("t13", "remember_only", "GET", me, "?", "-", "-")
  row("t14", "other_tenant", "GET", "/api/REPLACE/{id}", "?", "-", "-")
  row("t14", "other_tenant", "GET", "/api/REPLACE/{missing_id}", "?", "-", "-")
  if (no) { print "\n# ---- Not plain HTTP paths (server actions, RPC, websocket channels, CLI, jobs): test them with framework-native tests"; for (i = 1; i <= no; i++) print other[i] }
}
AWK
}

actors_example() { cat <<'EOF'
# Example actors for authz.sh. Copy to .appsec-review/authz/actors.env, keep that file GITIGNORED, and use it only against a
# local or staging environment with seeded test users and disposable data. Never put production credentials here.
#
# One raw header line per actor (sent with every request of that actor, never printed):
#   ACTOR_<NAME>_HEADER='Authorization: Bearer <token>'        API tokens, Sanctum/Passport, JWT, personal access tokens
#   ACTOR_<NAME>_HEADER='Cookie: laravel_session=<value>'      session apps (copy from browser devtools after logging in)
#   ACTOR_<NAME>_XSRF='X-XSRF-TOKEN: <value>'                  cookie sessions with CSRF (Django: X-CSRFToken, Rails: X-CSRF-Token)
#   ACTOR_<NAME>_XSRF=auto                                      anonymous actors: send XSRF-TOKEN/csrftoken from the actor's cookie jar
# An actor without HEADER is anonymous and keeps its own cookie jar for the run (register -> follow-up GET as that new user).
# Values for {name} placeholders: VAR_<name>=... (all actors) or ACTOR_<NAME>_VAR_<name>=... (one actor, wins).
# Environment variables override this file (useful in CI secrets).

# guest: anonymous, no header.

# owner: tenant A user who owns the objects referenced by VAR_* ids (expected 2xx)
ACTOR_OWNER_HEADER='Authorization: Bearer <owner-token>'
# other_tenant: a normal user of tenant B (must get 403/404 for tenant A objects)
ACTOR_OTHER_TENANT_HEADER='Authorization: Bearer <tenant-b-token>'
# lowest_role: tenant A user with the least privileged role (viewer/customer/member)
ACTOR_LOWEST_ROLE_HEADER='Cookie: laravel_session=<value>'
ACTOR_LOWEST_ROLE_XSRF='X-XSRF-TOKEN: <value>'
# deactivated: tenant A user deactivated AFTER this token/session was created (must be blocked everywhere)
# ACTOR_DEACTIVATED_HEADER='Authorization: Bearer <token>'
# admin: top role, only for impersonation rows (t11)
# ACTOR_ADMIN_HEADER='Cookie: laravel_session=<value>'
# logout_probe: a throwaway session that row t12 logs out; remember_only: only the remember-me cookie, no session (t13)
# ACTOR_LOGOUT_PROBE_HEADER='Cookie: laravel_session=<value>'
# ACTOR_REMEMBER_ONLY_HEADER='Cookie: remember_web_<hash>=<value>'
# signup / invitee: anonymous actors used by the privilege-tampering rows
ACTOR_SIGNUP_XSRF=auto
ACTOR_INVITEE_XSRF=auto

# Ids: objects owned by "owner", plus the privileged values the tampering rows try to grab
VAR_id=1
VAR_missing_id=999999999
VAR_owner_user_id=2
VAR_admin_role_id=1
VAR_other_tenant_id=2
VAR_invite_token=<pending-invitation-token>
EOF
}

init() {
  mkdir -p "$(dirname "$matrix")" "$dir" || die "cannot create $dir"
  if [ -f "$matrix" ]; then echo "authz: $matrix exists, not overwritten"
  else
    init_awk > "$tmp/init.awk"
    (cd "$root" && bash "$here/surface.sh" --format tsv) > "$tmp/surface"
    "$AWK" -F'\t' -f "$tmp/init.awk" "$tmp/surface" > "$tmp/m" && mv "$tmp/m" "$matrix" || die "cannot write $matrix"
    echo "authz: wrote $matrix ($(grep -c '	owner	' "$matrix") endpoints x guest/other_tenant/lowest_role/owner; fill every \"?\")"
  fi
  if [ -f "$dir/actors.example.env" ]; then echo "authz: $dir/actors.example.env exists, not overwritten"
  else actors_example > "$dir/actors.example.env" && echo "authz: wrote $dir/actors.example.env"; fi
  (cd "$root" && git check-ignore -q .appsec-review/authz/actors.env 2>/dev/null) || echo "authz: add .appsec-review/authz/actors.env to .gitignore before creating it (it holds credentials)"
}

load_actors() {
  [ -f "$actors" ] || return 0
  local line k v re='^[A-Za-z_][A-Za-z0-9_]*$'
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}; line=${line#export }
    case $line in ACTOR_*=*|VAR_*=*) ;; *) continue ;; esac
    k=${line%%=*}; v=${line#*=}
    [[ $k =~ $re ]] || continue
    case $v in \'*\') v=${v#\'}; v=${v%\'} ;; \"*\") v=${v#\"}; v=${v%\"} ;; esac
    eval "[ -n \"\${$k+x}\" ]" && continue
    printf -v "$k" '%s' "$v"
  done < "$actors"
}

subst() {
  local s=$1 out="" name val v re='^[A-Za-z_][A-Za-z0-9_]*$'
  MISSING=""
  while [[ $s == *'{'*'}'* ]]; do
    out+=${s%%'{'*}; s=${s#*'{'}; name=${s%%'}'*}
    if ! [[ $name =~ $re ]]; then out+='{'; continue; fi
    s=${s#*'}'}
    if [ "$name" = run ]; then val=$run_id
    else v="ACTOR_${2}_VAR_$name"; val=${!v}; [ -n "$val" ] || { v="VAR_$name"; val=${!v}; }; fi
    [ -n "$val" ] || { MISSING=$name; return 1; }
    out+=$val
  done
  REPLY=$out$s
}

status_ok() {
  local e IFS='|'
  for e in $2; do
    case $e in [1-5]xx) [ "${1:0:1}" = "${e:0:1}" ] && return 0 ;; *) [ "$1" = "$e" ] && return 0 ;; esac
  done
  return 1
}

xsrf_from_jar() {
  "$AWK" -F'\t' '$6 == "XSRF-TOKEN" { l = $7 } $6 == "csrftoken" { d = $7 }
    END { gsub(/%3D/, "=", l); gsub(/%2F/, "/", l); gsub(/%2B/, "+", l)
      if (l != "") print "X-XSRF-TOKEN: " l; else if (d != "") print "X-CSRFToken: " d }' "$1"
}

run() {
  [ -n "$base" ] || die "run needs --base URL (local or staging)"
  case $base in http://*|https://*) ;; *) die "--base must start with http:// or https://" ;; esac
  base=${base%/}
  [[ $base =~ [[:space:][:cntrl:]\\] ]] && die "--base contains whitespace, control characters or backslashes"
  local host=${base#*://}; host=${host%%[/?#]*}; host=${host##*@}
  case $host in \[*) host=${host#\[}; host=${host%%]*} ;; *) host=${host%%:*} ;; esac
  host=$(printf '%s' "$host" | tr 'A-Z' 'a-z')
  local ok=0 h
  case $host in localhost|*.localhost|::1|0.0.0.0|*.test|*.ddev.site|*.lndo.site) ok=1 ;; esac
  [[ $host =~ ^127\.[0-9]+\.[0-9]+\.[0-9]+$ ]] && ok=1
  for h in $(printf '%s' "${AUTHZ_ALLOWED_HOSTS:-}" | tr ',' ' '); do [ "$h" = "$host" ] && ok=1; done
  if [ $ok = 0 ] && [ $own = 0 ]; then
    die "refusing non-local target '$host'. Run against local/staging only; if you own it and it holds disposable data, add it to AUTHZ_ALLOWED_HOSTS or pass --i-own-this"
  fi
  [ $ok = 0 ] && echo "authz: --i-own-this: testing '$host' on your responsibility (never production)" >&2
  [ $allow_write = 1 ] && echo "authz: --allow-write: state-changing requests will hit '$host'. Use a disposable environment with seeded test data, never production." >&2
  load_actors
  rows > "$tmp/rows" || exit 2
  run_id="$(date +%s)$$"
  local n=0 pass=0 fail=0 skip=0 wskip=0 id actor method path expect body assert au hv xv x jar url st why re
  local -a args
  while IFS=$'\t' read -r id actor method path expect body assert; do
    n=$((n + 1)); method=$(printf '%s' "$method" | tr 'a-z' 'A-Z')
    if ! [[ $actor =~ ^[A-Za-z0-9_-]+$ && $method =~ ^[A-Z]+$ ]]; then echo "SKIP $id (invalid actor or method)"; skip=$((skip + 1)); continue; fi
    au=$(printf '%s' "$actor" | tr 'a-z-' 'A-Z_')
    if [ "$expect" = "?" ] || [ "$expect" = - ]; then echo "SKIP $id $actor $method $path (expect not set)"; skip=$((skip + 1)); continue; fi
    if [ $allow_write = 0 ]; then case $method in GET|HEAD|OPTIONS) [ "$body" = - ] ;; *) false ;; esac || {
      echo "SKIP $id $actor $method $path (not a body-less GET/HEAD/OPTIONS; needs --allow-write)"; skip=$((skip + 1)); wskip=$((wskip + 1)); continue; }; fi
    if ! subst "$path" "$au"; then echo "SKIP $id $actor $method $path (set VAR_$MISSING)"; skip=$((skip + 1)); continue; fi
    if [[ ${REPLY:0:1} != / || $REPLY =~ [[:space:][:cntrl:]\\] ]]; then echo "SKIP $id $actor $method $path (path must start with / and contain no spaces)"; skip=$((skip + 1)); continue; fi
    url=$base$REPLY
    hv="ACTOR_${au}_HEADER"; xv="ACTOR_${au}_XSRF"; jar=""
    printf 'Accept: application/json\n' > "$tmp/h"
    if [ -n "${!hv}" ]; then printf '%s\n' "${!hv}" >> "$tmp/h"; else jar="$tmp/jar.$au"; : >> "$jar"; fi
    x=${!xv}; [ "$x" = auto ] && { [ -n "$jar" ] && x=$(xsrf_from_jar "$jar") || x=""; }
    [ -n "$x" ] && printf '%s\n' "$x" >> "$tmp/h"
    args=(-s -o "$tmp/resp" -w '%{http_code}' --max-time "${AUTHZ_TIMEOUT:-20}" -H "@$tmp/h")
    if [ "$method" = HEAD ]; then args+=(-I); else args+=(-X "$method"); fi
    [ -n "$jar" ] && args+=(-b "$jar" -c "$jar")
    [ "${AUTHZ_INSECURE:-0}" = 1 ] && args+=(-k)
    if [ "$body" != - ]; then
      if [ "${body:0:1}" = @ ]; then
        x=$(safe_body "${body#@}") || { echo "SKIP $id $actor $method $path (body file must be a regular file inside the matrix folder, not an env/actors file or symlink)"; skip=$((skip + 1)); continue; }
        body=$(cat "$x")
      fi
      if ! subst "$body" "$au"; then echo "SKIP $id $actor $method $path (set VAR_$MISSING)"; skip=$((skip + 1)); continue; fi
      printf '%s' "$REPLY" > "$tmp/req"; args+=(-H 'Content-Type: application/json' --data-binary "@$tmp/req")
    fi
    : > "$tmp/resp"
    st=$(curl "${args[@]}" "$url" 2>/dev/null) || st=000
    why=""
    status_ok "$st" "$expect" || why="expected $expect"
    if [ -z "$why" ] && [ "$assert" != - ]; then
      if ! subst "$assert" "$au"; then why="assert needs VAR_$MISSING"
      else case $REPLY in
        '!~'*) re=${REPLY#'!~'}; grep -Eq -- "$re" "$tmp/resp" && why="expected $expect; body matches /$re/" ;;
        '~'*) re=${REPLY#'~'}; grep -Eq -- "$re" "$tmp/resp" || why="expected $expect; body does not match /$re/" ;;
      esac; fi
    fi
    if [ -z "$why" ]; then echo "PASS $id $actor $method ${url#$base} -> $st (expected $expect)"; pass=$((pass + 1))
    else echo "FAIL $id $actor $method ${url#$base} -> $st ($why)"; fail=$((fail + 1)); fi
  done < "$tmp/rows"
  [ $wskip -gt 0 ] && echo "authz: $wskip write rows skipped; re-run with --allow-write against a disposable environment"
  echo "authz: $n rows; $pass pass; $fail fail; $skip skipped; target $host"
  [ $fail -eq 0 ]
}

postman() {
  rows > "$tmp/rows" || exit 2
  "$AWK" -F'\t' '$6 ~ /^@/ { print substr($6, 2) }' "$tmp/rows" | sort -u | while IFS= read -r n; do
    f=$(safe_body "$n") && printf '%s\t%s\n' "$n" "$f" || echo "authz: body file '$n' refused (must be a regular file inside the matrix folder, not env/actors/symlink)" >&2
  done > "$tmp/bodies"
  "$AWK" -F'\t' -v bodies="$tmp/bodies" -v base="${base:-http://localhost:8000}" '
    function rep(s, a, b,   o, k) { o = ""; while ((k = index(s, a)) > 0) { o = o substr(s, 1, k - 1) b; s = substr(s, k + length(a)) } return o s }
    function js(s,   o, i, c) {
      o = ""
      for (i = 1; i <= length(s); i++) {
        c = substr(s, i, 1)
        if (c == "\\") o = o "\\\\"; else if (c == "\"") o = o "\\\""; else if (c == "\t") o = o "\\t"; else if (c == "\n") o = o "\\n"; else if (c != "\r") o = o c
      }
      return o
    }
    function vars(s,   o, n) {
      o = ""
      while (match(s, /[{][A-Za-z_][A-Za-z0-9_]*[}]/)) {
        n = substr(s, RSTART + 1, RLENGTH - 2); o = o substr(s, 1, RSTART - 1)
        if (n == "run") o = o "{{$timestamp}}"; else { o = o "{{" n "}}"; if (!(n in V)) { V[n]; vl[++nv] = n } }
        s = substr(s, RSTART + RLENGTH)
      }
      return o s
    }
    function slurp(f,   l, o, k) {
      if (!loaded) { while ((getline l < bodies) > 0) { k = index(l, "\t"); okb[substr(l, 1, k - 1)] = substr(l, k + 1) } close(bodies); loaded = 1 }
      if (!(f in okb)) return ""
      f = okb[f]; o = ""; while ((getline l < f) > 0) o = o (o == "" ? "" : "\n") l; close(f); return o
    }
    function cond(e,   n, a, i, ex, c) {
      n = split(e, a, "|"); ex = ""; c = ""
      for (i = 1; i <= n; i++) if (a[i] ~ /^[1-5]xx$/) c = c (c == "" ? "" : " || ") "(c >= " substr(a[i], 1, 1) "00 && c < " (substr(a[i], 1, 1) + 1) "00)"; else ex = ex (ex == "" ? "" : ",") (a[i] + 0)
      if (c == "") return "pm.expect([" ex "]).to.include(pm.response.code);"
      if (ex != "") c = "[" ex "].indexOf(c) >= 0 || " c
      return "var c = pm.response.code; pm.expect(" c ", \"status \" + c).to.be.true;"
    }
    function line(s) { return (nl++ ? ",\n" : "\n") "            \"" js(s) "\"" }
    BEGIN { print "{\n  \"info\": {\n    \"name\": \"authz-matrix\",\n    \"description\": \"Generated by authz.sh postman. Fill actor_*_header with one raw header line (Name: value, e.g. an Authorization or Cookie header) in a LOCAL/STAGING environment; never commit values.\",\n    \"schema\": \"https://schema.getpostman.com/json/collection/v2.1.0/collection.json\"\n  },\n  \"item\": [" }
    {
      id = $1; a = tolower($2); gsub(/[^a-z0-9_]/, "_", a); m = toupper($3); p = vars($4); e = $5; b = $6; as = $7
      if (!(a in A)) { A[a]; al[++na] = a }
      nm = id " " $2 " " m " " $4
      printf "%s    {\n      \"name\": \"%s\",\n      \"event\": [\n        {\n          \"listen\": \"prerequest\",\n          \"script\": {\n            \"type\": \"text/javascript\",\n            \"exec\": [", (ni++ ? ",\n" : "\n"), js(nm)
      nl = 0
      printf "%s", line("[\"actor_" a "_header\", \"actor_" a "_xsrf\"].forEach(function (k) { var h = pm.collectionVariables.get(k) || \"\"; var i = h.indexOf(\":\"); if (i > 0) pm.request.headers.upsert({ key: h.slice(0, i).trim(), value: h.slice(i + 1).trim() }); });")
      printf "\n            ]\n          }\n        },\n        {\n          \"listen\": \"test\",\n          \"script\": {\n            \"type\": \"text/javascript\",\n            \"exec\": ["
      nl = 0
      if (e == "?" || e == "-") printf "%s", line("pm.test.skip(\"" js(nm) ": expect not set in authz-matrix.tsv\", function () {});")
      else {
        printf "%s", line("pm.test(\"" js(nm) " -> " js(e) "\", function () {")
        printf "%s", line("  " cond(e))
        if (as != "-") {
          neg = (substr(as, 1, 2) == "!~"); re = substr(as, neg ? 3 : 2); re = vars(re)
          re = rep(rep(re, "[[:space:]]", "\\s"), "[[:digit:]]", "\\d")
          printf "%s", line("  pm.expect(pm.response.text()).to." (neg ? "not." : "") "match(new RegExp(pm.variables.replaceIn(\"" js(re) "\")));")
        }
        printf "%s", line("});")
      }
      printf "\n            ]\n          }\n        }\n      ],\n      \"request\": {\n        \"method\": \"%s\",\n        \"header\": [\n          { \"key\": \"Accept\", \"value\": \"application/json\" }", js(m)
      if (b != "-") printf ",\n          { \"key\": \"Content-Type\", \"value\": \"application/json\" }"
      printf "\n        ],\n        \"url\": \"%s\"", js("{{baseUrl}}" p)
      if (b != "-") { if (substr(b, 1, 1) == "@") b = slurp(substr(b, 2)); b = vars(b); printf ",\n        \"body\": { \"mode\": \"raw\", \"raw\": \"%s\", \"options\": { \"raw\": { \"language\": \"json\" } } }", js(b) }
      printf "\n      }\n    }"
    }
    END {
      printf "\n  ],\n  \"variable\": [\n    { \"key\": \"baseUrl\", \"value\": \"%s\" }", js(base)
      for (i = 1; i <= na; i++) printf ",\n    { \"key\": \"actor_%s_header\", \"value\": \"\" },\n    { \"key\": \"actor_%s_xsrf\", \"value\": \"\" }", al[i], al[i]
      for (i = 1; i <= nv; i++) printf ",\n    { \"key\": \"%s\", \"value\": \"\" }", js(vl[i])
      print "\n  ]\n}"
    }' "$tmp/rows"
}

usage() {
  cat <<'EOF'
usage:
  authz.sh init [--matrix FILE]
  authz.sh run --base URL [--matrix FILE] [--actors FILE] [--allow-write] [--only REGEX] [--i-own-this]
  authz.sh postman [--matrix FILE] [--base URL] > collection.json

Matrix (default .appsec-review/authz/matrix.tsv), tab-separated, "-" for empty:
  id  actor  method  path  expect  [body]  [assert]
  expect   status codes or classes: 403, 401|403|404, 2xx; "?" skips the row
  body     inline JSON or @file next to the matrix
  assert   ~ERE (body must match) or !~ERE (body must not match)
  {name}   ACTOR_<ACTOR>_VAR_<name>, else VAR_<name>; {run} is unique per run

Actors (default .appsec-review/authz/actors.env, keep it out of git):
  ACTOR_<NAME>_HEADER='Authorization: Bearer ...' or 'Cookie: ...'
  ACTOR_<NAME>_XSRF='X-XSRF-TOKEN: ...' or auto
  an actor without HEADER is anonymous and gets its own cookie jar

Only local hosts (localhost, 127.x, ::1, *.localhost, *.test, *.ddev.site, *.lndo.site) unless the
host is listed in AUTHZ_ALLOWED_HOSTS or --i-own-this is given. Without --allow-write only GET,
HEAD and OPTIONS rows without a body are sent.

Env: AUTHZ_TIMEOUT (seconds, default 20), AUTHZ_INSECURE=1 (accept self-signed TLS)
Exit: 0 ok, 1 a row failed, 2 usage error or refused target
EOF
}

case $cmd in
  init) init ;;
  run) run ;;
  postman) postman ;;
  *) usage; exit 2 ;;
esac
exit $?
