#!/usr/bin/env bash
here=$(cd "$(dirname "$0")" && pwd)
status=0
for t in lint-patterns.sh run.sh scan-security-test.sh tamper-test.sh features-test.sh gate-test.sh install-test.sh posture-test.sh authz-test.sh; do
  [ -f "$here/$t" ] || continue
  echo "== $t"
  bash "$here/$t" || status=1
done
[ $status -eq 0 ] && echo "ALL PASS" || echo "SOME SUITES FAILED"
exit $status
