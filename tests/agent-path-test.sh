#!/bin/sh
# platform: macOS-only -- /etc/zshenv runs path_helper for every zsh, putting /etc/paths ahead of PATH
# spec: .superpowers/specs/2026-12-14-agent-command-shims-design.md, "Goals" -- a command Pi's agent runs, under a
#       zsh that runs path_helper and a dotfile that puts its own directory first, still finds the shims' sed
set -eu
. "$(dirname "$0")/lib/harness.sh"
h_setup
[ "$(uname -s)" = Darwin ] || { echo "agent-path-test: needs Darwin's path_helper; skipped"; exit 77; }
NODE=""
for n in /usr/local/mavergreen/node24/bin/node "$(command -v node 2>/dev/null || :)"; do
  [ -n "$n" ] && [ -x "$n" ] || continue
  case "$("$n" -p 'process.versions.node.split(".")[0] >= 22' 2>/dev/null)" in true) NODE="$n"; break ;; esac
done
[ -n "$NODE" ] || { echo "agent-path-test: no node 22 or later; skipped"; exit 77; }
EXT="$(cd "$(dirname "$0")/.." && pwd -P)/tree/share/pi/agent-command-shims.js"
# platform: Mac OS X 10.9 has no timeout(1); cap node with it only where it exists
CAP=""; ! command -v timeout >/dev/null 2>&1 || CAP="timeout 30"
# spec: agent-command-shims share/agent-command-shims/env.sh -- the shims' own file, the one the pkg installs, or another copy
ENVF="${AGENT_COMMAND_SHIMS_ENV_SH:-/usr/local/mavergreen/agent-command-shims/share/agent-command-shims/env.sh}"
[ -f "$ENVF" ] || { echo "agent-path-test: no agent-command-shims env.sh at $ENVF; skipped"; exit 77; }

T="$H/agent path"
mkdir -p "$T/shims/bin" "$T/dot/bin" "$T/zdot"
for d in shims dot; do printf '#!/bin/sh\n' > "$T/$d/bin/sed"; chmod +x "$T/$d/bin/sed"; done
printf 'PATH="%s/dot/bin:$PATH"\n' "$T" > "$T/zdot/.zshenv"
printf 'PATH="%s/dot/bin:$PATH"\n' "$T" > "$T/bashenv"

# spec: pi-coding-agent dist/core/tools/bash.js -- Pi runs a bash tool command as `SHELL -c COMMAND`, in pi's environment
run() { # SHELL COMMAND
  env PATH="$T/shims/bin:/usr/bin:/bin" AGENT_COMMAND_SHIMS_BIN="$T/shims/bin" ZDOTDIR="$T/zdot" BASH_ENV="$T/bashenv" "$1" -c "$2"
}
rewritten="$(PI_AGENT_COMMAND_SHIMS_ENV="$ENVF" $CAP "$NODE" --input-type=module -e '
  const mod = await import(process.argv[1]);
  let handler;
  mod.default({ on: (ev, fn) => { handler = fn; } });
  const event = { toolName: "bash", toolCallId: "t", input: { command: "command -v sed" } };
  await handler(event, {});
  process.stdout.write(event.input.command);
' "$EXT")"

for sh in /bin/zsh /bin/bash; do
  got="$(run "$sh" 'command -v sed')"
  [ "$got" != "$T/shims/bin/sed" ] || { echo "FAIL: $sh: control: the launcher's PATH alone already wins, so this proves nothing" >&2; H_FAILS=$((H_FAILS+1)); }
  h_assert_eq "$T/shims/bin/sed" "$(run "$sh" "$rewritten")" "$sh: with the extension's line, sed is the shims' despite startup files"
  h_assert_eq 1 "$(run "$sh" "$(printf '%s' "$rewritten" | sed 's/command -v sed$/printf %s "$PATH"/')" | tr ':' '\n' | grep -cxF "$T/shims/bin")" "$sh: and the shims' bin is on PATH once"
done
h_done
