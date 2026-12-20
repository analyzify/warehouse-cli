#!/bin/sh
# Installs the `warehouse` command line of Analyzify Data Warehouse.
#   curl -fsSL https://raw.githubusercontent.com/analyzify/warehouse-cli/main/install.sh | sh
# Options (environment): WAREHOUSE_VERSION=v2026.12.20.8 (default: the latest release),
#   WAREHOUSE_INSTALL_DIR=/usr/local/bin (default: ~/.local/bin, else /usr/local/bin).
set -eu

repo="analyzify/warehouse-cli"
os=$(uname -s | tr '[:upper:]' '[:lower:]')
arch=$(uname -m)
case "$os" in darwin|linux) ;; *) echo "warehouse: unsupported system $os (macOS and Linux only)" >&2; exit 1 ;; esac
case "$arch" in x86_64|amd64) arch=amd64 ;; arm64|aarch64) arch=arm64 ;; *) echo "warehouse: unsupported CPU $arch" >&2; exit 1 ;; esac
if [ "$os" = linux ] && [ "$arch" = arm64 ]; then echo "warehouse: Linux on arm64 is not built yet" >&2; exit 1; fi
asset="warehouse-$os-$arch"

if [ -n "${WAREHOUSE_VERSION:-}" ]; then base="https://github.com/$repo/releases/download/$WAREHOUSE_VERSION"
else base="https://github.com/$repo/releases/latest/download"; fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL "$base/$asset" -o "$tmp/$asset"
curl -fsSL "$base/SHA256SUMS" -o "$tmp/SHA256SUMS"
want=$(grep " $asset\$" "$tmp/SHA256SUMS" | awk '{print $1}')
if command -v sha256sum >/dev/null 2>&1; then got=$(sha256sum "$tmp/$asset" | awk '{print $1}')
else got=$(shasum -a 256 "$tmp/$asset" | awk '{print $1}'); fi
if [ -z "$want" ] || [ "$want" != "$got" ]; then echo "warehouse: checksum mismatch, not installed" >&2; exit 1; fi
chmod +x "$tmp/$asset"

dir="${WAREHOUSE_INSTALL_DIR:-}"
if [ -z "$dir" ]; then
  if [ -d "$HOME/.local/bin" ] || mkdir -p "$HOME/.local/bin" 2>/dev/null; then dir="$HOME/.local/bin"; else dir=/usr/local/bin; fi
fi
if [ -w "$dir" ]; then mv "$tmp/$asset" "$dir/warehouse"; else sudo mv "$tmp/$asset" "$dir/warehouse"; fi

echo "Installed: $("$dir/warehouse" version) at $dir/warehouse"
case ":$PATH:" in *":$dir:"*) ;; *) echo "Add $dir to your PATH, e.g.  export PATH=\"$dir:\$PATH\"" ;; esac
echo "Next: create a key in your app (Settings > API keys), then:  warehouse login --host <your app address>"
