# Google Antigravity CLI

This directory sets up `agy`, Google's terminal coding agent. It does not install the Antigravity desktop app or IDE. Repo-specific rules, skills, and other tooling are not wired up yet.

## Install

From the repository root on macOS or Linux:

```sh
./antigravity/install.sh
```

The script reuses `agy` if it's already on `PATH` or in `~/.local/bin`. Otherwise it uses [Google's official installer](https://antigravity.google/cli/install.sh) to install it in `~/.local/bin` without `sudo`. The Google installer may configure your shell's `PATH`; open a new terminal afterward. If `agy` still isn't found, add `~/.local/bin` to your shell's `PATH`.

In a project directory, run `agy --version` to check the installation, then run `agy` and follow the Google sign-in prompts. Over SSH, the CLI can print an authorization URL to open in your local browser.

See the [official CLI documentation](https://antigravity.google/docs/cli/overview/) for supported platforms and usage.
