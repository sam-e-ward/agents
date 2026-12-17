#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
PI_SKILLS_DIR="$REPO_ROOT/pi/skills"
PLUGIN_SRC="$SCRIPT_DIR/plugin"

AGY_CONFIG_DIR="${AGY_CONFIG_DIR:-$HOME/.gemini/config}"
PLUGIN_DST="$AGY_CONFIG_DIR/plugins/personal"
SKILLS_JSON="$AGY_CONFIG_DIR/skills.json"

INSTALLER_URL="https://antigravity.google/cli/install.sh"
LOCAL_AGY="$HOME/.local/bin/agy"

ensure_agy() {
  if agy_bin=$(command -v agy); then
    printf 'Antigravity CLI is already on PATH: %s\n' "$agy_bin"
    return
  fi

  agy_bin="$LOCAL_AGY"
  if [ -f "$agy_bin" ] && [ -x "$agy_bin" ]; then
    printf 'Antigravity CLI is already installed: %s\n' "$agy_bin"
    return
  fi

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
}

link_plugin() {
  mkdir -p "$(dirname "$PLUGIN_DST")"

  if [ -L "$PLUGIN_DST" ] && [ "$(readlink "$PLUGIN_DST")" = "$PLUGIN_SRC" ]; then
    printf 'Plugin already linked: %s -> %s\n' "$PLUGIN_DST" "$PLUGIN_SRC"
    return
  fi

  if [ -e "$PLUGIN_DST" ] && [ ! -L "$PLUGIN_DST" ]; then
    backup="${PLUGIN_DST}.bak.$(date +%Y%m%d%H%M%S)"
    printf 'Backing up existing plugin path: %s -> %s\n' "$PLUGIN_DST" "$backup"
    mv "$PLUGIN_DST" "$backup"
  elif [ -L "$PLUGIN_DST" ]; then
    rm "$PLUGIN_DST"
  fi

  ln -s "$PLUGIN_SRC" "$PLUGIN_DST"
  printf 'Linked plugin: %s -> %s\n' "$PLUGIN_DST" "$PLUGIN_SRC"
}

configure_skills() {
  if [ ! -d "$PI_SKILLS_DIR" ]; then
    printf 'Warning: %s not found; skipping skills.json configuration.\n' "$PI_SKILLS_DIR" >&2
    return
  fi

  mkdir -p "$AGY_CONFIG_DIR"

  if command -v node >/dev/null 2>&1; then
    node - "$SKILLS_JSON" "$PI_SKILLS_DIR" <<'EOF'
const fs = require("node:fs");

const [skillsJsonPath, piSkillsDir] = process.argv.slice(2);
const excluded = [
  "web-browser",
  "native-web-search",
  "web-research",
  "prior-art",
  "product-research",
  "summarize",
  "victoria-metrics",
  "opensearch",
];

let config = {};
if (fs.existsSync(skillsJsonPath)) {
  try {
    const parsed = JSON.parse(fs.readFileSync(skillsJsonPath, "utf8"));
    if (parsed && typeof parsed === "object" && !Array.isArray(parsed)) {
      config = parsed;
    }
  } catch {
    const backup = `${skillsJsonPath}.bak.${Date.now()}`;
    fs.copyFileSync(skillsJsonPath, backup);
  }
}

const entries = Array.isArray(config.entries) ? config.entries : [];
const nextEntry = { path: piSkillsDir, exclude: excluded };
const idx = entries.findIndex((e) => e && e.path === piSkillsDir);
if (idx >= 0) {
  entries[idx] = nextEntry;
} else {
  entries.push(nextEntry);
}

config.entries = entries;
fs.writeFileSync(skillsJsonPath, JSON.stringify(config, null, 2) + "\n");
EOF
  else
    printf 'Warning: node not found on PATH; hook scripts require Node.js.\n' >&2
    if [ -f "$SKILLS_JSON" ]; then
      backup="${SKILLS_JSON}.bak.$(date +%Y%m%d%H%M%S)"
      cp "$SKILLS_JSON" "$backup"
    fi
    cat > "$SKILLS_JSON" <<EOF
{
  "entries": [
    {
      "path": "$PI_SKILLS_DIR",
      "exclude": [
        "web-browser",
        "native-web-search",
        "web-research",
        "prior-art",
        "product-research",
        "summarize",
        "victoria-metrics",
        "opensearch"
      ]
    }
  ]
}
EOF
  fi

  printf 'Configured skills: %s -> %s\n' "$SKILLS_JSON" "$PI_SKILLS_DIR"
}

ensure_agy
"$agy_bin" --version

link_plugin
configure_skills

if ! command -v node >/dev/null 2>&1; then
  echo 'Warning: Node.js is required at runtime for the plugin lifecycle hooks in hooks.json.' >&2
fi

if ! command -v agy >/dev/null 2>&1; then
  echo 'If agy is not on PATH in your next terminal, add ~/.local/bin to PATH.'
  printf '%s\n' 'For Bash or Zsh: export PATH="$HOME/.local/bin:$PATH"'
fi

echo 'Run agy in a project directory to get started and sign in with Google.'
