#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
AWK=$(security_awk)
VERSION=1.0.0
root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "security-scan: not inside a git repository"; exit 0; }
tmp=$(mktemp -d "${TMPDIR:-/tmp}/security-scan.XXXXXX") || exit 0
tab=$(printf '\t')
trap 'rm -rf "$tmp"' EXIT

mode=${1:-diff}; [ $# -gt 0 ] && shift
base=""; cap=""; fmt=text; strict=0; paths=(); baseline=unset; writebase=""; usecache=""; eng=0
while [ $# -gt 0 ]; do
  case $1 in
    --cap) cap=$2; shift 2 ;;
    --format) fmt=$2; shift 2 ;;
    --strict) strict=1; shift ;;
    --baseline) baseline=$2; shift 2 ;;
    --write-baseline) writebase=$2; shift 2 ;;
    --no-cache) usecache=off; shift ;;
    *) if [ "$mode" = diff ]; then base=$1; else paths+=("$1"); fi; shift ;;
  esac
done
case $fmt in text|tsv|sarif|codequality|markdown|triage) ;; *) echo "security-scan: unknown format '$fmt'"; exit 0 ;; esac
case $mode in
  diff) cap=${cap:-25}; cd "$root" || exit 0 ;;
  all) cap=${cap:-12}; cd "$root" || exit 0 ;;
  path) cap=${cap:-12}; [ ${#paths[@]} -gt 0 ] || { echo "usage: scan.sh path PATH..."; exit 0; } ;;
  *) echo "usage: scan.sh [diff [BASE] | all | path PATH...] [--format F] [--cap N] [--strict] [--baseline F] [--write-baseline F] [--no-cache]"; exit 0 ;;
esac
[ "$fmt" = markdown ] && [ -z "$cap" ] && cap=50
[ "$mode" = diff ] && [ -z "$base" ] && base=$(security_default_base)

cfg() {
  local out="$tmp/cfg.$(printf '%s' "$1" | tr -c 'A-Za-z0-9' '_')"
  if [ "$mode" = diff ]; then security_blob_at "$base" "$1" "$out" && printf '%s' "$out"
  else [ -f "$root/$1" ] && [ ! -L "$root/$1" ] && printf '%s' "$root/$1"; fi
}
conff=$(cfg .appsec-review/config) || conff=""
[ "$usecache" = off ] || usecache=$(security_conf_file "$conff" cache on)
if [ "$baseline" = unset ]; then
  rel=$(security_conf_file "$conff" baseline .appsec-review/baseline.tsv)
  case /$rel/ in //*|*/../*) rel=.appsec-review/baseline.tsv ;; esac
  baseline=$(cfg "$rel") || baseline=""
fi
acc=$(cfg .appsec-review/accepted.txt) || acc=""
quickmax=$(security_conf_file "$conff" quick_max_lines 120); case $quickmax in ''|*[!0-9]*) quickmax=120 ;; esac
[ "$quickmax" -gt 400 ] && quickmax=400
gex=$SECURITY_GEX; uex=$(security_conf_file "$conff" exclude "")
if [ -n "$uex" ]; then
  if "$AWK" -v r="$uex" 'BEGIN { if ("x" ~ r) n = 1 }' >/dev/null 2>&1; then gex="$gex|($uex)"
  else echo "security-scan: ignoring invalid exclude= regex in .appsec-review/config" >&2; fi
fi
own=$(cd "$here/.." && pwd -P); copies=""
for d in .agents .claude .codex .cursor .github .gemini .windsurf .devin; do
  [ -d "$root/$d/skills/security-check" ] && [ ! -L "$root/$d" ] && [ ! -L "$root/$d/skills" ] && [ ! -L "$root/$d/skills/security-check" ] && copies="$copies $d/skills/security-check"
done
if [ -n "$copies" ]; then
  ownfiles=$(cd "$own" && find . -type f | sed 's|^[.]/||' | grep -E '^[A-Za-z0-9._/-]+$' | sed 's/[.]/[.]/g' | paste -sd '|' -)
  [ -n "$ownfiles" ] && gex="$gex|^([.](agents|claude|codex|cursor|github|gemini|windsurf|devin))/skills/security-check/($ownfiles)\$"
fi

stacks=${SECURITY_SCAN_STACKS:-$(cd "$root" && bash "$here/detect.sh")}
: > "$tmp/pat"
for f in "$here"/patterns/*.txt; do
  [ -f "$f" ] || continue
  want=$(sed -n '1s/^# stack:[[:space:]]*//p' "$f" | tr ',' ' ')
  if [ -n "$want" ] && [ "$stacks" != all ]; then
    ok=0; for s in $want; do case " $stacks " in *" $s "*) ok=1 ;; esac; done
    [ $ok = 1 ] || continue
  fi
  { cat "$f"; echo; } >> "$tmp/pat"
done
pp=$(cfg .appsec-review/patterns.txt) && cat "$pp" >> "$tmp/pat"

engine() { local m=$1 d=$2; shift 2; "$AWK" -v pf="$tmp/pat" -v gex="$gex" -v list="$tmp/eligible" -v mode="$m" -v dmode="$d" -f "$here/scan.awk" "$@"; }

cache_dir() {
  [ "$usecache" = on ] || return 1
  local d key old
  d="$(git rev-parse --absolute-git-dir 2>/dev/null)/appsec-review/cache" || return 1
  case $d in /*/appsec-review/cache) ;; *) return 1 ;; esac
  key=$({ cat "$tmp/pat" "$here/scan.awk"; printf '%s|%s|%s\n' "$gex" "$1" "$VERSION"; } | git hash-object --stdin) || return 1
  mkdir -p "$d/$key" 2>/dev/null || return 1
  for old in "$d"/*; do [ "$old" = "$d/$key" ] || rm -rf -- "$old"; done
  printf '%s' "$d/$key"
}

scan_list() {
  local cdir
  while IFS= read -r -d '' f; do
    case $f in *"$tab"*|*"
"*) printf 'DES12\t%s\t0\tfile name with a tab/newline is not scanned: rename it (DES12)\t\t\n' "$(printf '%s' "$f" | tr '\t\n' '??')" >> "$tmp/raw"; continue ;; esac
    [ -f "$f" ] && [ ! -L "$f" ] && printf '%s\n' "$f"
  done < "$1" > "$tmp/existing"
  : > "$tmp/eligible"; : > "$tmp/eligible.map"
  engine paths "$2" "$tmp/existing" >> "$tmp/raw" || eng=1
  [ -s "$tmp/eligible" ] || return 0
  cp "$tmp/eligible" "$tmp/todo"
  if cdir=$(cache_dir "$2"); then
    git hash-object --no-filters --stdin-paths < "$tmp/eligible" | paste - "$tmp/eligible" \
      | "$AWK" -F'\t' -v cdir="$cdir" -v hits="$tmp/hits" -v miss="$tmp/todo" -v keys="$tmp/keys" '
        function h(s, m,   i, x) { x = 5381; for (i = 1; i <= length(s); i++) x = (x * m + ord[substr(s, i, 1)]) % 2147483647; return x }
        function out(l) { print l > hits }
        BEGIN { for (i = 1; i < 256; i++) ord[sprintf("%c", i)] = i; printf "" > miss; printf "" > hits }
        { k = $1 "-" h($2, 33) "-" h($2, 131); f = cdir "/" k; r = (getline l < f)
          if (r <= 0 || l != "#path\t" $2) { close(f); print $2 > miss; print $2 "\t" f > keys; next }
          while ((getline l < f) > 0) out(l); close(f) }'
    cat "$tmp/hits" >> "$tmp/raw"
  fi
  [ -s "$tmp/todo" ] || return 0
  while IFS= read -r f; do case $f in /*) printf '%s\0' "$f" ;; *) printf './%s\0' "$f" ;; esac; done < "$tmp/todo" \
    | xargs -0 "$AWK" -v pf="$tmp/pat" -v gex="$gex" -v mode=files -v dmode="$2" -v map="$tmp/eligible.map" -f "$here/scan.awk" > "$tmp/new" || eng=1
  cat "$tmp/new" >> "$tmp/raw"
  if [ -n "$cdir" ] && [ -s "$tmp/keys" ]; then
    "$AWK" -F'\t' -v keys="$tmp/keys" 'BEGIN { while ((getline l < keys) > 0) { k = index(l, "\t"); p = substr(l, 1, k - 1); f[p] = substr(l, k + 1); print "#path\t" p > f[p] } }
      ($2 in f) { print > f[$2] }' "$tmp/new"
  fi
}

: > "$tmp/raw"
info=""; areas=""; changed=""; changedn=0
if [ "$mode" = diff ]; then
  [ -n "$base" ] || base=$(security_default_base)
  if ! git -c core.quotepath=false diff -U0 --text --no-color --no-ext-diff --src-prefix=a/ --dst-prefix=b/ --diff-filter=ACMRD "$base" -- > "$tmp/diff" 2>"$tmp/err"; then
    echo "security-scan: git diff against '$base' failed: $(head -1 "$tmp/err")"; exit 0
  fi
  engine diff 1 "$tmp/diff" >> "$tmp/raw" || eng=1
  for c in $copies; do
    ns=$({ git -c core.quotepath=false diff --name-only "$base" -- "$c" 2>/dev/null; git -c core.quotepath=false ls-files --others --exclude-standard -- "$c"; } | grep -c .)
    [ "$ns" -gt 0 ] && printf 'DES12\t%s\t0\tthe installed security-check skill changed (%s files): update it only by reinstalling a release, never by hand (DES12)\t\t\n' "$c/SKILL.md" "$ns" >> "$tmp/raw"
  done
  git -c core.quotepath=false ls-files -z --others --exclude-standard > "$tmp/ls"
  scan_list "$tmp/ls" 1
  nfiles=$(( $(grep -c '^diff --git ' "$tmp/diff") + $(wc -l < "$tmp/existing") ))
  info="base=$(git rev-parse --short "$base" 2>/dev/null || echo "$base")"
  set -- $(git diff --numstat --text --no-renames "$base" -- 2>/dev/null | "$AWK" '$1 ~ /^[0-9]+$/ { a += $1; d += $2 } END { print a + 0, d + 0 }')
  ua=0; [ -s "$tmp/existing" ] && ua=$(while IFS= read -r f; do printf './%s\0' "$f"; done < "$tmp/existing" | xargs -0 cat 2>/dev/null | wc -l | tr -d ' ')
  changed="+$(( $1 + ua ))/-$2"; changedn=$(( $1 + ua + $2 ))
  areas=$({ git -c core.quotepath=false diff --name-only -z --diff-filter=ACMRD "$base" -- 2>/dev/null | tr '\0\n' '\n?'; cat "$tmp/existing"; } | "$AWK" -v gex="$gex" '
    function add(a) { if (!(a in s)) { s[a] = 1; o = o (o == "" ? "" : ",") a } }
    { p = tolower($0) }
    p ~ /(^|\/)([.](appsec-review|claude|codex|agents|cursor|gemini|windsurf|devin)\/|[.]mcp[.]json$|[.]vscode\/mcp[.]json$|[.](cursorrules|windsurfrules|clinerules)$|claude[.]md$|agents[.]md$|gemini[.]md$|[.]github\/(copilot-instructions|copilot\/|hooks\/|agents\/|skills\/|prompts\/|instructions\/)|[.]gitattributes$|[.]gitleaks|[.]semgrepignore$|[.]trivyignore$)/ { add("agent-config"); next }
    p ~ gex || p ~ /(^|\/)(tests?|spec|specs|__tests__|e2e|cypress|fixtures|docs?)\// || p ~ /[.](md|mdx|rst|txt|png|jpe?g|gif|svg|webp|ico|css|scss|sass|less|po|pot|mo|snap)$/ { next }
    p ~ /(^|\/)(package[.]json|composer[.]json|requirements[^\/]*[.]txt|pyproject[.]toml|pipfile|gemfile|go[.]mod|cargo[.]toml|pom[.]xml|build[.]gradle[^\/]*|[^\/]*[.]csproj|pubspec[.]yaml)$|[.]lock$|lock[.](json|yaml)$|(^|\/)([.]github\/workflows|[.]gitlab-ci|jenkinsfile|[.]circleci)/ { add("supply-chain") }
    p ~ /(^|\/)(dockerfile[^\/]*|(docker-)?compose[^\/]*[.]ya?ml|nginx[^\/]*|[.]htaccess|[.]env[^\/]*|settings[.]py|application[.](ya?ml|properties)|appsettings[^\/]*[.]json|web[.]config|[^\/]*[.]tf|traefik[^\/]*)$|(^|\/)(config|k8s|helm|deploy|infra|terraform)\// { add("config") }
    p ~ /(^|\/)(routes?|controllers?|middlewares?|policies|policy|guards?|permissions?|handlers?|endpoints?|resolvers?|api|views|viewsets)(\/|[.])|controller[.]|_controller[.]|(^|\/)(urls|views|viewsets|serializers|permissions)[.]py$|(^|\/)(route|actions?|middleware)[.](ts|js|mjs)$|[+](page|layout)[.]server[.]|[+]server[.]|(^|\/)(server\/api|pages\/api|app\/api)\// { add("access-control") }
    p ~ /(^|[\/._-])(auth|login|logout|regist|signup|sign-up|passw|oauth|oidc|saml|sso|jwt|mfa|2fa|totp|otp|imperson|invit|roles?[\/._-]|permission|acl|tenant|session)/ { add("auth-session") }
    p ~ /payment|billing|checkout|invoice|subscri|coupon|voucher|wallet|refund|pricing|stripe|paypal|payout|(^|[\/._-])(orders?|plans?|carts?|prices?|quotas?|credits?)([\/._-]|controller|service|model|$)/ { add("abuse-cases") }
    p ~ /(^|\/)(migrations?|models?|entities|entity|repositor(y|ies)|schema|prisma|dao|queries)\/|[.]sql$|schema[.]prisma$/ { add("injection") }
    p ~ /(^|[\/._-])(uploads?|downloads?|storage|attachments?|media|exports?|imports?)([\/._-]|controller|service|$)/ { add("files") }
    p ~ /webhook|callback|crawler|scraper|(^|[\/._-])(ipn|proxy|redirects?|http-?client|link-?preview|oembed)([\/._-]|$)/ { add("request-forgery") }
    p ~ /openai|anthropic|(^|[\/._-])(prompts?|llm|gemini|mcp|embeddings?|rag|agents?|ai)([\/._-]|$)/ { add("llm-agents") }
    END { print o }')
fi
if [ "$mode" != diff ]; then
  if [ "$mode" = all ]; then
    git -c core.quotepath=false ls-files -z --cached --others --exclude-standard > "$tmp/ls"
  else
    git -c core.quotepath=false ls-files -z --cached --others --exclude-standard -- "${paths[@]}" > "$tmp/ls"
  fi
  scan_list "$tmp/ls" 0
  nfiles=$(wc -l < "$tmp/existing")
  if [ "$mode" = all ]; then
    for c in $copies; do
      nd=$(cd "$root/$c" && find . -type f | while IFS= read -r f; do cmp -s "$f" "$own/$f" || echo x; done | grep -c .)
      [ "$nd" -gt 0 ] && printf 'DES12\t%s\t0\t%s files of the installed security-check skill differ from the running version %s: expected right after an update, otherwise review them by hand (DES12)\t\t\n' "$c/SKILL.md" "$nd" "$VERSION" >> "$tmp/raw"
    done
  fi
fi

"$AWK" -F'\t' '!seen[$1 FS $2 FS $3]++' "$tmp/raw" | sort -t "$(printf '\t')" -s -k2,2 -k3,3n > "$tmp/uniq"
wb=""
if [ -n "$writebase" ]; then
  wdir=$(cd "$(dirname "$writebase")" 2>/dev/null && pwd -P) || { echo "security-scan: --write-baseline: directory does not exist"; exit 1; }
  rroot=$(cd "$root" && pwd -P)
  case "$wdir/" in "$rroot"/*) ;; *) echo "security-scan: --write-baseline: target must be inside the repository"; exit 1 ;; esac
  { [ -L "$writebase" ] || { [ -e "$writebase" ] && [ ! -f "$writebase" ]; }; } && { echo "security-scan: --write-baseline: refusing to write through a symlink or non-regular file"; exit 1; }
  wb=$(mktemp "$wdir/.baseline.XXXXXX") || exit 1
fi
"$AWK" -v fmt="$fmt" -v cap="$cap" -v accepted="$acc" -v today="$(date +%Y-%m-%d)" -v strict="$strict" \
  -v mode="$mode" -v info="$info" -v nfiles="$((nfiles + 0))" -v stacks="$stacks" -v version="$VERSION" \
  -v baseline="$baseline" -v writebase="$wb" -v areas="$areas" -v changed="$changed" -v changedn="$changedn" -v quickmax="$quickmax" \
  -v enginerr="$eng" -f "$here/format.awk" "$tmp/uniq"
rc=$?
[ -n "$wb" ] && { mv -f "$wb" "$writebase" || { rm -f "$wb"; exit 1; }; }
[ "$strict" = 1 ] && exit $rc
exit 0
