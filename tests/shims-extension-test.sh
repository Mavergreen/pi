#!/bin/sh
# platform: host-agnostic -- runs share/pi/agent-command-shims.js under node 22 or later, and its line under /bin/sh
# spec: .superpowers/specs/2026-12-14-agent-command-shims-design.md, "Decisions" -- the extension starts every bash
#       tool command by sourcing the shims' env.sh, and changes nothing else
set -eu
. "$(dirname "$0")/lib/harness.sh"
h_setup
NODE=""
for n in /usr/local/mavergreen/node24/bin/node "$(command -v node 2>/dev/null || :)"; do
  [ -n "$n" ] && [ -x "$n" ] || continue
  case "$("$n" -p 'process.versions.node.split(".")[0] >= 22' 2>/dev/null)" in true) NODE="$n"; break ;; esac
done
[ -n "$NODE" ] || { echo "shims-extension-test: no node 22 or later; skipped"; exit 77; }
EXT="$(cd "$(dirname "$0")/.." && pwd -P)/tree/share/pi/agent-command-shims.js"
# platform: Mac OS X 10.9 has no timeout(1); cap node with it only where it exists
CAP=""; ! command -v timeout >/dev/null 2>&1 || CAP="timeout 30"

# spec: Pi's docs/extensions.md "tool_call" -- prints the command the handlers leave, "same" if untouched, "none" without one
rewrite() { # TOOL COMMAND-JSON
  $CAP "$NODE" --input-type=module -e '
    const mod = await import(process.argv[1]);
    const handlers = [];
    mod.default({ on: (ev, fn) => { if (ev === "tool_call") handlers.push(fn); } });
    if (handlers.length === 0) { console.log("none"); process.exit(0); }
    const input = { command: JSON.parse(process.argv[3]) };
    const before = JSON.stringify(input);
    for (const h of handlers) await h({ toolName: process.argv[2], toolCallId: "t", input }, {});
    process.stdout.write(JSON.stringify(input) === before ? "same" : input.command);
  ' "$EXT" "$1" "$2"
}

ENVF="$H/it's here/env.sh"
mkdir -p "$(dirname "$ENVF")"
printf 'PATH="sourced:$PATH"\n' > "$ENVF"
cmd="$(PI_AGENT_COMMAND_SHIMS_ENV="$ENVF" rewrite bash '"printf %s \"$PATH\""')"
h_assert_eq "sourced:/usr/bin:/bin" "$(PATH=/usr/bin:/bin /bin/sh -c "$cmd")" "a bash command first sources the shims' env.sh, quotes and spaces kept"
h_assert_eq 2 "$(printf '%s\n' "$cmd" | grep -c .)" "in one line before the one-line command"
h_assert_eq "same" "$(PI_AGENT_COMMAND_SHIMS_ENV="$ENVF" rewrite read '"x"')" "a read call is untouched"
h_assert_eq "same" "$(PI_AGENT_COMMAND_SHIMS_ENV="$ENVF" rewrite bash '42')" "a bash call whose command is no string is untouched"
h_assert_eq "none" "$(unset PI_AGENT_COMMAND_SHIMS_ENV; rewrite bash '"x"')" "without the shims' env.sh, no handler"
h_done
