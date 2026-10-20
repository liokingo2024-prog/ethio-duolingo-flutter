#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
PROJECT_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
VERSION=$(tr -d '[:space:]' < "$PROJECT_ROOT/.flutter-version")
TOOLS_DIR="$PROJECT_ROOT/.tools"
SDK_DIR="$TOOLS_DIR/flutter"
ARCHIVE="$TOOLS_DIR/flutter_linux_${VERSION}-stable.tar.xz"
URL="https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${VERSION}-stable.tar.xz"

if [ -x "$SDK_DIR/bin/flutter" ]; then
  exec "$SCRIPT_DIR/flutter" --version
fi

command -v curl >/dev/null 2>&1 || { printf '%s\n' 'curl is required' >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { printf '%s\n' 'tar is required' >&2; exit 1; }
command -v xz >/dev/null 2>&1 || { printf '%s\n' 'xz is required' >&2; exit 1; }

mkdir -p "$TOOLS_DIR"
curl --fail --location --retry 3 --output "$ARCHIVE" "$URL"
tar -xf "$ARCHIVE" --directory "$TOOLS_DIR"
rm -f "$ARCHIVE"

"$SCRIPT_DIR/flutter" config --no-analytics
"$SCRIPT_DIR/flutter" --version
