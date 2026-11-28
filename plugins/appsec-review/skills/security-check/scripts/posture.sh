#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
AWK=${SECURITY_SCAN_AWK:-awk}
UA="appsec-review-posture/1.0"; MAXREQ=120; EVIL=appsec-review.invalid; TAB=$(printf '\t')
usage() {
  cat <<'EOF'
usage: posture.sh --authorized URL [--stack id,id] [--delay ms] [--timeout s] [--format text|tsv]

  --authorized   confirm the target is yours or you have written permission to test it
  --stack        extra probes for these detect.sh ids (stacks are also guessed from the response)
  --delay        pause between requests in ms (default 150)
  --timeout      per-request timeout in seconds (default 10)
EOF
}

auth=0 target="" stacks_arg="" delay=150 tmo=10 fmt=text
while [ $# -gt 0 ]; do
  case $1 in
    --authorized) auth=1; shift ;;
    --stack|--delay|--timeout|--format)
      [ $# -ge 2 ] || { echo "security-posture: $1 needs a value"; usage; exit 0; }
      case $1 in --stack) stacks_arg=$2 ;; --delay) delay=$2 ;; --timeout) tmo=$2 ;; --format) fmt=$2 ;; esac; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    -*) echo "security-posture: unknown option '$1'"; usage; exit 0 ;;
    *) target=$1; shift ;;
  esac
done
if [ $auth != 1 ]; then
  echo "security-posture: refusing to run without --authorized."
  echo "  This probes a live deployment. Use it only on applications you own or have written permission to test"
  echo "  (staging first); never on third-party sites. Confirm the target, then: posture.sh --authorized <base-url>"
  exit 0
fi
[ -n "$target" ] || { usage; exit 0; }
case $fmt in text|tsv) ;; *) echo "security-posture: unknown format '$fmt'"; exit 0 ;; esac
case $delay in ''|*[!0-9]*) delay=150 ;; esac
case $tmo in ''|*[!0-9]*|0) tmo=10 ;; esac
case $stacks_arg in *[!a-z0-9,\ -]*) echo "security-posture: --stack takes detect.sh ids (a-z, 0-9, -), comma-separated"; exit 0 ;; esac

case $target in http://*|https://*) ;; *) echo "security-posture: target must start with http:// or https://"; exit 0 ;; esac
case $target in *[[:space:][:cntrl:]\\\'\"\`\<\>]*) echo "security-posture: target contains whitespace, quotes or control characters"; exit 0 ;; esac
scheme=${target%%://*}; rest=${target#*://}
hostport=${rest%%[/?#]*}; path=${rest#"$hostport"}; path=${path%%[?#]*}
case $hostport in *@*) echo "security-posture: credentials in the URL are not allowed (the probe never authenticates)"; exit 0 ;; ''|:*) echo "security-posture: no host in '$target'"; exit 0 ;; esac
case $hostport in \[*\]:*) port=${hostport##*]:} ;; \[*) port="" ;; *:*) port=${hostport##*:} ;; *) port="" ;; esac
host=${hostport%:"$port"}; [ -n "$port" ] || host=$hostport
case $port in *[!0-9]*) echo "security-posture: invalid port in '$target'"; exit 0 ;; esac
while :; do case $path in */) path=${path%/} ;; *) break ;; esac; done
origin="$scheme://$hostport"; base="$origin$path"

tmp=$(mktemp -d "${TMPDIR:-/tmp}/security-posture.XXXXXX") || exit 0
chmod 700 "$tmp"; trap 'rm -rf "$tmp"' EXIT
: > "$tmp/f"; : > "$tmp/seen"
dsec=$("$AWK" -v m="$delay" 'BEGIN { printf "%.3f", m / 1000 }')
nreq=0 stop="" kopt="" fails=0 RC=0

add() {
  printf '%s\t%s\t%s\t%s\n' "$1" "$2" "$3" "$(printf '%s' "$4" | tr '\t\r\n' '   ' | tr -d '\000-\037\177')" >> "$tmp/f"
}
pace() { [ $nreq -gt 0 ] && [ "$delay" -gt 0 ] && { sleep "$dsec" 2>/dev/null || sleep 1; }; nreq=$((nreq + 1)); }

req() {
  local m=$1 u=$2; shift 2
  ST=000 CT="" LOC="" CL="" LEN=0 HSH=0
  [ -z "$stop" ] || return 1
  [ $nreq -lt $MAXREQ ] || { stop="request budget ($MAXREQ) reached"; return 1; }
  pace; : > "$tmp/h"; : > "$tmp/b"
  if [ "$m" = HEAD ]; then
    curl -q -s -g -I $kopt -A "$UA" -m "$tmo" --connect-timeout "$tmo" -D "$tmp/h" -o /dev/null "$@" "$u" 2>/dev/null; RC=$?
  else
    curl -q -s -g -X "$m" $kopt -A "$UA" -H 'Accept: text/html,application/xhtml+xml,*/*;q=0.8' -m "$tmo" \
      --connect-timeout "$tmo" -D "$tmp/h" -o - "$@" "$u" 2>/dev/null | head -c 262144 | tr -d '\000' > "$tmp/b"
    RC=${PIPESTATUS[0]}
  fi
  "$AWK" '{ sub(/\r$/, "") }
    /^HTTP\/[0-9.]+ [0-9][0-9][0-9]/ { st = $2; ct = loc = cl = ""; next }
    { n = index($0, ":"); if (!n) next; k = tolower(substr($0, 1, n - 1)); v = substr($0, n + 1); sub(/^[ \t]+/, "", v) }
    k == "content-type" { ct = tolower(v); sub(/;.*/, "", ct) }
    k == "location" { loc = v }
    k == "content-length" { cl = v }
    END { print (st == "" ? "000" : st); print ct; print loc; print cl }' "$tmp/h" > "$tmp/m"
  { IFS= read -r ST; IFS= read -r CT; IFS= read -r LOC; IFS= read -r CL; } < "$tmp/m"
  set -- $(cksum < "$tmp/b"); HSH=$1 LEN=$2
  case $ST in
    000) fails=$((fails + 1)); [ $fails -lt 3 ] || stop="target stopped responding (curl exit $RC)"; return 1 ;;
    429) stop="rate limited (HTTP 429)"; return 1 ;;
  esac
  fails=0; return 0
}
hv() { "$AWK" -v k="$1" '{ sub(/\r$/, "") } /^HTTP\// { v = "" }
  { n = index($0, ":"); if (n && tolower(substr($0, 1, n - 1)) == k) { v = substr($0, n + 1); sub(/^[ \t]+/, "", v) } } END { print v }' "$tmp/h"; }
hits() { "$AWK" -v re="$1" 'BEGIN { n = split(re, p, "&&") } { sub(/\r$/, ""); for (i = 1; i <= n; i++) if ($0 ~ p[i]) c[i]++ }
  END { for (i = 1; i <= n; i++) if (!c[i]) { print 0; exit } print c[1] }' "$2"; }
soft404() {
  local i tol d
  for i in 1 2; do
    [ -n "${BST[$i]}" ] && [ "$ST" = "${BST[$i]}" ] || continue
    [ "$HSH" = "${BHS[$i]}" ] && return 0
    tol=$((64 + 4 * ${#2})); [ $((BLN[i] / 20)) -gt $tol ] && tol=$((BLN[i] / 20))
    d=$((LEN - BLN[i])); [ $d -lt 0 ] && d=$((-d))
    [ $d -le $tol ] && [ "$(hits "$1" "$tmp/b$i")" -gt 0 ] && return 0
  done
  return 1
}

passive_sigs() { cat <<'EOF'
Laravel debug page (Ignition/Whoops) ~~ window[.]ignite|ignition-config|Whoops container|laravel-exceptions-renderer|vendor/laravel/framework/src ~~ H ~~ CFG1
Symfony debug toolbar or exception page ~~ sfwdt|sf-toolbar|sf-dump|symfony/http-kernel ~~ H ~~ CFG1
Laravel Debugbar injected ~~ phpdebugbar|PhpDebugBar ~~ H ~~ CFG1
Django DEBUG=True technical page ~~ DEBUG = True|Using the URLconf defined in ~~ H ~~ CFG1
Django debug toolbar injected ~~ djDebug|djdt ~~ H ~~ CFG1
Rails development exception page ~~ Action Controller: Exception caught|Rails[.]root: ~~ H ~~ CFG1
Werkzeug debugger ~~ Werkzeug Debugger|__debugger__ ~~ H ~~ CFG1
Next.js development build ~~ "buildId":"development" ~~ H ~~ CFG1
Vite dev server ~~ /@vite/client ~~ H ~~ CFG1
ASP.NET error page (YSOD) ~~ Server Error in ' ~~ M ~~ CFG1
Spring Whitelabel error page with exception details ~~ Whitelabel Error Page&&java[.]|springframework|Exception ~~ M ~~ CFG1
stack trace in response ~~ Traceback [(]most recent call last|at java[.]lang[.]|at org[.]springframework[.]|node_modules/express/|/vendor/symfony/ ~~ M ~~ CFG1
PHP errors displayed ~~ <b>(Fatal error|Warning|Notice|Parse error|Deprecated)</b>: ~~ M ~~ CFG1
directory listing ~~ <title>Index of /|Directory listing for / ~~ M ~~ AC9
EOF
}
passive_sigs > "$tmp/passive"
passive() {
  case $CT in *html*) ;; *) return 0 ;; esac
  "$AWK" -F' ~~ ' -v url="$1" -v seen="$tmp/seen" -v out="$tmp/f" '
    FNR == NR { np++; lab[np] = $1; sv[np] = $3; cid[np] = $4; k[np] = split($2, x, "&&"); for (j = 1; j <= k[np]; j++) pr[np, j] = x[j]; next }
    { sub(/\r$/, ""); for (i = 1; i <= np; i++) for (j = 1; j <= k[i]; j++) if (!((i, j) in hit) && $0 ~ pr[i, j]) hit[i, j] = 1 }
    END {
      while ((getline l < seen) > 0) done[l] = 1
      for (i = 1; i <= np; i++) {
        if (lab[i] in done) continue
        for (j = 1; j <= k[i]; j++) if (!((i, j) in hit)) break
        if (j > k[i]) { printf "%s\t%s\t%s\t%s\n", sv[i], cid[i], url, lab[i] >> out; print lab[i] >> seen }
      }
    }' "$tmp/passive" "$tmp/b"
}

headers() {
  "$AWK" -v url="$1" -v https="$([ "$scheme" = https ] && echo 1 || echo 0)" '
    function clean(s) { gsub(/[^ -~]/, "?", s); return length(s) > 80 ? substr(s, 1, 77) "..." : s }
    function add(sv, id, ev) { printf "%s\t%s\t%s\t%s\n", sv, id, url, ev }
    function directive(csp, name,   n, i, d) { n = split(csp, d, ";"); for (i = 1; i <= n; i++) { sub(/^[ ]+/, "", d[i]); if (index(d[i], name " ") == 1) return d[i] } return "" }
    { sub(/\r$/, "") }
    /^HTTP\// { split("", h); nc = 0; next }
    { n = index($0, ":"); if (!n) next; k = tolower(substr($0, 1, n - 1)); v = substr($0, n + 1); sub(/^[ \t]+/, "", v); sub(/[ \t]+$/, "", v) }
    k == "set-cookie" { ck[++nc] = v; next }
    { h[k] = (k in h) ? h[k] ", " v : v }
    END {
      html = (h["content-type"] ~ /html/)
      if (https) {
        hs = tolower(h["strict-transport-security"])
        if (hs == "") add("M", "CFG2", "no Strict-Transport-Security header")
        else if (match(hs, /max-age=[0-9]+/) && substr(hs, RSTART + 8, RLENGTH - 8) + 0 < 15552000) add("L", "CFG2", "HSTS max-age=" substr(hs, RSTART + 8, RLENGTH - 8) " (< 15552000, 180 days)")
      }
      if (html) {
        csp = tolower(h["content-security-policy"])
        if (csp == "") add("L", "CFG2", "no Content-Security-Policy" (("content-security-policy-report-only" in h) ? " (report-only only)" : ""))
        else {
          sd = directive(csp, "script-src"); if (sd == "") sd = directive(csp, "default-src")
          if (sd ~ /unsafe-inline/ && sd !~ /nonce-|sha(256|384|512)-|strict-dynamic/) add("L", "CFG2", "CSP script-src allows unsafe-inline")
          if (sd ~ /unsafe-eval/) add("L", "CFG2", "CSP script-src allows unsafe-eval")
        }
        if (csp !~ /frame-ancestors/ && !("x-frame-options" in h)) add("M", "CFG2", "no CSP frame-ancestors and no X-Frame-Options (clickjacking)")
        if (tolower(h["x-content-type-options"]) != "nosniff") add("L", "CFG2", "no X-Content-Type-Options: nosniff")
        rp = tolower(h["referrer-policy"])
        if (rp == "") add("L", "CFG2", "no Referrer-Policy")
        else if (rp ~ /unsafe-url|no-referrer-when-downgrade/) add("L", "CFG2", "weak Referrer-Policy: " clean(rp))
        if (!("permissions-policy" in h)) add("I", "CFG2", "no Permissions-Policy")
      }
      if (h["server"] ~ /[0-9]/) add("L", "CFG2", "Server header discloses version: " clean(h["server"]))
      if ("x-powered-by" in h) add("L", "CFG2", "X-Powered-By: " clean(h["x-powered-by"]))
      if (("x-aspnet-version" in h) || ("x-aspnetmvc-version" in h)) add("L", "CFG2", "X-AspNet(Mvc)-Version header discloses version")
      if (("x-debug-token" in h) || ("x-debug-token-link" in h)) add("H", "CFG1", "X-Debug-Token header: Symfony profiler enabled")
      for (i = 1; i <= nc; i++) {
        name = ck[i]; sub(/=.*/, "", name); name = clean(name); ln = tolower(name)
        at = index(ck[i], ";") ? tolower(substr(ck[i], index(ck[i], ";"))) : ""
        if (at ~ /max-age=0|expires=thu, 01 jan 1970/) continue
        sess = (ln ~ /sess|sid|auth|token|remember|jwt|login|logged|identity/ && ln !~ /csrf|xsrf/)
        if (sess && sname == "") sname = name
        if (https && at !~ /;[ ]*secure([ ;]|$)/) add(sess ? "M" : "L", "AUTH7", "cookie " name " without Secure")
        if (sess && at !~ /;[ ]*httponly([ ;]|$)/) add("M", "AUTH7", "session cookie " name " without HttpOnly")
        if (at !~ /;[ ]*samesite=/) add("L", "AUTH7", "cookie " name " without SameSite")
        else if (at ~ /samesite=none/ && at !~ /;[ ]*secure([ ;]|$)/) add("M", "AUTH7", "cookie " name " SameSite=None without Secure")
        if (sess && https && name !~ /^__(Host|Secure)-/) add("I", "AUTH7", "session cookie " name ": consider the __Host- prefix")
      }
      cc = tolower(h["cache-control"])
      if (sname != "" && html && (cc ~ /public|immutable|s-maxage/ || cc !~ /no-store|private|no-cache/))
        add("M", "BL8", "HTML response sets session cookie " sname " with Cache-Control: " (cc == "" ? "(none)" : clean(cc)) " (shared-cache lead)")
    }' "$tmp/h" > "$tmp/hf"
  "$AWK" -F'\t' -v old="$tmp/f" 'FILENAME == old { s[$1 FS $2 FS $4] = 1; next } !(($1 FS $2 FS $4) in s)' "$tmp/f" "$tmp/hf" > "$tmp/hn"
  cat "$tmp/hn" >> "$tmp/f"
}

fingerprint() { cat "$tmp/h" "$tmp/b" | "$AWK" '{ l = tolower($0) }
  l ~ /laravel_session/ { s["laravel"] = 1 }
  l ~ /x-powered-by: php|phpsessid/ { s["php"] = 1 }
  l ~ /wp-content\/|wp-includes\/|\/wp-json/ { s["wordpress"] = 1 }
  l ~ /x-debug-token|sf_redirect|\/_wdt\// { s["symfony"] = 1 }
  l ~ /csrfmiddlewaretoken|set-cookie: csrftoken=/ { s["django"] = 1 }
  l ~ /__next_data__|\/_next\/static|x-powered-by: next[.]js/ { s["next"] = 1 }
  l ~ /__nuxt|\/_nuxt\// { s["nuxt"] = 1 }
  l ~ /ng-version=/ { s["angular"] = 1 }
  l ~ /x-drupal-|drupal-settings-json|content="drupal/ { s["drupal"] = 1 }
  l ~ /content="joomla|\/media\/jui\// { s["joomla"] = 1 }
  l ~ /prestashop/ { s["prestashop"] = 1 }
  l ~ /x-magento|mage\/cookies|\/static\/version[0-9]+\/frontend\// { s["magento"] = 1 }
  l ~ /jsessionid/ { s["java"] = 1 }
  l ~ /x-application-context|whitelabel error page/ { s["spring"] = 1 }
  l ~ /asp[.]net_sessionid|x-aspnet-version|x-powered-by: asp[.]net|__viewstate|[.]aspnetcore[.]/ { s["dotnet"] = 1 }
  l ~ /x-powered-by: express|connect[.]sid|\/@vite\/client/ { s["node"] = 1 }
  l ~ /csrf-param" content="authenticity_token|x-runtime:/ { s["rails"] = 1 }
  l ~ /server: (werkzeug|gunicorn|uvicorn)/ { s["python"] = 1 }
  l ~ /yii_csrf_token|_csrf-(frontend|backend)/ { s["yii"] = 1 }
  END { for (k in s) print k }'; }

probes() { cat <<'EOF'
* ~~ env ~~ /.env ~~ - ~~ C ~~ AC9 ~~ .env file
* ~~ body ~~ /.git/HEAD ~~ ^ref: refs/ ~~ C ~~ AC9 ~~ git metadata (.git/HEAD)
* ~~ body ~~ /.git/config ~~ ^[[]core ~~ C ~~ AC9 ~~ git config (.git/config)
* ~~ file ~~ /backup.zip /backup.tar.gz /backup.sql ~~ - ~~ C ~~ AC9 ~~ backup archive or database dump
* ~~ body ~~ /.vscode/sftp.json ~~ "(host|remotePath|password)"[[:space:]]*: ~~ C ~~ AC9 ~~ editor SFTP config (may hold credentials)
* ~~ body ~~ /.svn/entries ~~ ^(8|9|10|12)$ ~~ H ~~ AC9 ~~ Subversion metadata
* ~~ body ~~ /.hg/requires ~~ ^(revlogv1|store|fncache|dotencode|generaldelta)$ ~~ H ~~ AC9 ~~ Mercurial metadata
* ~~ body ~~ /docker-compose.yml ~~ ^(services|version|volumes|networks): ~~ H ~~ AC9 ~~ docker-compose.yml
* ~~ body ~~ /web.config ~~ <configuration ~~ H ~~ AC9 ~~ web.config
* ~~ body ~~ /phpinfo.php /info.php ~~ PHP Version|phpinfo[(][)] ~~ H ~~ CFG1 ~~ phpinfo page
* ~~ body ~~ /.gitlab-ci.yml ~~ ^(stages|image|variables|include|before_script): ~~ M ~~ AC9 ~~ CI pipeline config
* ~~ body ~~ /.idea/workspace.xml ~~ <project version ~~ M ~~ AC9 ~~ IDE workspace file
* ~~ body ~~ /adminer.php ~~ Adminer|adminer[.]org ~~ M ~~ AC9 ~~ Adminer database console
* ~~ body ~~ /phpmyadmin/ ~~ phpMyAdmin|pma_ ~~ M ~~ AC9 ~~ phpMyAdmin
* ~~ body ~~ /server-status ~~ Apache Server Status|Server uptime ~~ M ~~ CFG1 ~~ Apache server-status
* ~~ body ~~ /graphql?query=%7B__schema%7Btypes%7Bname%7D%7D%7D ~~ "__schema"[[:space:]]*:[[:space:]]*[{] ~~ M ~~ CFG7 ~~ GraphQL introspection enabled
* ~~ get ~~ /uploads/ ~~ - ~~ - ~~ - ~~ -
* ~~ body ~~ /.DS_Store ~~ Bud1 ~~ L ~~ AC9 ~~ .DS_Store (file names)
* ~~ body ~~ /openapi.json /swagger.json ~~ "(openapi|swagger)"[[:space:]]*:[[:space:]]*"[0-9] ~~ L ~~ CFG7 ~~ OpenAPI/Swagger document
* ~~ absent ~~ /.well-known/security.txt ~~ ^[Cc][Oo][Nn][Tt][Aa][Cc][Tt]: ~~ L ~~ CFG7 ~~ no security.txt with a Contact (RFC 9116)
laravel ~~ body ~~ /_ignition/health-check ~~ can_execute_commands ~~ H ~~ CFG1 ~~ Ignition endpoints enabled
laravel ~~ body ~~ /storage/logs/laravel.log ~~ ^[[][0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9] ~~ H ~~ AC9 ~~ Laravel log file
laravel ~~ body ~~ /telescope ~~ window[.]Telescope ~~ H ~~ CFG1 ~~ Telescope dashboard
laravel ~~ body ~~ /horizon ~~ window[.]Horizon ~~ H ~~ CFG1 ~~ Horizon dashboard
laravel ~~ body ~~ /_debugbar/assets/javascript ~~ PhpDebugBar ~~ H ~~ CFG1 ~~ Laravel Debugbar
laravel,symfony,node,next,nuxt,react,vue,svelte,angular ~~ env ~~ /.env.local /.env.production ~~ - ~~ C ~~ AC9 ~~ environment file
php,laravel,symfony,yii,wordpress,prestashop,joomla,drupal,magento ~~ body ~~ /composer.json ~~ "require"[[:space:]]*: ~~ L ~~ AC9 ~~ composer.json (dependency versions)
symfony ~~ body ~~ /_profiler/latest ~~ Symfony Profiler|sf-toolbar ~~ H ~~ CFG1 ~~ Symfony profiler
symfony ~~ body ~~ /app_dev.php ~~ sfwdt|sf-toolbar ~~ H ~~ CFG1 ~~ Symfony dev front controller
yii ~~ body ~~ /debug/default/index ~~ Yii Debugger|yii-debug ~~ H ~~ CFG1 ~~ Yii debug module
yii ~~ body ~~ /gii ~~ Welcome to Gii|Code Generator ~~ H ~~ CFG1 ~~ Gii code generator
wordpress ~~ body ~~ /wp-config.php.bak /wp-config.php~ ~~ DB_PASSWORD|<[?]php ~~ C ~~ AC9 ~~ wp-config backup
wordpress ~~ body ~~ /wp-content/debug.log ~~ PHP (Fatal error|Warning|Notice|Deprecated|Parse error) ~~ H ~~ AC9 ~~ WordPress debug.log
wordpress ~~ body ~~ /wp-json/wp/v2/users ~~ "slug"[[:space:]]*: ~~ L ~~ AC11 ~~ user enumeration via REST API
wordpress ~~ loc ~~ /?author=1 ~~ /author/ ~~ L ~~ AC11 ~~ user enumeration via ?author=1 redirect
wordpress ~~ body ~~ /xmlrpc.php ~~ XML-RPC server accepts POST requests only ~~ L ~~ CFG4 ~~ xmlrpc.php enabled (brute-force amplification)
wordpress ~~ get ~~ /wp-content/uploads/ ~~ - ~~ - ~~ - ~~ -
joomla ~~ body ~~ /configuration.php~ /configuration.php.bak ~~ JConfig|<[?]php ~~ C ~~ AC9 ~~ Joomla configuration backup
prestashop ~~ body ~~ /config/settings.inc.php ~~ _DB_PASSWD_|_COOKIE_KEY_|<[?]php ~~ C ~~ AC9 ~~ PrestaShop settings served as source
prestashop ~~ body ~~ /install/ ~~ Installation Assistant|PrestaShop Installation ~~ H ~~ CFG4 ~~ installer directory present
prestashop ~~ get ~~ /app/logs/ /var/logs/ ~~ - ~~ - ~~ - ~~ -
magento ~~ body ~~ /app/etc/env.php ~~ <[?]php|'crypt'|'db' ~~ C ~~ AC9 ~~ Magento env.php served as source
magento ~~ body ~~ /app/etc/local.xml ~~ <config|<connection ~~ C ~~ AC9 ~~ Magento 1 local.xml
magento ~~ body ~~ /downloader/ ~~ Magento Connect Manager|Magento Downloader ~~ M ~~ CFG4 ~~ Magento Connect downloader
drupal ~~ body ~~ /core/install.php ~~ Choose language|Set up database|Select an installation profile ~~ C ~~ CFG4 ~~ Drupal installer open
drupal ~~ body ~~ /CHANGELOG.txt /core/CHANGELOG.txt ~~ ^Drupal [0-9] ~~ L ~~ CFG4 ~~ Drupal version disclosure
node,next,nuxt,react,vue,svelte,angular ~~ body ~~ /.npmrc ~~ _auth|registry[[:space:]]*= ~~ H ~~ AC9 ~~ .npmrc (may hold registry tokens)
node,next,nuxt,react,vue,svelte,angular ~~ body ~~ /@vite/client ~~ HMRClient|import[.]meta[.]hot ~~ H ~~ CFG1 ~~ Vite dev server
node,next,nuxt,react,vue,svelte,angular ~~ body ~~ /package.json ~~ "(dependencies|devDependencies|scripts)"[[:space:]]*: ~~ L ~~ AC9 ~~ package.json (dependency versions)
python,django,flask,fastapi ~~ body ~~ /console ~~ Werkzeug|__debugger__|Interactive Console ~~ H ~~ CFG1 ~~ Werkzeug debugger console
django ~~ body ~~ /__debug__/ ~~ djdt|djDebug ~~ H ~~ CFG1 ~~ Django debug toolbar
django ~~ loc ~~ /admin/ ~~ /admin/login/ ~~ I ~~ CFG7 ~~ Django admin reachable from the internet (restrict by network if feasible)
python,flask,fastapi ~~ body ~~ /docs ~~ SwaggerUIBundle|swagger-ui ~~ L ~~ CFG7 ~~ interactive API docs
ruby,rails ~~ body ~~ /rails/info/properties ~~ Rails version|Ruby version ~~ H ~~ CFG1 ~~ Rails info page (development mode)
go ~~ body ~~ /debug/pprof/ ~~ Types of profiles available ~~ M ~~ CFG1 ~~ Go pprof
go ~~ body ~~ /debug/vars ~~ "(memstats|cmdline)"[[:space:]]*: ~~ M ~~ CFG1 ~~ Go expvar
java,spring ~~ file ~~ /actuator/heapdump ~~ - ~~ C ~~ CFG1 ~~ Actuator heap dump
java,spring ~~ body ~~ /actuator/env ~~ propertySources|activeProfiles ~~ H ~~ CFG1 ~~ Actuator /env
java,spring ~~ body ~~ /actuator ~~ "_links"[[:space:]]*: ~~ M ~~ CFG1 ~~ Actuator index
java,spring ~~ body ~~ /h2-console/ ~~ H2 Console|org[.]h2 ~~ H ~~ CFG1 ~~ H2 database console
java,spring,api,dotnet ~~ body ~~ /v3/api-docs /swagger/v1/swagger.json ~~ "(openapi|swagger)"[[:space:]]*: ~~ L ~~ CFG7 ~~ OpenAPI/Swagger document
dotnet ~~ body ~~ /elmah.axd ~~ Error [Ll]og for|ELMAH ~~ H ~~ AC9 ~~ ELMAH error log
dotnet ~~ body ~~ /trace.axd ~~ Application Trace|Requests to this Application ~~ H ~~ CFG1 ~~ ASP.NET trace.axd
EOF
}

probe() {
  local t=$1 u=$2 p=$3 re=$4 sev=$5 id=$6 label=$7 n i
  case $t in
    file)
      req HEAD "$u" || return 0
      case $ST:$CT:$CL in 2??:*html*:*|2??:*:0) return 0 ;; 2??:*) ;; *) return 0 ;; esac
      for i in 1 2; do [ "$ST" = "${BST[$i]}" ] && [ "$CT" = "${BCT[$i]}" ] && return 0; done
      add "$sev" "$id" "$u" "$label downloadable (HEAD $ST, ${CT:-no content-type}, ${CL:-?} bytes; not downloaded)" ;;
    loc)
      req GET "$u" && case $ST in 3??) ;; *) false ;; esac || return 0
      printf '%s\n' "$LOC" > "$tmp/l"; [ "$(hits "$re" "$tmp/l")" -gt 0 ] || return 0
      for i in 1 2; do printf '%s\n' "${BLC[$i]}" > "$tmp/l"; [ "$(hits "$re" "$tmp/l")" -gt 0 ] && return 0; done
      add "$sev" "$id" "$u" "$label (HTTP $ST)" ;;
    env)
      req GET "$u" || return 0; passive "$u"
      case $ST in 2??) ;; *) return 0 ;; esac
      set -- $("$AWK" '{ sub(/\r$/, "") } /^[A-Z][A-Z0-9_]*=/ { n++; k = substr($0, 1, index($0, "=") - 1); if (k ~ /KEY|SECRET|PASS|TOKEN|PWD|CREDENTIAL|PRIVATE|DSN|DATABASE_URL/) s++ }
        END { print n + 0, s + 0 }' "$tmp/b")
      [ "$1" -ge 2 ] || return 0
      soft404 '^[A-Z][A-Z0-9_]*=' "$p" && return 0
      add "$sev" "$id" "$u" "$label exposed: $1 KEY=value lines, $2 secret-like names (values not shown)" ;;
    get) req GET "$u" && passive "$u" ;;
    body|absent)
      req GET "$u" || return 0; passive "$u"
      n=0; case $ST in 2??) n=$(hits "$re" "$tmp/b") ;; esac
      [ "$n" -gt 0 ] && soft404 "$re" "$p" && n=0
      if [ "$t" = absent ]; then [ "$n" -eq 0 ] && add "$sev" "$id" "$u" "$label"
      elif [ "$n" -gt 0 ]; then add "$sev" "$id" "$u" "$label reachable (HTTP $ST, $LEN bytes; contents not shown)"; fi ;;
  esac
  return 0
}

cors() {
  local o c; o=$(hv access-control-allow-origin); c=$(hv access-control-allow-credentials | tr 'A-Z' 'a-z')
  case $o in
    "https://$EVIL") if [ "$c" = true ]; then add H CFG3 "$base/" "$1 reflects arbitrary Origin with Access-Control-Allow-Credentials: true"
                     else add L CFG3 "$base/" "$1 reflects arbitrary Origin (without credentials)"; fi ;;
    null) [ "$c" = true ] && add H CFG3 "$base/" "$1 allows Origin null with credentials" ;;
    "*") add I CFG3 "$base/" "$1 Access-Control-Allow-Origin: * (fine for public data only)" ;;
  esac
}

tmo_run() {
  local s=$1 p w rc; shift
  "$@" & p=$!
  ( sleep "$s"; kill "$p" ) >/dev/null 2>&1 & w=$!
  wait "$p"; rc=$?; kill "$w" 2>/dev/null; wait "$w" 2>/dev/null; return $rc
}
tls_checks() {
  command -v openssl >/dev/null 2>&1 || { add I CRY2 "$origin" "TLS versions and certificate not checked (openssl not installed)"; return; }
  local hp=$hostport sni=${host#[} out end days v secl="" untested=""
  sni=${sni%]}; [ -n "$port" ] || hp="$hostport:443"
  case $(openssl version 2>/dev/null) in OpenSSL\ 1.0*|LibreSSL*) ;; OpenSSL*) secl="-cipher DEFAULT:@SECLEVEL=0" ;; esac
  [ $((nreq + 3)) -le $MAXREQ ] || return; pace
  out=$(tmo_run "$tmo" openssl s_client -connect "$hp" -servername "$sni" </dev/null 2>/dev/null)
  end=$(printf '%s\n' "$out" | openssl x509 -noout -enddate 2>/dev/null | sed 's/^notAfter=//')
  if [ -n "$end" ]; then
    days=$("$AWK" -v d="$end" -v now="$(date -u +%Y-%m-%d)" '
      function dc(y, m, d,   e, yoe, doy) { y -= (m <= 2); e = int((y >= 0 ? y : y - 399) / 400); yoe = y - e * 400
        doy = int((153 * (m + (m > 2 ? -3 : 9)) + 2) / 5) + d - 1; return e * 146097 + yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy - 719468 }
      BEGIN { split("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", M, " "); for (i = 1; i <= 12; i++) mi[M[i]] = i
        split(d, a, /[ ]+/); split(now, b, "-"); if (!(a[1] in mi)) exit; print dc(a[4], mi[a[1]], a[2]) - dc(b[1], b[2] + 0, b[3] + 0) }')
    case $days in
      -*) add H CRY2 "$origin" "TLS certificate expired ($end)" ;;
      [0-9]*) v=I; [ "$days" -lt 30 ] && v=L; [ "$days" -lt 14 ] && v=M; add $v CRY2 "$origin" "TLS certificate expires in $days days ($end)" ;;
    esac
  fi
  for v in tls1 tls1_1; do
    pace
    out=$(tmo_run "$tmo" openssl s_client -connect "$hp" -servername "$sni" -$v $secl </dev/null 2>&1)
    if printf '%s\n' "$out" | grep -q 'Cipher is [A-Za-z0-9]'; then add M CRY2 "$origin" "legacy protocol accepted: $v handshake succeeded (allow TLS 1.2+ only)"
    elif printf '%s\n' "$out" | grep -qi 'no protocols available\|unknown option\|no ciphers available'; then untested="$untested $v"; fi
  done
  [ -n "$untested" ] && add I CRY2 "$origin" "not tested:$untested (local openssl cannot offer it)"
}

req GET "$base/"
if [ "$ST" = 000 ] && [ "$scheme" = https ]; then
  case $RC in 35|51|58|59|60|77|80|83|90|91)
    add H CRY2 "$base/" "TLS certificate not trusted by curl (exit $RC: self-signed, expired, incomplete chain or name mismatch)"
    kopt=-k; fails=0; req GET "$base/" ;; esac
fi
if [ "$ST" = 000 ]; then
  [ "$fmt" = text ] && echo "security-posture target=$base requests=$nreq findings=0 stacks=-"
  echo "security-posture: $base unreachable (curl exit $RC)"; exit 0
fi
page="$base/"
case $ST in 30[1278])
  case $LOC in
    /*) case $LOC in //*) ;; *) page="$origin$LOC" ;; esac ;;
    "$origin"/*) page=$LOC ;;
    *) add I CFG7 "$base/" "base redirects off-origin to $(printf '%s' "$LOC" | sed 's|^[A-Za-z]*://||; s|/.*||' | tr -cd 'A-Za-z0-9.:[]-'); not followed, probe that origin separately if it is yours" ;;
  esac
  [ "$page" != "$base/" ] && req GET "$page" ;;
esac
cp "$tmp/h" "$tmp/h0"; cp "$tmp/b" "$tmp/b0"
passive "$page"; headers "$page"
stacks=" $(printf '%s' "$stacks_arg" | tr ',' ' ') $(fingerprint | tr '\n' ' ') "
slist=$(printf '%s\n' $stacks | sort -u | tr '\n' ',' | sed 's/,$//')

ext=.php; case $stacks in *" dotnet "*) ext=.aspx ;; *" java "*|*" spring "*) ext=.jsp ;; esac
r="$RANDOM$RANDOM"
for i in 1 2; do
  p="/appsec-review-404-$r"; [ $i = 2 ] && p="$p$ext"
  req GET "$base$p" || continue
  BST[$i]=$ST; BLN[$i]=$LEN; BHS[$i]=$HSH; BCT[$i]=$CT; BLC[$i]=$LOC; cp "$tmp/b" "$tmp/b$i"
  passive "$base$p"
done

if [ "$scheme" = https ]; then
  if [ -z "$port" ] || [ "$port" = 443 ]; then
    req GET "http://$host/" && case $ST:$LOC in
      30[1278]:https://*) ;;
      30[1278]:*) add M CRY2 "http://$host/" "plain HTTP redirects, but not to https (HTTP $ST)" ;;
      2??:*) add M CRY2 "http://$host/" "plain HTTP serves content (HTTP $ST) instead of redirecting to HTTPS" ;;
    esac
    fails=0
  fi
  tls_checks
else
  case $host in localhost|*.localhost|127.*|\[::1\]|*.test) ;; *) add M CRY2 "$base/" "target is served over plain HTTP" ;; esac
fi
req GET "$base/" -H "Origin: https://$EVIL" && cors "GET /"
if req OPTIONS "$base/" -H "Origin: https://$EVIL" -H "Access-Control-Request-Method: GET" -H "Access-Control-Request-Headers: authorization"; then
  cors "preflight /"; case $(hv allow | tr 'a-z' 'A-Z') in *TRACE*) add L CFG4 "$base/" "OPTIONS advertises TRACE" ;; esac
fi
if req GET "$base/" -H "X-Forwarded-Host: $EVIL"; then
  case $LOC in *"$EVIL"*) add M INJ6 "$base/" "X-Forwarded-Host reflected in Location (redirect / reset-link poisoning lead)" ;; esac
  [ "$(hits 'appsec-review[.]invalid' "$tmp/b")" -gt 0 ] && add M INT9 "$base/" "X-Forwarded-Host reflected in the body (cache poisoning lead if responses are cached)"
fi
logins="/login"
case $stacks in *" wordpress "*) logins="/wp-login.php $logins" ;; esac
case $stacks in *" rails "*) logins="/users/sign_in $logins" ;; *" drupal "*) logins="/user/login $logins" ;; *" django "*) logins="/admin/login/ $logins" ;; esac
for lp in $logins; do
  req GET "$base$lp" || continue
  case $ST in 2??) ;; *) continue ;; esac
  soft404 '.' "$lp" && continue
  passive "$base$lp"; headers "$base$lp"; break
done

"$AWK" -v q="'" '{ s = $0; re = "<script[^>]*src=[\"" q "][^\"" q "]+[.]js([?][^\"" q "]*)?[\"" q "]"
  while (match(s, re)) { m = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH); sub(/.*src=./, "", m); sub(/.$/, "", m); sub(/[?].*/, "", m); print m } }' "$tmp/b0" \
  | "$AWK" '!seen[$0]++' | head -20 > "$tmp/js"
nmap=0
while IFS= read -r s && [ $nmap -lt 2 ]; do
  case $s in *[!A-Za-z0-9._~/:@%+=,-]*) continue ;; esac
  case $s in //*) continue ;; "$origin"/*) u="$s.map" ;; http:*|https:*) continue ;; /*) u="$origin$s.map" ;; *) u="$base/$s.map" ;; esac
  nmap=$((nmap + 1)); probe body "$u" "${u#$origin}" '"mappings"[[:space:]]*:' L AC9 "public source map"
done < "$tmp/js"

probes | "$AWK" -F' ~~ ' -v st="$stacks" 'NF < 7 { next }
  { n = split($1, s, ","); ok = ($1 == "*"); for (i = 1; i <= n && !ok; i++) if (index(st, " " s[i] " ")) ok = 1 }
  ok { n = split($3, p, " "); for (i = 1; i <= n; i++) if (!seen[p[i]]++) print $2 "\t" p[i] "\t" $4 "\t" $5 "\t" $6 "\t" $7 }' > "$tmp/plist"
while IFS="$TAB" read -r t p re sev id label <&3; do
  [ -n "$stop" ] && break
  probe "$t" "$base$p" "$p" "$re" "$sev" "$id" "$label"
done 3< "$tmp/plist"

"$AWK" -F'\t' '!seen[$0]++ { r = index("CHMLI", $1); l[r] = l[r] $0 "\n" } END { for (r = 0; r <= 5; r++) printf "%s", l[r] }' "$tmp/f" > "$tmp/out"
n=$(wc -l < "$tmp/out" | tr -d ' ')
if [ "$fmt" = tsv ]; then
  cat "$tmp/out"; [ -n "$stop" ] && echo "security-posture: stopped early: $stop" >&2
else
  echo "security-posture target=$base requests=$nreq findings=$n stacks=${slist:--}"
  "$AWK" -F'\t' '{ printf "[%s] %s %s - %s\n", $1, $2, $3, $4 }' "$tmp/out"
  [ -n "$stop" ] && echo "security-posture: stopped early: $stop; remaining probes skipped"
fi
exit 0
