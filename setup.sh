#!/bin/bash

# Set up a new Debian/Ubuntu machine: install the build dependencies, then
# build Double Commander (qt5) with its components and plugins.
#
#   ./setup.sh               install dependencies and build
#   ./setup.sh --deps-only   only install dependencies
#   ./setup.sh --build-only  only build (dependencies already installed)
#
# Run it as your normal user; it calls sudo when it needs to.

set -euo pipefail

# Minimum version required by doc/INSTALL.txt, and the release that is built
# from source when the distribution's package is older than that
LAZARUS_MIN=4.0
LAZARUS_TAG=lazarus_4_4
LAZARUS_GIT=https://gitlab.com/freepascal.org/lazarus/lazarus.git
TOOLS_DIR=${XDG_DATA_HOME:-$HOME/.local/share}/doublecmd-build
LAZARUS_DIR=$TOOLS_DIR/$LAZARUS_TAG

say() { printf '\n==> %s\n' "$*"; }
die() { printf 'setup.sh: %s\n' "$*" >&2; exit 1; }

as_root()
{
  if [ "$(id -u)" -eq 0 ]; then "$@"; else sudo "$@"; fi
}

apt_install()
{
  as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "$@"
}

# True if the Lazarus offered by apt is new enough
packaged_lazarus_ok()
{
  local version
  version=$(LC_ALL=C apt-cache policy lcl-qt5 | awk '/Candidate:/ {print $2}')
  [ -n "$version" ] && [ "$version" != "(none)" ] &&
    dpkg --compare-versions "$version" ge "$LAZARUS_MIN"
}

# Build lazbuild and the matching Qt5 bindings (libQt5Pas) from source
install_lazarus_from_source()
{
  apt_install make g++ qtbase5-dev libqt5x11extras5-dev

  if [ ! -x "$LAZARUS_DIR/lazbuild" ]; then
    say "Building Lazarus ($LAZARUS_TAG) in $LAZARUS_DIR"
    # No lazbuild means an earlier attempt was interrupted: start over
    rm -rf "$LAZARUS_DIR"
    mkdir -p "$TOOLS_DIR"
    git clone --depth 1 --branch "$LAZARUS_TAG" "$LAZARUS_GIT" "$LAZARUS_DIR"
    make -C "$LAZARUS_DIR" lazbuild
  fi

  # build.sh calls plain "lazbuild", which would not find its own Lazarus
  # directory; the separate config path leaves any ~/.lazarus untouched
  mkdir -p "$TOOLS_DIR/bin"
  cat > "$TOOLS_DIR/bin/lazbuild" <<EOF
#!/bin/sh
exec "$LAZARUS_DIR/lazbuild" --lazarusdir="$LAZARUS_DIR" --primary-config-path="$TOOLS_DIR/config" "\$@"
EOF
  chmod +x "$TOOLS_DIR/bin/lazbuild"

  say "Building libQt5Pas"
  (
    cd "$LAZARUS_DIR/lcl/interfaces/qt5/cbindings"
    qmake -qt=qt5
    make -j"$(nproc)"
    # Not "make install": that writes to /usr/lib, which belongs to apt
    as_root install -d /usr/local/lib
    as_root cp -P libQt5Pas.so* /usr/local/lib/
  )
  as_root ldconfig
}

install_deps()
{
  command -v apt-get >/dev/null ||
    die "only Debian/Ubuntu (apt) is supported; see doc/INSTALL.txt for a manual build"
  if [ "$(id -u)" -ne 0 ]; then
    command -v sudo >/dev/null || die "sudo is needed to install packages"
  fi

  say "Installing dependencies"
  as_root apt-get update
  # gcc provides the C runtime objects that fpc links against
  apt_install ca-certificates git binutils gcc fpc libdbus-1-dev

  if packaged_lazarus_ok; then
    apt_install lazarus-src lcl-units lcl-utils lcl-qt5 libqt5pas-dev
  else
    say "Packaged Lazarus is older than $LAZARUS_MIN, building it from source"
    install_lazarus_from_source
  fi
}

build()
{
  # Prefer the Lazarus built by this script, if there is one
  if [ -x "$TOOLS_DIR/bin/lazbuild" ]; then
    export PATH="$TOOLS_DIR/bin:$PATH"
  fi
  command -v lazbuild >/dev/null || die "lazbuild not found; run without --build-only"

  say "Building Double Commander with $(command -v lazbuild)"
  ./build.sh release qt5
  [ -x doublecmd ] || die "the build finished but did not produce ./doublecmd"

  say "Done. Start it with: $PWD/doublecmd"
}

cd "$(dirname "$(readlink -f "$0")")"

case "${1:-}" in
  "")           install_deps; build ;;
  --deps-only)  install_deps ;;
  --build-only) build ;;
  -h|--help)    sed -n '3,10s/^# \{0,1\}//p' "$0" ;;
  *)            die "unknown option: $1 (try --help)" ;;
esac
