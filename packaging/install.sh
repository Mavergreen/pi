#!/bin/sh
# platform: macOS-only -- installs .pkg products with /usr/sbin/installer on Mac OS X 10.9
#   usage: curl -fsSL https://github.com/Mavergreen/pi/releases/latest/download/install.sh | sh [-s -- --pkg]
#          Installs or updates node24, fd, rg and computer-use-macosx, in that order, each from its repo's
#          latest release pkg, then Pi for Mavericks from its standalone archive,
#          pi-<version>-macos-x86_64.tar.gz: unpacked as the user into ~/.local/share/pi/pi-<version>, with
#          current pointing at it and ~/.local/bin/pi at current's launcher, the older release removed.
#          --pkg installs Pi's pkg instead, which brings its updater; with Pi's pkg already installed, the
#          plain one-liner updates it as --pkg does, and installs no archive. Every download is checked against
#          its release's SHA256SUMS. MAVERGREEN_RELEASES overrides the base URL that holds
#          <repo>/releases/latest/download/; MAVERGREEN_INSTALL_ROOT prefixes /usr/local/mavergreen
#          when reading what is already installed.

note() { printf 'Pi for Mavericks: %s\n' "$*"; }
die() { printf 'Pi for Mavericks: ERROR: %s\n' "$*" >&2; exit 1; }

pick() {
  url="$base/$1/releases/latest/download"
  sums="$tmp/$1.SHA256SUMS"
  [ -f "$sums" ] || curl -fsSL --proto-redir =https -o "$sums" "$url/SHA256SUMS" || die "$1: could not fetch $url/SHA256SUMS"
  awk -v re="$2" '
    { n = $2; sub(/^\*/, "", n) }
    NF == 2 && $1 ~ /^[0-9a-f]+$/ && length($1) == 64 && n ~ re { print $1, n }
  ' "$sums" > "$tmp/match"
  count="$(wc -l < "$tmp/match" | tr -d ' ')"
  [ "$count" -ne 0 ] || die "$1: its latest release lists no $3 in SHA256SUMS"
  [ "$count" -eq 1 ] || die "$1: its latest release lists $count $3 in SHA256SUMS, not one"
  cat "$tmp/match"
}

fetch() {
  url="$base/$1/releases/latest/download"
  note "downloading $2"
  curl -fL --proto-redir =https --progress-bar -o "$tmp/$2" "$url/$2" || die "$1: could not download $url/$2"
  got="$(shasum -a 256 "$tmp/$2" | cut -d' ' -f1)"
  [ -n "$got" ] && [ "$got" = "$3" ] || die "$2 does not match $url/SHA256SUMS (wanted $3, got ${got:-nothing})"
}

main() {
  set -eu
  mode=archive
  case "$#:${1-}" in
    0:) ;;
    1:--pkg) mode=pkg ;;
    *) echo "usage: install.sh [--pkg]" >&2; exit 2 ;;
  esac
  base="${MAVERGREEN_RELEASES:-https://github.com/Mavergreen}"
  root="${MAVERGREEN_INSTALL_ROOT-}"

  case "$(uname -s)" in Darwin) ;; *) die "only macOS is supported" ;; esac
  osver="$(sw_vers -productVersion 2>/dev/null || :)"
  case "$osver" in
    10.9.[5-9]|10.9.[1-9][0-9]*) ;;
    *) die "Mac OS X 10.9.5 is required; this Mac runs ${osver:-an unknown version}" ;;
  esac
  case "$(uname -m)" in x86_64|amd64) ;; *) die "unsupported arch: $(uname -m)" ;; esac
  if [ "$mode" = archive ] && [ -f "$root/usr/local/mavergreen/pi/mavergreen.plist" ]; then
    note "Pi's pkg is installed, so it is updated as --pkg would, and no archive is installed"
    mode=pkg
  fi
  if [ "$mode" = archive ]; then
    case "${HOME-}" in /*[!/.]*) ;; *) die "HOME must be an absolute path other than / (it is '${HOME-}')" ;; esac
    share="$HOME/.local/share/pi"
    link="$HOME/.local/bin/pi"
  fi

  tmp="$(mktemp -d "${TMPDIR:-/tmp}/mavergreen-install.XXXXXX")" || die "could not create a temporary directory"
  trap 'rm -rf "$tmp"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  plan=""
  triples="node24:nodejs-24:nodejs fd:fd:fd rg:rg:rg computer-use-macosx:computer-use-macosx:computer-use-macosx"
  [ "$mode" = archive ] || triples="$triples pi:pi:pi"
  for triple in $triples; do
    short="${triple%%:*}"; rest="${triple#*:}"; repo="${rest%%:*}"; prefix="${rest#*:}"
    pick "$repo" "^$prefix-[0-9][0-9A-Za-z.+-]*\\.pkg\$" "$prefix-<version>.pkg" > "$tmp/pick"
    read -r want asset < "$tmp/pick"
    ver="${asset#"$prefix"-}"; ver="${ver%.pkg}"
    plist="$root/usr/local/mavergreen/$short/mavergreen.plist"
    have=""
    if [ -f "$plist" ]; then
      have="$(/usr/libexec/PlistBuddy -c 'Print :version' "$plist" 2>/dev/null || :)"
    fi
    if [ "$have" = "$ver" ]; then
      note "$short $ver is already installed"
      continue
    fi
    fetch "$repo" "$asset" "$want"
    plan="$plan $asset"
  done

  sa=""
  if [ "$mode" = archive ]; then
    pick pi '^pi-[0-9][0-9A-Za-z.+-]*-macos-x86_64\.tar\.gz$' "pi-<version>-macos-x86_64.tar.gz" > "$tmp/pick"
    read -r want asset < "$tmp/pick"
    ver="${asset#pi-}"; ver="${ver%-macos-x86_64.tar.gz}"
    dir="pi-$ver"
    if [ "$(readlink "$share/current" 2>/dev/null || :)" = "$dir" ] && [ -x "$share/$dir/bin/pi" ]; then
      note "pi $ver is already installed in $share"
    else
      fetch pi "$asset" "$want"
      sa="$asset"
    fi
  fi

  # spec: packaging/preinstall-hook.sh refuses Pi installed by hand into node24; saying so here,
  #       before anything is installed, leaves nothing half done
  hand="$root/usr/local/mavergreen/node24/lib/node_modules/@earendil-works/pi-coding-agent"
  case " $plan $sa " in
    *" pi-"*)
      if [ -e "$hand" ] || [ -L "$hand" ]; then
        note "Pi is installed by hand into Node.js 24, and its pi command would clash with this one."
        note "Remove it and relink Node.js 24, then run this again:"
        note "  sudo /usr/local/mavergreen/node24/bin/npm -g uninstall @earendil-works/pi-coding-agent"
        note "  sudo mavergreen unlink node24 && sudo mavergreen link node24"
        die "Pi installed by hand into Node.js 24 is in the way"
      fi
      ;;
  esac

  if [ -n "$plan" ]; then
    # platform: sudo -v wants a tty even when every command needs no password (verifypw=all),
    #       so a passwordless or recently-validated sudo is asked first, non-interactively
    if ! sudo -n true 2>/dev/null; then
      note "installing needs an administrator's password"
      sudo -v || die "could not get administrator rights"
    fi
    for asset in $plan; do
      note "installing $asset"
      sudo /usr/sbin/installer -pkg "$tmp/$asset" -target / || die "installer failed on $asset"
    done
  fi

  if [ "$mode" = pkg ]; then
    [ -n "$plan" ] || note "everything is up to date"
    note "done. Open a new Terminal window, then run pi."
    return 0
  fi

  if [ -n "$sa" ]; then
    mkdir -p "$share" "$(dirname "$link")" || die "could not create $share"
    x="$(mktemp -d "$share/.install.XXXXXX")" || die "could not create a temporary directory in $share"
    # shellcheck disable=SC2064
    trap "rm -rf '$tmp' '$x'" EXIT
    tar -xzf "$tmp/$sa" -C "$x" || die "could not unpack $sa"
    [ -x "$x/$dir/bin/pi" ] || die "$sa holds no $dir/bin/pi"
    rm -rf "${share:?}/$dir"
    mv "$x/$dir" "$share/$dir"
    ln -s "$dir" "$x/current"
    # platform: 10.9's mv has neither -T nor -h, so perl's rename(2) swaps the link in one step
    perl -e 'rename($ARGV[0], $ARGV[1]) or die "$!\n"' "$x/current" "$share/current" \
      || die "could not point $share/current at $dir"
    for old in "$share"/pi-*; do
      [ "$old" = "$share/$dir" ] || rm -rf "$old"
    done
    note "installed pi $ver in $share/$dir"
  fi
  if [ -L "$link" ] || [ ! -e "$link" ]; then
    ln -s "$share/current/bin/pi" "$tmp/link"
    perl -e 'rename($ARGV[0], $ARGV[1]) or die "$!\n"' "$tmp/link" "$link" || die "could not link $link"
  else
    note "$link is not a link this installer made, so it is left alone; run $share/current/bin/pi"
  fi
  case ":$PATH:" in
    *":$HOME/.local/bin:"*) note "done. Run pi." ;;
    *) note "done. Add ~/.local/bin to your PATH, or run $link." ;;
  esac
}

main "$@"
