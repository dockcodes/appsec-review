export LC_ALL=C
security_awk() {
  if [ -n "${SECURITY_SCAN_AWK:-}" ]; then echo "$SECURITY_SCAN_AWK"; return; fi
  command -v mawk 2>/dev/null || command -v gawk 2>/dev/null || echo awk
}

security_conf_file() {
  local v=""
  [ -n "$1" ] && [ -f "$1" ] && [ ! -L "$1" ] && v=$(sed -n "s/^[[:space:]]*$2[[:space:]]*=[[:space:]]*//p" "$1" | sed 's/[[:space:]]#.*$//; s/[[:space:]]*$//' | tail -1)
  echo "${v:-$3}"
}
security_conf() {
  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "$2"; return; }
  security_conf_file "$root/.appsec-review/config" "$1" "$2"
}
security_blob_at() {
  local m
  m=$(git ls-tree "$1" -- "$2" 2>/dev/null | awk '{ print $1; exit }')
  [ "$m" = 100644 ] || [ "$m" = 100755 ] || return 1
  git cat-file blob "$1:$2" > "$3" 2>/dev/null
}

SECURITY_GEX='(^|/)(vendor|node_modules|bower_components|public/build|public/vendor|public/hot|dist|build|out|target|bin/Debug|bin/Release|obj|Pods|DerivedData|[.]gradle|[.]dart_tool|__pycache__|[.]venv|venv|site-packages|[.]tox|[.]next|[.]nuxt|[.]output|[.]svelte-kit|[.]angular|coverage|storage/framework|storage/logs|var/cache|var/log|runtime|[.]git)/|(^|/)(__generated__|generated)/|[.](generated|gen)[.][a-z]+$|(^|/)gql/(graphql|gql|fragment-masking)[.]ts$|[.]min[.](js|css)$|[.]map$|[.]pb[.]go$|_pb2[.]py$|[.]g[.]dart$|(^|/)(composer[.]lock|package-lock[.]json|yarn[.]lock|pnpm-lock[.]yaml|bun[.]lockb|Cargo[.]lock|poetry[.]lock|Pipfile[.]lock|uv[.]lock|Gemfile[.]lock|go[.]sum|packages[.]lock[.]json|gradle[.]lockfile|pubspec[.]lock|Podfile[.]lock)$'

security_default_base() {
  local r mb
  for r in origin/HEAD origin/main origin/master main master; do
    git rev-parse -q --verify "$r^{commit}" >/dev/null 2>&1 || continue
    mb=$(git merge-base HEAD "$r" 2>/dev/null) && [ -n "$mb" ] && { echo "$mb"; return; }
  done
  git rev-parse -q --verify HEAD >/dev/null 2>&1 && echo HEAD || echo 4b825dc642cb6eb9a060e54bf8d69288fbee4904
}

security_changed_z() {
  local base=$1
  { git -c core.quotepath=false diff --name-only --no-renames -z "$base" -- 2>/dev/null
    git -c core.quotepath=false ls-files --others --exclude-standard -z 2>/dev/null; } | sort -zu
}

security_fingerprint() {
  local base=${1:-$(security_default_base)} f h tmpd
  tmpd=$(mktemp -d "${TMPDIR:-/tmp}/security-fp.XXXXXX") || return 1
  security_changed_z "$base" > "$tmpd/all"
  : > "$tmpd/batch"; : > "$tmpd/single"
  while IFS= read -r -d '' f; do
    [ -n "$f" ] || continue
    case $f in *"
"*) printf '%s\0' "$f" >> "$tmpd/single"; continue ;; esac
    if [ -f "$f" ] && [ ! -L "$f" ]; then printf '%s\n' "$f" >> "$tmpd/batch"; else printf '%s\0' "$f" >> "$tmpd/single"; fi
  done < "$tmpd/all"
  {
    echo "$base"
    [ -s "$tmpd/batch" ] && git hash-object --stdin-paths < "$tmpd/batch" | paste -d ' ' - "$tmpd/batch"
    while IFS= read -r -d '' f; do
      if [ -L "$f" ]; then h="link:$(readlink "$f")"
      elif [ -f "$f" ]; then h=$(git hash-object -- "$f")
      else h=deleted; fi
      printf '%s %s\0' "$h" "$f"
    done < "$tmpd/single"
  } | git hash-object --stdin
  rm -rf "$tmpd"
}

security_changed_files() {
  local base=${1:-$(security_default_base)} f
  security_changed_z "$base" | while IFS= read -r -d '' f; do [ -e "$f" ] || [ -L "$f" ] && printf '%s\n' "$f"; done
}
