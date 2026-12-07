#!/bin/sh
# platform: host-agnostic
#   usage: extract-component.sh PKG IDENTIFIER DESTDIR
#          Unpacks the Payload of PKG's (flat or product archive) component whose PackageInfo declares
#          identifier IDENTIFIER into the existing directory DESTDIR, through shipyard's pkg_read.sh.
#          Exits 1, naming IDENTIFIER, when PKG has no such component or its payload cannot be unpacked
#          (with pkg_read's message).
set -eu
[ $# -eq 3 ] || { echo "usage: extract-component.sh PKG IDENTIFIER DESTDIR" >&2; exit 2; }
pkg="$1"; id="$2"; dest="$3"
[ -f "$pkg" ] || { echo "extract-component: no such package: $pkg" >&2; exit 1; }
[ -d "$dest" ] || { echo "extract-component: no such directory: $dest" >&2; exit 1; }
REPO="$(cd "$(dirname "$0")/.." && pwd)"
if [ -z "${SHIPYARD_SCRIPTS:-}" ] || [ ! -d "$SHIPYARD_SCRIPTS" ]; then
  . "$REPO/build/msc.sh"
fi
work="$(mktemp -d "${TMPDIR:-/tmp}/extract-component.XXXXXX")"
trap 'rm -rf "$work"' EXIT
sh "$SHIPYARD_SCRIPTS/pkg_read.sh" expand "$pkg" "$work/x" 2>"$work/err" \
  || { echo "extract-component: cannot expand $pkg: $(cat "$work/err")" >&2; exit 1; }
facts="$(sh "$SHIPYARD_SCRIPTS/pkg_read.sh" facts "$work/x" 2>"$work/err")" \
  || { echo "extract-component: cannot read $pkg: $(cat "$work/err")" >&2; exit 1; }
printf '%s\n' "$facts" | grep -qxF "component $id install-location /" \
  || { echo "extract-component: $pkg has no component $id" >&2; exit 1; }
sh "$SHIPYARD_SCRIPTS/pkg_read.sh" payload "$work/x" "$id" "$dest" 2>"$work/err" \
  || { echo "extract-component: cannot unpack component $id: $(cat "$work/err")" >&2; exit 1; }
