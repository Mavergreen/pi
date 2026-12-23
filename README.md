# `pi` for Mavericks

The [Pi coding agent](https://github.com/earendil-works/pi) for Mac OS X 10.9 Mavericks.

Well, actually, it's just a script named `pi` that does these things for you:

- Fetch and install upstream Pi
- Modify its native Node addon to run under Mavericks
- Use Mavergreen's `fd` and `rg` so Pi doesn't fetch incompatible binaries
- Give Pi Mavergreen's [`computer-use-macosx`](https://github.com/Mavergreen/computer-use-macosx) MCP server in every session, so it can see and drive your Mac (nothing is written to your config; an `mcp.json` entry of that name, such as a disabled one, takes precedence)

## How to use

```sh
curl -fsSL https://github.com/Mavergreen/pi/releases/latest/download/install.sh | sh
```

This installs (or updates) the `.pkg`s of what Pi needs, `node24`, `fd`, `rg`,
`computer-use-macosx` and `agent-command-shims`, asking for your password if any is missing or out of date. Then it
unpacks Pi's standalone archive into `~/.local/share/pi` (`$XDG_DATA_HOME/pi` when `XDG_DATA_HOME` is set to an absolute path) and links `~/.local/bin/pi` to it.
Run the line again to update.

Run `~/.local/bin/pi` directly, or use the command the installer prints if that path is taken. If `pi`
is missing or runs something else, put the new launcher first for this Terminal session with

```sh
export PATH="$HOME/.local/bin:$PATH"
```

To keep that change, add the same line to your shell's startup file.

If you prefer a shared command, the installer also prints a block you can copy to create
`/usr/local/bin/pi` with `sudo`. It refuses to overwrite an existing command. The shared launcher
checks the current account for a standalone install each time it runs, then falls back to the
system package. If neither is installed, it prints the one-line install command for that account.

To install or update Pi's `.pkg` instead, which brings an updater that keeps Pi current:

```sh
curl -fsSL https://github.com/Mavergreen/pi/releases/latest/download/install.sh | sh -s -- --pkg
```

Each release also has the archive itself, `pi-<version>-macos-x86_64.tar.gz`, which runs from
wherever you unpack it, as long as those four `.pkg`s are installed.
