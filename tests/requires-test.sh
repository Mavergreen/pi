#!/bin/sh
# platform: macOS-only -- drives the launcher, which targets Mac OS X 10.9's sh and tools
set -eu
. "$(dirname "$0")/lib/harness.sh"
h_setup

MG="$H/root/usr/local/mavergreen"
mkdir -p "$H/links"
ln -s "$MG/pi/bin/pi" "$H/links/pi"

h_assert_eq "node24 https://github.com/Mavergreen/nodejs-24/releases/latest
fd https://github.com/Mavergreen/fd/releases/latest
rg https://github.com/Mavergreen/rg/releases/latest
computer-use-macosx https://github.com/Mavergreen/computer-use-macosx/releases/latest
agent-command-shims>=20261214.2 https://github.com/Mavergreen/agent-command-shims/releases/latest" "$(cat "$MG/pi/share/pi/requires")" "requires manifest"

run_pi() { rc=0; err=$("$H/links/pi" 2>&1 >/dev/null) || rc=$?; }

for s in node24 fd rg computer-use-macosx agent-command-shims; do mkdir -p "$MG/$s"; : > "$MG/$s/mavergreen.plist"; done
mkdir -p "$MG/agent-command-shims/share/agent-command-shims" && : > "$MG/agent-command-shims/share/agent-command-shims/env.sh"
mkdir -p "$MG/node24/bin" "$HOME/.pi/agent/install/releases/1.1.0/node_modules/.bin"
printf '#!/bin/sh\nexit 0\n' > "$MG/node24/bin/node"
printf '#!/bin/sh\n' > "$HOME/.pi/agent/install/releases/1.1.0/node_modules/.bin/pi"
chmod +x "$MG/node24/bin/node" "$HOME/.pi/agent/install/releases/1.1.0/node_modules/.bin/pi"
printf '%s\n' '{"kind":"pi-managed-install","schemaVersion":1,"layout":"releases-v1"}' > "$HOME/.pi/agent/install/managed-install.json"
printf '1.1.0\n' > "$HOME/.pi/agent/install/current-version"
run_pi
h_assert_eq 0 "$rc" "all present exits 0"
case "$err" in *"not installed"*|*missing*) h_assert_eq "" "$err" "all present has no requires complaint" ;; esac

for s in node24:nodejs-24 fd:fd rg:rg computer-use-macosx:computer-use-macosx agent-command-shims:agent-command-shims; do
  short="${s%%:*}"; repo="${s#*:}"
  mv "$MG/$short/mavergreen.plist" "$MG/$short/gone"
  run_pi
  [ "$rc" -ne 0 ] || { echo "FAIL: $short missing should fail" >&2; H_FAILS=$((H_FAILS+1)); }
  h_assert_contains "$err" "pi: $short is not installed; get it from https://github.com/Mavergreen/$repo/releases/latest" "$short missing message"
  mv "$MG/$short/gone" "$MG/$short/mavergreen.plist"
done
for _ in once; do
  mv "$MG/agent-command-shims/share/agent-command-shims/env.sh" "$MG/agent-command-shims/gone-env"
  run_pi
  [ "$rc" -ne 0 ] || { echo "FAIL: shims without env.sh should fail" >&2; H_FAILS=$((H_FAILS+1)); }
  h_assert_contains "$err" "pi: agent-command-shims is older than 20261214.2, which Pi needs; get it from https://github.com/Mavergreen/agent-command-shims/releases/latest" "shims too old message"
  mv "$MG/agent-command-shims/gone-env" "$MG/agent-command-shims/share/agent-command-shims/env.sh"
done

# spec: tree/libexec/pi/lib.sh pi_require_dir -- installed, the requires are Pi's siblings; unpacked from the
#       standalone archive (no manifest), each is at its own pkg prefix, and every one requires names resolves
lib_dirs() { ( PI_TREE="$1"; PI_MG="$(dirname "$1")"; . "$MG/pi/libexec/pi/lib.sh"
  while read -r s _u || [ -n "$s" ]; do [ -z "$s" ] || pi_require_dir "$s" || echo "unresolved $s"; done < "$MG/pi/share/pi/requires" ); }
h_assert_eq "$MG/node24 $MG/fd $MG/rg $MG/computer-use-macosx $MG/agent-command-shims" "$(lib_dirs "$MG/pi" | tr '\n' ' ' | sed 's/ $//')" "installed: requires are siblings"
mkdir -p "$H/unpacked/pi-1.0.0" && cp -R "$MG/pi/." "$H/unpacked/pi-1.0.0/" && rm "$H/unpacked/pi-1.0.0/mavergreen.plist"
h_assert_eq "/usr/local/mavergreen/node24 /usr/local/mavergreen/fd /usr/local/mavergreen/rg /usr/local/mavergreen/computer-use-macosx /usr/local/mavergreen/agent-command-shims" \
  "$(lib_dirs "$H/unpacked/pi-1.0.0" | tr '\n' ' ' | sed 's/ $//')" "standalone: requires are at their pkg prefixes"
printf 'nosuch https://example.invalid\n' >> "$H/unpacked/pi-1.0.0/share/pi/requires"
rc=0; err=$("$H/unpacked/pi-1.0.0/bin/pi" 2>&1 >/dev/null) || rc=$?
[ "$rc" -ne 0 ] || { echo "FAIL: an unknown require should fail" >&2; H_FAILS=$((H_FAILS+1)); }
case "$err" in *"is not installed"*|*"cannot locate"*) ;; *) h_assert_eq "a requires complaint" "$err" "unknown or absent require refused" ;; esac

mv "$MG/pi/share/pi/requires" "$MG/pi/share/pi/requires.gone"
run_pi
[ "$rc" -ne 0 ] || { echo "FAIL: missing requires should fail" >&2; H_FAILS=$((H_FAILS+1)); }
h_assert_contains "$err" "missing $(cd "$MG/pi" && pwd -P)/share/pi/requires" "missing requires message"
h_done
