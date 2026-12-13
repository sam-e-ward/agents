#!/usr/bin/env bash
set -euo pipefail

INSTALLER_URL="https://antigravity.google/cli/install.sh"
LOCAL_AGY="$HOME/.local/bin/agy"

if agy_bin=$(command -v agy); then
  printf 'Antigravity CLI is already on PATH: %s\n' "$agy_bin"
else
  agy_bin="$LOCAL_AGY"
  if [ -f "$agy_bin" ] && [ -x "$agy_bin" ]; then
    printf 'Antigravity CLI is already installed: %s\n' "$agy_bin"
  else
    if [ -e "$agy_bin" ] || [ -L "$agy_bin" ]; then
      printf 'Error: %s exists but is not an executable file. Move it aside before retrying.\n' "$agy_bin" >&2
      exit 1
    fi
    if ! command -v curl >/dev/null 2>&1; then
      echo 'Error: curl is required to download the Antigravity CLI installer.' >&2
      exit 1
    fi

    echo 'Installing Antigravity CLI with the official Google installer...'
    installer=$(mktemp)
    trap 'rm -f "$installer"' EXIT
    curl -fsSL --proto '=https' --proto-redir '=https' "$INSTALLER_URL" -o "$installer"
    bash "$installer"

    if [ ! -f "$agy_bin" ] || [ ! -x "$agy_bin" ]; then
      printf 'Error: the installer did not leave an executable at %s.\n' "$agy_bin" >&2
      exit 1
    fi
  fi
fi

"$agy_bin" --version

if ! command -v agy >/dev/null 2>&1; then
  echo 'If agy is not on PATH in your next terminal, add ~/.local/bin to PATH.'
  printf '%s\n' 'For Bash or Zsh: export PATH="$HOME/.local/bin:$PATH"'
fi

echo 'Run agy in a project directory to get started and sign in with Google.'
