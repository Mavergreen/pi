#!/bin/sh
# platform: macOS-only -- exercises the INSTALLED pi pkg on Mac OS X 10.9 (the on-mavericks job's guest)
#   usage: PI_EXPECT_VERSION=<version> [PI_STANDALONE_ARCHIVE=<pi-version-macos-x86_64.tar.gz>] sh tests/smoke-mavericks.sh
#          Exits 77 without PI_EXPECT_VERSION (nothing to check against); the on-mavericks job sets it
#          and fails on 77.
set -eu
. "$(dirname "$0")/lib/harness.sh"
[ -n "${PI_EXPECT_VERSION:-}" ] || { echo "smoke-mavericks: PI_EXPECT_VERSION unset; nothing installed to check" >&2; exit 77; }
h_setup
MG=/usr/local/mavergreen
T="$MG/pi"

h_assert_eq "$PI_EXPECT_VERSION" "$(/usr/libexec/PlistBuddy -c 'Print :version' "$T/mavergreen.plist" 2>&1)" "the installed manifest is this run's pi"

loaded="$("$MG/node24/bin/node" -e '
  const m = { exports: {} };
  process.dlopen(m, process.argv[1]);
  const want = ["isModifierPressed", "getText", "setText", "getImage", "getFilePaths"];
  console.log(want.filter((k) => typeof m.exports[k] !== "function").join(" ") || "ok");
' "$T/share/pi/darwin-platform.node" 2>&1)" || loaded="dlopen failed: $loaded"
h_assert_eq "ok" "$loaded" "the installed node24 loads the installed addon and it exposes all five functions"

seed="$(cat "$T/share/pi/seed-version")"
rc=0; out="$("$MG/bin/pi" --version 2>&1)" || rc=$?
h_assert_eq 0 "$rc" "pi --version seeds Pi and runs it: $out"
h_assert_contains "$out" "$seed" "pi --version names the seeded Pi"

# spec: tree/bin/pi -- the subcommands it keeps -e away from are exactly the ones this Pi's help lists
help="$("$MG/bin/pi" --help 2>&1)" || :
pis="$(printf '%s\n' "$help" | sed -n '/^Commands:/,/^$/p' | sed -n 's/^  pi \([a-z][a-z-]*\) .*/\1/p' | sort -u | tr '\n' ' ')"
ours="$(sed -n 's/^    \([a-z|]*\)) ;;$/\1/p' "$T/bin/pi" | tr '|' '\n' | sort -u | tr '\n' ' ')"
h_assert_eq "$pis" "$ours" "the launcher's subcommand list is this Pi's"

# spec: SKILL.md "Standalone archive" -- unpacked anywhere, the archive's pi runs over the installed requires
if [ -n "${PI_STANDALONE_ARCHIVE:-}" ]; then
  mkdir -p "$H/un packed"
  tar -xzf "$PI_STANDALONE_ARCHIVE" -C "$H/un packed"
  rc=0; out="$("$H/un packed/pi-$PI_EXPECT_VERSION/bin/pi" --version 2>&1)" || rc=$?
  h_assert_eq 0 "$rc" "the standalone archive's pi --version runs, unpacked under a path with a space: $out"
  h_assert_contains "$out" "$seed" "the standalone archive's pi --version names the seeded Pi"
fi

rc=0; out="$(/usr/local/bin/mavergreen check 2>&1)" || rc=$?
h_assert_eq 0 "$rc" "mavergreen check finds the installed products consistent: $out"
h_done
