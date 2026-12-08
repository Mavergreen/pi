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
