// platform: macOS-only -- a Pi extension the launcher loads on Mac OS X 10.9
// spec: INGREDIENTS.md "Runtime requires" -- gives each Pi session the computer-use-macosx MCP server, installed
//       beside pi under the same prefix; a server of that name in mcp.json takes precedence (Pi's docs/mcp.md,
//       "Add servers from extensions"), so a user's own entry, disabled or not, wins and nothing is written
import { dirname, resolve } from "node:path";
import { fileURLToPath } from "node:url";

export default function (pi) {
  const here = dirname(fileURLToPath(import.meta.url));
  pi.registerMcpServer("computer-use-macosx", {
    command: resolve(here, "../../../computer-use-macosx/bin/computer-use-macosx"),
  });
}
