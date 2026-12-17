# Google Antigravity CLI

This directory sets up `agy`, Google's terminal coding agent, along with global rules, skills, and lifecycle hooks mirrored from [`../pi`](../pi). It does not install the Antigravity desktop app or IDE.

## Install

From the repository root on macOS or Linux:

```sh
./antigravity/install.sh
```

The script:
1. Reuses `agy` if it is already on `PATH` or in `~/.local/bin`, otherwise installs it via [Google's official installer](https://antigravity.google/cli/install.sh).
2. Symlinks `~/.gemini/config/plugins/personal` → `./antigravity/plugin`.
3. Registers `../pi/skills` in `~/.gemini/config/skills.json` (preserving any existing entries).

In a project directory, run `agy --version` to check the installation, then run `agy` and follow the Google sign-in prompts. Over SSH, the CLI can print an authorization URL to open in your local browser.

## What Is Wired Up

- **Rules** (`plugin/rules/AGENTS.md`): Symlinked directly to `../pi/AGENTS.md`.
- **Antigravity-Native Skills** (`plugin/skills/`): Bundled in the `personal` plugin for skills that need `agy`-specific tool workflows (reusing `../pi/skills/*/scout.mjs` and `redlib.mjs` via symlinks so `../pi` stays untouched):
  - `web-research`, `prior-art`, `product-research` — use built-in `search_web`, `read_url_content` / `summarize`, and `/browser` instead of `native-web-search` and `web-browser`, while retaining `scout.mjs` / `redlib.mjs` for structured community vote/comment signals.
  - `summarize` — wraps `uvx markitdown` (`to-markdown.mjs`) and delegates long-doc summarization to `agy` subagents (`flash`/`flash_lite`) instead of shelling out to `pi`.
- **Shared Skills** (`~/.gemini/config/skills.json`): Points directly at `../pi/skills`, excluding skills that duplicate built-in `agy` tools, are overridden in `plugin/skills/`, or depend on `pi`-only TypeScript extensions:
  - Excluded as redundant: `web-browser` (use built-in `/browser`), `native-web-search` (use built-in `search_web`).
  - Excluded as overridden by `plugin/skills/`: `web-research`, `prior-art`, `product-research`, `summarize`.
  - Excluded as `pi`-extension-dependent: `victoria-metrics`, `opensearch` (require porting their custom tools to MCP servers).
- **Lifecycle Hooks** (`plugin/hooks.json`, requiring Node.js on `PATH`):
  - `command-guard` (`PreToolUse` on `run_command`): Enforces regex block rules from `../pi/pi-extensions/command-guard.json` (symlinked into `plugin/hooks/command-guard.json`).
  - `uv-guard` (`PreToolUse` on `run_command`): Blocks `pip`, `pip3`, `poetry`, `python -m pip`, `python -m venv`, and `python -m py_compile`, redirecting to `uv`.
  - `branch-context` (`SessionStart`): Injects current git branch, commits ahead of `main`/`master`, diff stat, and uncommitted status when not on a clean trunk branch.
  - `notify` (`Stop`): Sends an OSC 777 desktop notification via `/dev/tty` when the agent finishes and is waiting for input.

## Intentionally Not Duplicated

- `current-date` — `agy` injects current local time metadata automatically.
- `loop` — covered by built-in `/goal`.
- `subagent` — covered by built-in subagents, `/agents`, and `run_workflow`.
- `todos` — covered by built-in `update_steps`.
- `auto-commit` — omitted because `agy` hooks cannot prompt interactively for amend vs. new commit.
- TUI extensions (`response-browser`, `prompt-editor`, `context`, `session-breakdown`, `resume-from-search`, `files`, `pi-theme`, `update-working-dir`) — `agy` has no TUI/keybinding extension API (use built-in `/usage`, `agy conversations`, and `statusLine` in `~/.gemini/antigravity-cli/settings.json`).

See the [official CLI documentation](https://antigravity.google/docs/cli/overview/) for supported platforms and usage.
