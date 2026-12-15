#!/bin/sh
# platform: macOS-only -- drives the launcher, which targets Mac OS X 10.9's sh and tools
# spec: tree/bin/pi -- a session gets -e agent-command-shims.js, and -e computer-use-macosx.js when that product is
#       installed; subcommands get neither
set -eu
. "$(dirname "$0")/lib/harness.sh"
h_setup

MG="$H/root/usr/local/mavergreen"
for s in node24 fd rg computer-use-macosx agent-command-shims; do mkdir -p "$MG/$s"; : > "$MG/$s/mavergreen.plist"; done
mkdir -p "$MG/agent-command-shims/share/agent-command-shims" && : > "$MG/agent-command-shims/share/agent-command-shims/env.sh"
mkdir -p "$MG/node24/bin" "$MG/computer-use-macosx/bin"
printf '#!/bin/sh\n' > "$MG/computer-use-macosx/bin/computer-use-macosx"
chmod +x "$MG/computer-use-macosx/bin/computer-use-macosx"
cat > "$MG/node24/bin/node" <<'NODE'
#!/bin/sh
shift
printf '%s\n' "$@" > "$H/args"
NODE
chmod +x "$MG/node24/bin/node"
A="$HOME/.pi/agent/install"
mkdir -p "$A/releases/1.1.0/node_modules/.bin"
printf '#!/bin/sh\n' > "$A/releases/1.1.0/node_modules/.bin/pi"
chmod +x "$A/releases/1.1.0/node_modules/.bin/pi"
printf '%s\n' '{"kind":"pi-managed-install","schemaVersion":1,"layout":"releases-v1"}' > "$A/managed-install.json"
printf '1.1.0\n' > "$A/current-version"
EXT="$(cd "$MG/pi" && pwd -P)/share/pi/computer-use-macosx.js"
SEXT="$(cd "$MG/pi" && pwd -P)/share/pi/agent-command-shims.js"

args() { rm -f "$H/args"; "$MG/pi/bin/pi" "$@" >/dev/null 2>&1; tr '\n' ' ' < "$H/args" | sed 's/ $//'; }

h_assert_eq 1 "$([ -f "$EXT" ] && echo 1 || echo 0)" "pi ships the extension"
h_assert_eq "-e $SEXT -e $EXT" "$(args)" "a bare launch loads the extension"
h_assert_eq "-e $SEXT -e $EXT -p hello" "$(args -p hello)" "a session's own options follow the extension"
h_assert_eq "-e $SEXT -e $EXT fix the bug" "$(args "fix the bug")" "a prompt is a session too"
for c in install remove uninstall update list config auth mcp; do
  h_assert_eq "$c x" "$(args "$c" x)" "the $c subcommand gets no -e, which it would refuse"
done

rm "$MG/computer-use-macosx/bin/computer-use-macosx"
h_assert_eq "-e $SEXT -p hello" "$(args -p hello)" "without the server installed, only the shims extension"

grep -q 'registerMcpServer("computer-use-macosx"' "$EXT" || { echo "FAIL: the extension registers computer-use-macosx" >&2; H_FAILS=$((H_FAILS+1)); }
grep -q '"../../../computer-use-macosx/bin/computer-use-macosx"' "$EXT" \
  || { echo "FAIL: the extension names the server beside pi, from share/pi" >&2; H_FAILS=$((H_FAILS+1)); }
h_done
