#!/usr/bin/env node
import fs from "node:fs";
import path from "node:path";

function readStdin() {
  try {
    const raw = fs.readFileSync(0, "utf8").trim();
    return raw ? JSON.parse(raw) : {};
  } catch {
    return {};
  }
}

function sendOsc777(title, body) {
  // Write directly to /dev/tty so hook stdout remains strictly valid JSON.
  const payload = `\x1b]777;notify;${title};${body}\x07`;
  try {
    const fd = fs.openSync("/dev/tty", "w");
    try {
      fs.writeSync(fd, payload);
    } finally {
      fs.closeSync(fd);
    }
  } catch {
    // Ignore when no controlling TTY is attached (e.g. headless -p mode).
  }
}

const input = readStdin();

if (input?.fullyIdle !== false && input?.terminationReason !== "USER_CANCELED") {
  const dir = input?.cwd ? path.basename(input.cwd) : "";
  const body =
    input?.terminationReason === "ERROR"
      ? `Stopped with error${dir ? ` (${dir})` : ""}`
      : `Ready for input${dir ? ` (${dir})` : ""}`;
  sendOsc777("agy", body);
}

process.stdout.write("{}\n");
