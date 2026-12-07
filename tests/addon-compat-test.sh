#!/bin/sh
# platform: host-agnostic
set -eu
. "$(dirname "$0")/lib/harness.sh"
# spec: .github/workflows/release.yml on-mavericks -- the guest sets PI_NO_ADDON_BUILD: it has no clang22
#       (a 727 MB pkg), and tests/smoke-mavericks.sh loads the installed addon there instead
[ -z "${PI_NO_ADDON_BUILD:-}" ] || { echo "addon-compat: PI_NO_ADDON_BUILD is set; not building the addon here" >&2; exit 77; }
h_setup
[ -f "$H_REPO/build/msc.sh" ] || { echo "FAIL: no build/msc.sh" >&2; exit 1; }
[ -f "$H_REPO/build/build-addon.sh" ] || { echo "FAIL: no build/build-addon.sh" >&2; exit 1; }
if [ -z "${SHIPYARD_SCRIPTS:-}" ] || [ ! -d "$SHIPYARD_SCRIPTS" ]; then
  . "$H_REPO/build/msc.sh" || exit 1
fi
[ -f "$H_REPO/tree/libexec/pi/lib.sh" ] || exit 1
. "$H_REPO/tree/libexec/pi/lib.sh"
[ -f "$H_REPO/tree/libexec/pi/addon.sh" ] || exit 1
. "$H_REPO/tree/libexec/pi/addon.sh"

CL="$(HOME="$H_ORIG_HOME" sh "$SHIPYARD_SCRIPTS/fetch_clang22.sh" "$H_REPO/components/clang22")" || { echo "FAIL: cannot fetch the pinned clang22" >&2; exit 1; }
LIPO="${LIPO:-$CL/bin/llvm-lipo}"
OTOOL="${OTOOL:-$CL/bin/llvm-otool}"
NM="${NM:-$CL/bin/llvm-nm}"
STRINGS="${STRINGS:-$CL/bin/llvm-strings}"
export LIPO OTOOL NM STRINGS
NODE24=/usr/local/mavergreen/node24/bin/node
GUARD="$SHIPYARD_SCRIPTS/assert_binary_compatible.sh"

guard() {
  MAVERICKS_DEVIATIONS_ROOT="$H_REPO" MAVERICKS_ALLOW_ARCHS=x86_64 MAVERICKS_REQUIRE_DEFINED_SYMBOLS= \
    sh "$GUARD" "$1" >"$H/guard.out" 2>&1
}

archs() { "$LIPO" -info "$1" 2>/dev/null | sed -e "s/.*: //" -e "s/ *$//"; }

minos_of() {
  "$OTOOL" -l "$1" | awk '
    $1 == "cmd" && ($2 == "LC_VERSION_MIN_MACOSX" || $2 == "LC_BUILD_VERSION") { inlc = 1; next }
    $1 == "cmd" { inlc = 0 }
    inlc && ($1 == "version" || $1 == "minos") { print $2; exit }'
}

HOME="$H_ORIG_HOME" sh "$H_REPO/build/build-addon.sh" > "$H/build.out" || { echo "FAIL: build/build-addon.sh failed" >&2; exit 1; }
OUT="$(tail -n 1 "$H/build.out")"
NODE_FILE="$OUT/darwin-platform.node"
[ -f "$NODE_FILE" ] || { echo "FAIL: no $NODE_FILE" >&2; exit 1; }
NATIVE="$OUT/src/package/native"

h_assert_ok guard "$NODE_FILE"

h_assert_eq "x86_64" "$(archs "$NODE_FILE")" "the built addon is x86_64-only"

h_assert_eq "10.9" "$(minos_of "$NODE_FILE")" "the built addon's minos is 10.9"

want_id="$(pi_addon_source_id "$NATIVE")" || want_id="unavailable"
h_assert_eq "$want_id" "$(tr -d ' \t\r\n' < "$OUT/addon-source-id")" "addon-source-id equals the id of the fetched pi-tui native sources"

UP="$NATIVE/darwin/prebuilds/darwin-x64/darwin-platform.node"
if [ ! -f "$UP" ]; then
  echo "FAIL: upstream's prebuilt darwin-x64 addon is not in the fetched tarball: $UP" >&2
  H_FAILS=$((H_FAILS+1))
elif [ ! -f "$GUARD" ]; then
  echo "FAIL: the compat guard is missing: $GUARD" >&2
  H_FAILS=$((H_FAILS+1))
else
  guard "$UP" && rc=0 || rc=$?
  gout="$(cat "$H/guard.out")"
  h_assert_contains "$gout" "compat guard" "the guard ran on upstream's addon"
  case "$rc" in 0|126|127) echo "FAIL: guard exit status $rc is not a rejection of upstream's addon" >&2; H_FAILS=$((H_FAILS+1)) ;; esac
  upmin="$(minos_of "$UP")"
  if [ -n "$upmin" ]; then
    [ "$upmin" != "10.9" ] || { echo "FAIL: upstream's addon reads as minos 10.9" >&2; H_FAILS=$((H_FAILS+1)); }
    h_assert_contains "$gout" "minos" "the guard rejects upstream's addon (minos $upmin) by naming the minos pin"
  else
    h_assert_contains "$gout" "CANNOT MEASURE" "this host's tools cannot read upstream's addon, so the guard rejects it by failing closed (CANNOT MEASURE), not on a measured minos"
  fi
fi

# spec: SKILL.md "Rosetta: none, CI included" -- x86_64 executes only on a native x86_64 Darwin host
#       (10.9, or the mavericks-vm guest), decided from the CPU, never by trying
native_x86_64() {
  [ "$(uname -s)" = Darwin ] || return 1
  [ "$(sysctl -n hw.optional.arm64 2>/dev/null || :)" != 1 ]
}
if native_x86_64 && [ -x "$NODE24" ]; then
  loaded="$("$NODE24" -e '
    const m = { exports: {} };
    process.dlopen(m, process.argv[1]);
    const want = ["isModifierPressed", "getText", "setText", "getImage", "getFilePaths"];
    console.log(want.filter((k) => typeof m.exports[k] !== "function").join(" ") || "ok");
  ' "$NODE_FILE" 2>&1)" || loaded="dlopen failed: $loaded"
  h_assert_eq "ok" "$loaded" "process.dlopen exposes isModifierPressed, getText, setText, getImage, getFilePaths"
elif [ -n "${PI_REQUIRE_DLOPEN:-}" ]; then
  echo "FAIL: PI_REQUIRE_DLOPEN is set, and this host cannot dlopen the addon in node24 (not native x86_64 Darwin, or no $NODE24)" >&2
  H_FAILS=$((H_FAILS+1))
else
  echo "addon-compat: dlopen check not exercised on this host (it needs native x86_64 Darwin and node24 at $NODE24; the on-mavericks job runs it)"
fi
h_done
