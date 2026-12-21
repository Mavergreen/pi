#!/bin/sh
# platform: host-agnostic
set -eu
. "$(dirname "$0")/lib/harness.sh"
h_setup
R="$H_REPO/README.md"

section() { sed -n "/^## $1\$/,/^## /p" "$R"; }
USE="$(section "How to use")"
h_assert_contains "$USE" 'curl -fsSL https://github.com/Mavergreen/pi/releases/latest/download/install.sh | sh' "How to use gives the one-command install"
h_assert_contains "$USE" 'export PATH="$HOME/.local/bin:$PATH"' "How to use puts the standalone launcher first"
h_assert_contains "$USE" '/usr/local/bin/pi' "How to use mentions the optional shared launcher"

h_done
