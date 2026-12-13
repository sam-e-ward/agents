#!/usr/bin/env node
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const RULES_PATH = path.join(__dirname, "command-guard.json");

function readStdin() {
  try {
    const raw = fs.readFileSync(0, "utf8").trim();
    return raw ? JSON.parse(raw) : {};
  } catch {
    return {};
  }
}

function loadRules() {
  try {
    const parsed = JSON.parse(fs.readFileSync(RULES_PATH, "utf8"));
    return Array.isArray(parsed?.rules) ? parsed.rules : [];
  } catch {
    return [];
  }
}

const input = readStdin();
const command = input?.toolCall?.args?.CommandLine;

if (typeof command === "string" && command.length > 0) {
  for (const rule of loadRules()) {
    if (!rule?.pattern) continue;
    try {
      if (new RegExp(rule.pattern).test(command)) {
        process.stdout.write(
          JSON.stringify({
            decision: "deny",
            reason: rule.reason || `Blocked by command-guard rule: ${rule.pattern}`,
          }) + "\n",
        );
        process.exit(0);
      }
    } catch {
      // Ignore malformed regex entries so one bad rule doesn't break the hook.
    }
  }
}

process.stdout.write("{}\n");
