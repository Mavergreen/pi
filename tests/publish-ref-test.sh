#!/bin/sh
# platform: host-agnostic
#   usage: sh tests/publish-ref-test.sh
#          release.yml's version-check takes its publish decision from shipyard's release-decision.sh, which
#          publishes only from refs/heads/main (a branch push, a pull request or a branch dispatch answers
#          not-main): shipyard's tests/release-decision-test.sh holds that rule. This holds that the workflow
#          decides there and nowhere else, and that publish waits on that answer.
# spec: shipyard scripts/release-decision.sh (QUEUE 230)
set -eu
WF="$(cd "$(dirname "$0")/.." && pwd)/.github/workflows/release.yml"
fail() { echo "FAIL: $*" >&2; exit 1; }
grep -q 'release-decision.sh" --product pi' "$WF" || fail "version-check must decide with release-decision.sh --product pi"
! grep -q 'release-needed.sh\|release-mode.sh' "$WF" || fail "a second publish decision beside release-decision.sh: one change, one publisher"
[ ! -f "$(dirname "$WF")/repackage-on-ingredient-bump.yml" ] || fail "repackage-on-ingredient-bump.yml is a second publisher"
awk '/^  publish:/{f=1;next} /^  [a-z][a-z-]*:$/{f=0} f' "$WF" | grep -q "needs.version-check.outputs.publish == 'yes'" \
  || fail "publish must run only when version-check's decision says publish=yes"
echo "PASS publish-ref"
