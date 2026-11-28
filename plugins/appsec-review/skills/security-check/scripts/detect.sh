#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
. "$here/lib.sh"
AWK=$(security_awk)
verbose=0; [ "${1:-}" = -v ] && verbose=1

if root=$(git rev-parse --show-toplevel 2>/dev/null); then
  cd "$root" || exit 0
  list() { git -c core.quotepath=false ls-files --cached --others --exclude-standard; }
else
  list() { find . -type f -not -path '*/.git/*' | sed 's|^\./||'; }
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/security-detect.XXXXXX") || exit 0
trap 'rm -rf "$tmp"' EXIT
list | "$AWK" -v gex="$SECURITY_GEX" '$0 !~ gex' > "$tmp/files"

"$AWK" -v man="$tmp/manifests" '
  function hit(id, why) { if (!(id in seen)) { seen[id] = why; order[++n] = id } }
  { p = $0; depth = gsub(/\//, "/", p) }
  /[.]php$/ { hit("php", $0) }
  /(^|\/)artisan$/ { hit("laravel", $0) }
  /(^|\/)(bin\/console|config\/bundles[.]php|symfony[.]lock)$/ { hit("symfony", $0) }
  /(^|\/)(yii|protected\/yiic[.]php)$/ { hit("yii", $0) }
  /(^|\/)(wp-config(-sample)?[.]php|wp-content\/|wp-includes\/)/ { hit("wordpress", $0) }
  /(^|\/)(config\/settings[.]inc[.]php|classes\/PrestaShopAutoload[.]php|config\/defines[.]inc[.]php)$/ { hit("prestashop", $0) }
  /(^|\/)(administrator\/|libraries\/joomla\/|configuration[.]php-dist$)/ { hit("joomla", $0) }
  /[.]info[.]yml$|(^|\/)core\/lib\/Drupal[.]php$/ { hit("drupal", $0) }
  /(^|\/)app\/etc\/env[.]php$|(^|\/)etc\/module[.]xml$/ { hit("magento", $0) }
  /(^|\/)package[.]json$/ { hit("node", $0) }
  /(^|\/)next[.]config[.](js|mjs|cjs|ts)$/ { hit("next", $0) }
  /(^|\/)nuxt[.]config[.](js|mjs|ts)$/ { hit("nuxt", $0) }
  /(^|\/)svelte[.]config[.](js|mjs|ts)$/ { hit("svelte", $0) }
  /(^|\/)angular[.]json$/ { hit("angular", $0) }
  /[.]vue$/ { hit("vue", $0) }
  /[.]svelte$/ { hit("svelte", $0) }
  /[.](jsx|tsx)$/ { hit("react", $0) }
  /[.]py$/ { hit("python", $0) }
  /(^|\/)manage[.]py$/ { hit("django", $0) }
  /[.]rb$|(^|\/)Gemfile$/ { hit("ruby", $0) }
  /(^|\/)config\/routes[.]rb$|(^|\/)bin\/rails$/ { hit("rails", $0) }
  /[.]go$|(^|\/)go[.]mod$/ { hit("go", $0) }
  /[.](java|kt|kts)$|(^|\/)(pom[.]xml|build[.]gradle(\.kts)?)$/ { hit("java", $0) }
  /[.](cs|csproj|sln|cshtml|razor)$/ { hit("dotnet", $0) }
  /(^|\/)Cargo[.]toml$|[.]rs$/ { hit("rust", $0) }
  /[.](c|cc|cpp|cxx|h|hh|hpp|hxx)$|(^|\/)CMakeLists[.]txt$/ { hit("c-cpp", $0) }
  /(^|\/)(AndroidManifest[.]xml|pubspec[.]yaml|Podfile|Info[.]plist)$|[.](swift|dart)$|[.]xcodeproj\// { hit("mobile", $0) }
  /(^|\/)(Dockerfile[^\/]*|(docker-)?compose[^\/]*[.]ya?ml|[^\/]*[.]tf|nginx[^\/]*[.]conf|[.]htaccess|httpd[.]conf|traefik[^\/]*[.]ya?ml|Chart[.]yaml)$|(^|\/)(k8s|helm|kubernetes|deploy|charts)\/.*[.]ya?ml$/ { hit("infra", $0) }
  /[.](graphql|gql|proto)$|(^|\/)app\/channels\/[^\/]+[.]rb$|(^|\/)routes\/channels[.]php$/ { hit("api", $0) }
  /(^|\/)([.](claude|codex|agents|gemini|windsurf|devin)\/|[.]github\/(hooks|agents|skills|copilot)\/|[.]mcp[.]json$|CLAUDE[.]md$|AGENTS[.]md$|[.]cursor\/|[.]cursorrules$|[.]windsurfrules$|[.]github\/copilot-instructions[.]md$|[.]vscode\/mcp[.]json$|GEMINI[.]md$)/ { hit("agents", $0) }
  /(^|\/)(composer[.]json|package[.]json|requirements[^\/]*[.]txt|pyproject[.]toml|Pipfile|setup[.]py|Gemfile|go[.]mod|pom[.]xml|build[.]gradle(\.kts)?|[^\/]*[.]csproj|Cargo[.]toml|pubspec[.]yaml|(docker-)?compose[^\/]*[.]ya?ml)$/ { print > man }
  depth <= 2 && /[.]php$|(^|\/)readme[.]txt$|[.]xml$/ { print > man }
  END { for (i = 1; i <= n; i++) print order[i] "\t" seen[order[i]] }
' "$tmp/files" > "$tmp/path"
: >> "$tmp/manifests"

if [ -s "$tmp/manifests" ]; then
  while IFS= read -r f; do [ -f "$f" ] && [ ! -L "$f" ] && printf './%s\0' "$f"; done < "$tmp/manifests" | xargs -0 "$AWK" '
    function hit(id,   f) { if (!(id in seen)) { f = FILENAME; sub(/^[.]\//, "", f); seen[id] = f; order[++n] = id } }
    FNR > 120 { next }
    { l = tolower($0) }
    FILENAME ~ /composer[.]json$/ {
      if (l ~ /"laravel\/(framework|lumen-framework)"/) hit("laravel")
      if (l ~ /"symfony\/(framework-bundle|http-kernel)"/) hit("symfony")
      if (l ~ /"yiisoft\/yii2?"/) hit("yii")
      if (l ~ /"drupal\/core/) hit("drupal")
      if (l ~ /"magento\/(framework|product-)/) hit("magento")
      if (l ~ /"(johnpbloch|roots)\/wordpress|"type"[[:space:]]*:[[:space:]]*"wordpress-(plugin|theme)"/) hit("wordpress")
      if (l ~ /"prestashop\/|"type"[[:space:]]*:[[:space:]]*"prestashop-module"/) hit("prestashop")
      if (l ~ /"joomla\//) hit("joomla")
      if (l ~ /"(webonyx\/graphql-php|nuwave\/lighthouse|rebing\/graphql-laravel)"|"(laravel\/reverb|pusher\/pusher-php-server|cboden\/ratchet)"/) hit("api")
      if (l ~ /"(openai-php|anthropic|mozex\/anthropic|prism-php|echolabsdev\/prism|neuron-core|theodo-group\/llphant)/) hit("llm")
    }
    FILENAME ~ /package[.]json$/ {
      if (l ~ /"next"[[:space:]]*:/) hit("next")
      if (l ~ /"nuxt3?"[[:space:]]*:/) hit("nuxt")
      if (l ~ /"(react|react-dom|@remix-run\/[a-z-]+|react-router)"[[:space:]]*:/) hit("react")
      if (l ~ /"vue"[[:space:]]*:/) hit("vue")
      if (l ~ /"(svelte|@sveltejs\/kit)"[[:space:]]*:/) hit("svelte")
      if (l ~ /"@angular\/core"[[:space:]]*:/) hit("angular")
      if (l ~ /"electron"[[:space:]]*:/) hit("electron")
      if (l ~ /"(react-native|expo|@capacitor\/core|@ionic\/[a-z-]+|cordova)"[[:space:]]*:/) hit("mobile")
      if (l ~ /"(graphql|@apollo\/server|apollo-server[a-z-]*|graphql-yoga|mercurius|@grpc\/grpc-js|socket[.]io|ws|@nestjs\/websockets|@trpc\/server)"[[:space:]]*:/) hit("api")
      if (l ~ /"(openai|@anthropic-ai\/sdk|@google\/genai|@google\/generative-ai|ai|langchain|@langchain\/[a-z-]+|llamaindex|@modelcontextprotocol\/sdk)"[[:space:]]*:/) hit("llm")
    }
    FILENAME ~ /(requirements[^\/]*[.]txt|pyproject[.]toml|Pipfile|setup[.]py)$/ {
      if (l ~ /(^|[^a-z_-])django([^a-z_-]|$)/) hit("django")
      if (l ~ /(^|[^a-z_-])flask([^a-z_-]|$)/) hit("flask")
      if (l ~ /(^|[^a-z_-])fastapi([^a-z_-]|$)/) hit("fastapi")
      if (l ~ /(^|[^a-z_-])(graphene|strawberry-graphql|ariadne|grpcio|channels|websockets|python-socketio)([^a-z_-]|$)/) hit("api")
      if (l ~ /(^|[^a-z_-])(openai|anthropic|google-genai|langchain[a-z_-]*|llama-index[a-z_-]*|litellm|mcp)([^a-z_-]|$)/) hit("llm")
    }
    FILENAME ~ /Gemfile$/ {
      if (l ~ /gem[[:space:]]+.rails[^a-z_-]/) hit("rails")
      if (l ~ /gem[[:space:]]+.(graphql|grpc|action_?cable)/) hit("api")
    }
    FILENAME ~ /(pom[.]xml|build[.]gradle(\.kts)?)$/ {
      if (l ~ /org[.]springframework|spring-boot/) hit("spring")
      if (l ~ /graphql|grpc|websocket/) hit("api")
    }
    FILENAME ~ /[.]csproj$/ { if (l ~ /graphql|grpc|signalr/) hit("api") }
    FILENAME ~ /go[.]mod$/ { if (l ~ /graphql|google[.]golang[.]org\/grpc|gorilla\/websocket|nhooyr[.]io\/websocket|coder\/websocket/) hit("api") }
    FILENAME ~ /Cargo[.]toml$/ { if (l ~ /(async-graphql|juniper|tonic|tokio-tungstenite)/) hit("api") }
    FILENAME ~ /compose[^\/]*[.]ya?ml$/ { if (l ~ /traefik/) hit("infra") }
    FILENAME ~ /[.]php$/ {
      if (l ~ /^[[:space:]*#]*plugin name:|^[[:space:]*#]*theme name:/) hit("wordpress")
      if (l ~ /_ps_version_|extends[[:space:]]+(module|paymentmodule|carriermodule|modulefrontcontroller|moduleadmincontroller)/) hit("prestashop")
      if (l ~ /defined\([[:space:]]*.(_jexec|jpath_base)|joomla\\cms\\/) hit("joomla")
      if (l ~ /mage::|magento\\framework\\/) hit("magento")
    }
    FILENAME ~ /readme[.]txt$/ { if (l ~ /^(requires at least|stable tag):/) hit("wordpress") }
    FILENAME ~ /[.]xml$/ { if (l ~ /<extension[^>]+type="(component|module|plugin|template|package|library|file)"/) hit("joomla") }
    END { for (i = 1; i <= n; i++) print order[i] "\t" seen[order[i]] }
  ' > "$tmp/content" 2>/dev/null
fi

cat "$tmp/path" "$tmp/content" 2>/dev/null | "$AWK" -F'\t' -v v=$verbose '
  !seen[$1]++ { ids[++n] = $1; ev[$1] = $2 }
  END {
    for (i = 1; i <= n; i++) {
      id = ids[i]
      if (id ~ /^(laravel|symfony|yii|wordpress|prestashop|joomla|drupal|magento)$/ && !("php" in seen)) { seen["php"]; ids[++n] = "php"; ev["php"] = ev[id] }
      if (id ~ /^(django|flask|fastapi)$/ && !("python" in seen)) { seen["python"]; ids[++n] = "python"; ev["python"] = ev[id] }
      if (id == "rails" && !("ruby" in seen)) { seen["ruby"]; ids[++n] = "ruby"; ev["ruby"] = ev[id] }
      if (id == "spring" && !("java" in seen)) { seen["java"]; ids[++n] = "java"; ev["java"] = ev[id] }
    }
    for (i = 1; i <= n; i++) {
      if (v) print ids[i] "\t" ev[ids[i]]
      else out = out (out == "" ? "" : " ") ids[i]
    }
    if (!v) print out
  }'
