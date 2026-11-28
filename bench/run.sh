#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
scan="$here/../plugins/appsec-review/skills/security-check/scripts/scan.sh"
dir=${APPSEC_BENCH_DIR:-$HOME/.cache/appsec-review-bench}
mkdir -p "$dir" || exit 1
targets=${*:-java python juiceshop}

fetch() {
  [ -d "$dir/$1/.git" ] && return 0
  git clone --quiet --depth 1 --branch "$3" "$2" "$dir/$1" 2>/dev/null || git clone --quiet --depth 1 "$2" "$dir/$1"
}
timed_scan() {
  local s e
  s=$(date +%s)
  (cd "$1" && bash "$scan" diff 4b825dc642cb6eb9a060e54bf8d69288fbee4904 --format tsv > "$2" 2>/dev/null)
  e=$(date +%s); echo $((e - s))
}

cat > "$dir/catmap.tsv" <<'EOF'
cmdi	INJ3
sqli	INJ1
xss	XSS
pathtraver	FILE3
ldapi	INJ6
xpathi	INJ6
hash	CRY4 AUTH1
crypto	CRY3 CRY11
weakrand	CRY5
securecookie	AUTH7
trustbound	-
codeinj	INJ4
xxe	INJ5
redirect	RF5
deserialization	INT1
EOF

owasp() {
  local name=$1 csv=$2 rx=$3 secs
  secs=$(timed_scan "$dir/$name" "$dir/$name.tsv")
  awk -F'\t' -v rx="$rx" -v csvf="$csv" -v catf="$dir/catmap.tsv" -v name="$name" -v secs="$secs" '
    BEGIN {
      while ((getline l < catf) > 0) { split(l, a, "\t"); n = split(a[2], ids, " "); for (i = 1; i <= n; i++) want[a[1], ids[i]] = 1; cats[a[1]] = 1 }
      while ((getline l < csvf) > 0) {
        if (l ~ /^#/) continue
        split(l, f, ","); t = f[1]; gsub(/[ \t]/, "", t); c = f[2]; gsub(/[ \t]/, "", c); r = f[3]; gsub(/[ \t]/, "", r)
        cat[t] = c; real[t] = (r == "true")
      }
    }
    $2 ~ rx { t = $2; sub(/^.*\//, "", t); sub(/[.][a-z]+$/, "", t); id = $1; fam = id; sub(/[0-9]+$/, "", fam)
      if (!(t in cat)) next
      c = cat[t]; if (want[c, id] || want[c, fam]) hit[t] = 1 }
    END {
      for (t in cat) { c = cat[t]; if (real[t]) { P[c]++; if (hit[t]) TP[c]++ } else { N[c]++; if (hit[t]) FP[c]++ } }
      printf "\n### %s (scan %ss)\n\n| Category | Real | TPR | FPR | Youden |\n|---|---|---|---|---|\n", name, secs
      for (c in P) { tpr = TP[c] / P[c]; fpr = (N[c] ? FP[c] / N[c] : 0); if (want[c, "-"]) { printf "| %s | %d | not covered by design | | |\n", c, P[c]; continue }
        printf "| %s | %d | %.0f%% | %.0f%% | %+.0f |\n", c, P[c], 100 * tpr, 100 * fpr, 100 * (tpr - fpr); sp += P[c]; st += TP[c]; sn += N[c]; sf += FP[c] }
      printf "| **all covered** | %d | %.0f%% | %.0f%% | %+.0f |\n", sp, 100 * st / sp, 100 * sf / sn, 100 * (st / sp - sf / sn)
    }' "$dir/$name.tsv"
}

for t in $targets; do
  case $t in
    java)
      fetch BenchmarkJava https://github.com/OWASP-Benchmark/BenchmarkJava.git master
      owasp BenchmarkJava "$dir/BenchmarkJava/expectedresults-1.2.csv" 'testcode/BenchmarkTest[0-9]+[.]java$' ;;
    python)
      fetch BenchmarkPython https://github.com/OWASP-Benchmark/BenchmarkPython.git main
      owasp BenchmarkPython "$(ls "$dir"/BenchmarkPython/expectedresults-*.csv | head -1)" 'testcode/BenchmarkTest[0-9]+[.]py$' ;;
    juiceshop)
      fetch juice-shop https://github.com/juice-shop/juice-shop.git master
      secs=$(timed_scan "$dir/juice-shop" "$dir/juice-shop.tsv")
      (cd "$dir/juice-shop" && git grep -n 'vuln-code-snippet vuln-line' -- '*.ts' '*.js' ':!test' ':!frontend/src/**/*.spec.ts') > "$dir/juice-shop.truth" 2>/dev/null
      awk -F'\t' -v truth="$dir/juice-shop.truth" -v secs="$secs" '
        { for (d = -2; d <= 2; d++) near[$2 ":" ($3 + d)] = 1; files[$2] = 1 }
        END { while ((getline l < truth) > 0) { split(l, a, ":"); n++; if ((a[1] ":" a[2]) in near) h++ }
          printf "\n### OWASP Juice Shop (scan %ss)\n\n| Marked vulnerable lines | With a lead within +/-2 lines | Recall |\n|---|---|---|\n| %d | %d | %.0f%% |\n", secs, n, h, (n ? 100 * h / n : 0) }' "$dir/juice-shop.tsv" ;;
  esac
done
