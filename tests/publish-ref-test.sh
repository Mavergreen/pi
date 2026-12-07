#!/bin/sh
# platform: host-agnostic
#   usage: sh tests/publish-ref-test.sh
#          Runs release.yml's version-check publish decision (its case on "$GITHUB_EVENT_NAME:$GITHUB_REF")
#          against stubbed shipyard scripts that always answer PUBLISH, and holds that only a push or a
#          dispatch on refs/heads/main can publish: a branch push, a pull request or a branch dispatch never does.
set -eu
. "$(dirname "$0")/lib/harness.sh"
h_setup
WF="$H_REPO/.github/workflows/release.yml"
awk '/case "\$GITHUB_EVENT_NAME:\$GITHUB_REF" in/ { on = 1 } on { print } on && /^ *esac$/ { exit }' "$WF" > "$H/decide.sh"
grep -q 'esac' "$H/decide.sh" || { echo "FAIL: no publish decision (case on \$GITHUB_EVENT_NAME:\$GITHUB_REF) found in $WF" >&2; exit 1; }
S="$H/stub"
mkdir "$S"
printf 'echo v1:sha256:0\n' > "$S/release-state.sh"
printf 'echo PUBLISH\n' > "$S/release-needed.sh"
printf 'echo 9.9.9-mavericks.2\n' > "$S/release-version.sh"

decide() {
  ( GITHUB_EVENT_NAME="$1" GITHUB_REF="$2" mode="$3" minted="$4" GITHUB_REPOSITORY=Mavergreen/pi \
      SHIPYARD_SCRIPTS="$S" full=9.9.9-mavericks.1 rel=no
    . "$H/decide.sh" >/dev/null
    echo "$rel" ) || echo "error"
}

for minted in no yes; do
  for mode in auto local; do
    h_assert_eq no "$(decide push refs/heads/linux-build "$mode" "$minted")" "a branch push never publishes ($mode, minted=$minted)"
    h_assert_eq no "$(decide pull_request refs/pull/27/merge "$mode" "$minted")" "a pull request never publishes ($mode, minted=$minted)"
    h_assert_eq no "$(decide workflow_dispatch refs/heads/linux-build "$mode" "$minted")" "a dispatch on a branch never publishes ($mode, minted=$minted)"
    h_assert_eq no "$(decide schedule refs/heads/main "$mode" "$minted")" "a scheduled run never publishes ($mode, minted=$minted)"
  done
done
h_assert_eq yes "$(decide push refs/heads/main auto no)" "a push to main publishes a new upstream"
h_assert_eq no "$(decide push refs/heads/main auto yes)" "a push to main of a released upstream does not publish"
h_assert_eq yes "$(decide workflow_dispatch refs/heads/main auto yes)" "a dispatch on main publishes a declared state no release carries"
h_done
