#!/bin/sh

TARGET=ios,iossimulator,macos
OUTPUT=IPtProxy.xcframework
MIN_ANDROID_API_LEVEL=24

if [ "$1" = "android" ]; then
  # excludes 32bit x86 architecture, add it if needed with android/386
  TARGET=android/arm64,android/arm,android/amd64
  OUTPUT=IPtProxy.aar
  MIN_NDK_VERSION=30

  NDK_SOURCE_PROPERTIES="$ANDROID_NDK_HOME/source.properties"

  if [ ! -f "$NDK_SOURCE_PROPERTIES" ]; then
    echo "--- Android NDK not found or too old."
    exit 1
  fi

  NDK_VERSION=$(grep "Pkg.Revision" "$NDK_SOURCE_PROPERTIES" | cut -d' ' -f3)

  NDK_MAJOR_VERSION=${NDK_VERSION%%.*}

  if [ "$NDK_MAJOR_VERSION" -lt "$MIN_NDK_VERSION" ]; then
    echo "--- Android NDK version $NDK_VERSION too old. Use at least version $MIN_NDK_VERSION."
    exit 1
  fi
fi

cd "$(dirname "$0")" || exit 1

if [ -e $OUTPUT ]; then
    echo "--- No build necessary, $OUTPUT already exists."
    exit
fi

# Install dependencies. Go itself is a prerequisite.
printf '\n--- Golang 1.26 or up needs to be installed! Try "brew install go" on MacOS or "snap install go --classic" on Linux if we fail further down!'

# Fetch DNSTT submodule.
printf '\n\n--- Fetching transport dependencies...\n'
if test -e ".git"; then
    # There's a .git directory - we must be in the development pod.
    git submodule update --init --recursive
    cd dnstt ||exit 1
    git reset --hard
    git clean -fdx
    cd ..
else
    # No .git directory - That's a normal install.
    git clone --depth 1 --branch "f1b9b97a" https://github.com/tladesignz/dnstt.git
fi

TEMPDIR="/tmp/ipt"
rm -rf "$TEMPDIR" && mkdir "$TEMPDIR"

# Prepare build environment
printf '\n\n--- Prepare build environment at %s...\n' "$TEMPDIR"
CURRENT=$PWD
cp -a IPtProxy.go "$TEMPDIR/"
cp -a dnstt "$TEMPDIR/"

# Compile framework.
printf '\n\n--- Compile %s...\n' "$OUTPUT"
export GOPRIVATE=gitlab.torproject.org
cd "$TEMPDIR/IPtProxy.go" || exit 1
go run golang.org/x/mobile/cmd/gomobile@latest init

if [ "$1" = "android" ]; then
  go run golang.org/x/mobile/cmd/gomobile@latest bind -target=$TARGET -ldflags="-s -w -checklinkname=0" -o "$CURRENT/$OUTPUT" -androidapi=$MIN_ANDROID_API_LEVEL -v -tags=netcgo -trimpath
else
  # Don't strip debug symbols for Apple builds. App Store Connect likes to have them.
  MACOSX_DEPLOYMENT_TARGET=12.0 go run golang.org/x/mobile/cmd/gomobile@latest bind -target=$TARGET -ldflags="-checklinkname=0" -o "$CURRENT/$OUTPUT" -iosversion=15.0 -v -tags=netcgo -trimpath

  zip -r -y -9 "$CURRENT/$OUTPUT.zip" "$CURRENT/$OUTPUT"
  shasum -a 256 "$CURRENT/$OUTPUT.zip"
fi

### Note:
# $ go tool link -h
#  -s	disable symbol table
#  -w	disable DWARF generation (not doing that on Apple platforms anymore, since App Store Connect started to complain about it.
#
# -> Saves > 50% of file size on all targets!
# See https://github.com/guardianproject/orbot/pull/1061

rm -rf "$TEMPDIR"

printf '\n\n--- Done.\n\n'
