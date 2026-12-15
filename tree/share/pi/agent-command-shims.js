// platform: macOS-only -- a Pi extension the launcher loads on Mac OS X 10.9
// spec: .superpowers/specs/2026-12-14-agent-command-shims-design.md, "Decisions" -- every command Pi's agent runs
//       through its bash tool starts by sourcing Agent Command Shims' env.sh, which puts their bin first on PATH
//       once. It runs after the tool shell's own startup, so neither path_helper (/etc/zshenv, /etc/profile) nor
//       a person's dotfiles can reorder it, under sh, bash or zsh as Pi's shellPath. The launcher passes the
//       file in PI_AGENT_COMMAND_SHIMS_ENV and the bin in AGENT_COMMAND_SHIMS_BIN; nothing else gets it on PATH.
// spec: claude-code .superpowers/specs/2026-12-14-adopt-agent-command-shims-design.md "Addendum" -- the shared file,
//       so a fix to it reaches every agent; one line, so shell errors' line numbers shift by one, as Pi's own
//       shellCommandPrefix already shifts them

// The line put before each command: source ENV, single-quoted for any shell Pi runs.
export function shimsLine(env) {
  return `. '${env.replace(/'/g, "'\\''")}'\n`;
}

export default function (pi) {
  const env = process.env.PI_AGENT_COMMAND_SHIMS_ENV;
  if (!env) return;
  const line = shimsLine(env);
  // Pi's docs/extensions.md, "tool_call": event.input is mutable, and the mutation is what executes.
  pi.on("tool_call", (event) => {
    if (event.toolName === "bash" && typeof event.input.command === "string") {
      event.input.command = line + event.input.command;
    }
  });
}
