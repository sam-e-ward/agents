---
name: summarize
description: "Convert a local document (PDF/DOCX/PPTX/HTML/etc.) or URL into Markdown using `uvx markitdown`, and optionally summarize it with an Antigravity subagent."
---

# Summarize & Convert to Markdown

Turn documents and web pages (PDFs, Word docs, PowerPoints, HTML pages, URLs,
etc.) into **Markdown** so they can be inspected, quoted, or summarized cleanly.

## When to use

- Convert local binary/office docs (PDF/DOCX/PPTX/XLSX) into Markdown for
  analysis.
- Pull down a web page as clean Markdown when `read_url_content` is not
  available or you want a saved copy on disk.
- Summarize a long document without polluting the main conversation context.

Note: Converting local files works inside the default sandbox. Fetching remote
URLs with `uvx markitdown <url>` makes outbound HTTP calls and requires
unsandboxed execution (`BypassSandbox: true`).

## Quick usage

Run from **this skill folder** (or pass the full path to `to-markdown.mjs`):

### Convert to Markdown (stdout)

```bash
uvx markitdown <url-or-path>
```

### Convert to a temp Markdown file (prints the path)

```bash
node to-markdown.mjs <url-or-path> --tmp
```

### Convert to a specific output path

```bash
node to-markdown.mjs <url-or-path> --out /tmp/doc.md
```

## Summarizing in Antigravity

- **Short/medium documents:** Convert with `node to-markdown.mjs <url-or-path> --tmp`,
  read the saved `.md` file with `read_file`, and summarize directly.
- **Long documents (keep main context clean):**
  1. Convert and save to a temp file:
     ```bash
     node to-markdown.mjs <url-or-path> --tmp
     ```
  2. Delegate summarization via `invoke_subagent` with `TypeName: "research"`
     and `Model: "flash"` (or `"flash_lite"` for straightforward extraction).
  3. Pass the temp `.md` file path plus clear extraction instructions (audience,
     purpose, and what to extract — e.g., executive summary, 8–15 key
     facts/decisions/constraints preserving numbers and names, and open
     questions/missing info).
  4. Mention the saved temp `.md` path in your reply if the user or follow-up
     work may need to inspect the full converted text.
