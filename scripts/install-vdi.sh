#!/usr/bin/env bash
# ============================================================================
# Zero-Root RHEL 9 VDI Installer for Neovim + ripgrep + fd
# Installs everything under ~/.local (respects HTTP_PROXY / HTTPS_PROXY).
# Usage: bash ~/.config/nvim/scripts/install-vdi.sh [--force]
# ============================================================================
set -euo pipefail

FORCE="${1:-}"
LOCAL_BIN="$HOME/.local/bin"
LOCAL_OPT="$HOME/.local/opt"
mkdir -p "$LOCAL_BIN" "$LOCAL_OPT"

ARCH="$(uname -m)"
case "$ARCH" in
  x86_64)
    NVIM_ARCH="x86_64"
    RG_TARGET="x86_64-unknown-linux-musl"
    FD_TARGET="x86_64-unknown-linux-musl"
    ;;
  aarch64|arm64)
    NVIM_ARCH="arm64"
    RG_TARGET="aarch64-unknown-linux-gnu"
    FD_TARGET="aarch64-unknown-linux-gnu"
    ;;
  *)
    echo "Unsupported architecture: $ARCH" >&2
    exit 1
    ;;
esac

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

github_latest_tag() {
  local repo="$1"
  local final_url
  final_url="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/${repo}/releases/latest")"
  basename "$final_url"
}

# 1. Install Neovim (latest stable)
if ! command -v nvim >/dev/null 2>&1 || [ "$FORCE" = "--force" ]; then
  echo "==> Installing Neovim (linux-${NVIM_ARCH})..."
  NVIM_URL="https://github.com/neovim/neovim/releases/latest/download/nvim-linux-${NVIM_ARCH}.tar.gz"
  curl -fL "$NVIM_URL" -o "$TMP_DIR/nvim.tar.gz"
  rm -rf "$LOCAL_OPT/nvim"
  mkdir -p "$LOCAL_OPT/nvim"
  tar -xzf "$TMP_DIR/nvim.tar.gz" -C "$LOCAL_OPT/nvim" --strip-components=1
  ln -sf "$LOCAL_OPT/nvim/bin/nvim" "$LOCAL_BIN/nvim"
  echo "    Installed: $("$LOCAL_BIN/nvim" --version | head -n 1)"
else
  echo "==> Neovim already installed: $(nvim --version | head -n 1)"
fi

# 2. Install ripgrep (required by Telescope live_grep)
if ! command -v rg >/dev/null 2>&1 || [ "$FORCE" = "--force" ]; then
  echo "==> Installing ripgrep..."
  RG_VER="$(github_latest_tag BurntSushi/ripgrep)"
  RG_URL="https://github.com/BurntSushi/ripgrep/releases/download/${RG_VER}/ripgrep-${RG_VER}-${RG_TARGET}.tar.gz"
  curl -fL "$RG_URL" -o "$TMP_DIR/rg.tar.gz"
  tar -xzf "$TMP_DIR/rg.tar.gz" -C "$TMP_DIR"
  cp "$TMP_DIR/ripgrep-${RG_VER}-${RG_TARGET}/rg" "$LOCAL_BIN/rg"
  chmod +x "$LOCAL_BIN/rg"
  echo "    Installed: $("$LOCAL_BIN/rg" --version | head -n 1)"
else
  echo "==> ripgrep already installed: $(rg --version | head -n 1)"
fi

# 3. Install fd (faster file finder for Telescope)
if ! command -v fd >/dev/null 2>&1 || [ "$FORCE" = "--force" ]; then
  echo "==> Installing fd..."
  FD_TAG="$(github_latest_tag sharkdp/fd)"
  FD_URL="https://github.com/sharkdp/fd/releases/download/${FD_TAG}/fd-${FD_TAG}-${FD_TARGET}.tar.gz"
  curl -fL "$FD_URL" -o "$TMP_DIR/fd.tar.gz"
  tar -xzf "$TMP_DIR/fd.tar.gz" -C "$TMP_DIR"
  cp "$TMP_DIR/fd-${FD_TAG}-${FD_TARGET}/fd" "$LOCAL_BIN/fd"
  chmod +x "$LOCAL_BIN/fd"
  echo "    Installed: $("$LOCAL_BIN/fd" --version | head -n 1)"
else
  echo "==> fd already installed: $(fd --version | head -n 1)"
fi

# 4. Ensure ~/.local/bin is in ~/.bashrc
if [ -f "$HOME/.bashrc" ] && ! grep -q '\.local/bin' "$HOME/.bashrc"; then
  echo '' >> "$HOME/.bashrc"
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$HOME/.bashrc"
  echo "==> Added ~/.local/bin to ~/.bashrc"
fi
export PATH="$LOCAL_BIN:$PATH"

# 5. Environment summary
echo ""
echo "==> Environment Check"
for cmd in nvim rg fd git curl tar unzip gcc make node npm java mvn; do
  printf "  %-6s %s\n" "$cmd" "$(command -v "$cmd" || echo 'MISSING')"
done

echo ""
echo "Done! Reload your shell (source ~/.bashrc) and run: nvim"
echo "On first launch, wait for lazy.nvim, Treesitter, and :Mason to finish installing."
