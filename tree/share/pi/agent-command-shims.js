// platform: macOS-only -- a Pi extension the launcher loads on Mac OS X 10.9
// spec: .superpowers/specs/2026-12-14-agent-command-shims-design.md, "Decisions" -- every command Pi's agent runs
//       through its bash tool starts by putting Agent Command Shims' bin first on PATH. It runs after the tool
//       shell's own startup, so neither path_helper (/etc/zshenv, /etc/profile) nor a person's dotfiles can
//       reorder it, whatever shell Pi's shellPath names. The launcher passes the bin in
//       PI_AGENT_COMMAND_SHIMS_BIN; nothing else gets it on PATH.

// The line put before each command: PATH with BIN first, BIN single-quoted for any shell Pi runs.
export function shimsLine(bin) {
  return `PATH='${bin.replace(/'/g, "'\\''")}':"$PATH"; export PATH\n`;
}

export default function (pi) {
  const bin = process.env.PI_AGENT_COMMAND_SHIMS_BIN;
  if (!bin) return;
  const line = shimsLine(bin);
  // Pi's docs/extensions.md, "tool_call": event.input is mutable, and the mutation is what executes.
  pi.on("tool_call", (event) => {
    if (event.toolName === "bash" && typeof event.input.command === "string") {
      event.input.command = line + event.input.command;
    }
  });
}
