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

This installs (or updates) the `.pkg`s of what Pi needs, `node24`, `fd`, `rg` and
`computer-use-macosx`, asking for your password if any is missing or out of date. Then it
unpacks Pi's standalone archive into `~/.local/share/pi` and links `~/.local/bin/pi` to it.
Add `~/.local/bin` to your `PATH`, or run that link. Run the line again to update.

To install Pi's `.pkg` instead, which brings an updater that keeps Pi current (once it is
installed, the plain line above updates the `.pkg` too, and installs no archive):

```sh
curl -fsSL https://github.com/Mavergreen/pi/releases/latest/download/install.sh | sh -s -- --pkg
```

Each release also has the archive itself, `pi-<version>-macos-x86_64.tar.gz`, which runs from
wherever you unpack it, as long as those four `.pkg`s are installed.
