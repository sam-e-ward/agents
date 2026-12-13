#!/usr/bin/env node
import { execFileSync } from "node:child_process";
import fs from "node:fs";

const MAX_STAT_CHARS = 4000;
const DEFAULT_BASES = ["main", "master"];

function readStdin() {
  try {
    const raw = fs.readFileSync(0, "utf8").trim();
    return raw ? JSON.parse(raw) : {};
  } catch {
    return {};
  }
}

function git(cwd, args, { preserveLeadingSpace = false } = {}) {
  try {
    const out = execFileSync("git", args, {
      cwd,
      encoding: "utf8",
      stdio: ["ignore", "pipe", "ignore"],
      timeout: 3000,
    });
    return preserveLeadingSpace ? out.trimEnd() : out.trim();
  } catch {
    return null;
  }
}

function truncate(text, maxChars) {
  if (text.length <= maxChars) return text;
  return `${text.slice(0, maxChars)}\n... (truncated)`;
}

const input = readStdin();
const cwd = input?.cwd || input?.workspacePaths?.[0] || process.cwd();

if (git(cwd, ["rev-parse", "--is-inside-work-tree"]) !== "true") {
  process.stdout.write("{}\n");
  process.exit(0);
}

const branch = git(cwd, ["branch", "--show-current"]) || git(cwd, ["rev-parse", "--short", "HEAD"]);
if (!branch) {
  process.stdout.write("{}\n");
  process.exit(0);
}

const status = git(cwd, ["status", "--short"], { preserveLeadingSpace: true }) || "";
const isTrunk = DEFAULT_BASES.includes(branch);

let base = null;
if (!isTrunk) {
  for (const candidate of DEFAULT_BASES) {
    if (git(cwd, ["rev-parse", "--verify", "--quiet", candidate]) !== null) {
      base = candidate;
      break;
    }
  }
}

const sections = [`Git branch: \`${branch}\``];

if (base) {
  const ahead = git(cwd, ["rev-list", "--count", `${base}..HEAD`]);
  const stat = git(cwd, ["diff", "--stat", `${base}...HEAD`]);
  if (ahead && ahead !== "0") {
    sections.push(`Commits ahead of \`${base}\`: ${ahead}`);
  }
  if (stat) {
    sections.push(`Diff stat vs \`${base}\`:\n\`\`\`\n${truncate(stat, MAX_STAT_CHARS)}\n\`\`\``);
  }
}

if (status) {
  sections.push(`Uncommitted changes:\n\`\`\`\n${truncate(status, MAX_STAT_CHARS)}\n\`\`\``);
}

// Skip injection when sitting on a clean trunk branch.
if (sections.length === 1) {
  process.stdout.write("{}\n");
  process.exit(0);
}

process.stdout.write(
  JSON.stringify({
    injectSteps: [
      {
        systemMessage: {
          systemMessage: sections.join("\n\n"),
        },
      },
    ],
  }) + "\n",
);
