---
name: prior-art
description: "First step when approaching a new software engineering problem: search reputable, community-vetted sources (Stack Exchange, Hacker News, curated engineering blogs) for recommended solutions to the same kind of problem, checking high-vote comments/answers that affirm or contradict each recommendation. Use before designing or implementing anything non-trivial."
---

# Prior Art Scout

Before solving a software engineering problem from scratch, find how reputable sources
recommend solving it — and whether the community *agrees* with those recommendations.
The goal is a short, sourced summary of candidate approaches with a confidence signal
for each, not a full implementation plan.

## Source tiers

### Tier 1 — community-vetted (votes + comments, queryable via `scout.mjs`)

| Source | Signal |
|---|---|
| Stack Overflow (`stackoverflow`) | answer votes, accepted answers |
| Software Engineering SE (`softwareengineering`) | design/architecture Q&A, votes |
| Server Fault (`serverfault`), DBA SE (`dba`) | ops/database Q&A, votes |
| Hacker News | story points + expert comment threads (often the best critique of an article) |

### Tier 2 — reputable publications (authoritative, but no vote signal)

Search these with built-in **`search_web`** (using `domain` scoping for a single
publication or targeted natural-language queries naming the publication). Treat
as trusted authorship, but look for a matching HN/lobste.rs discussion for
community validation.

- **Official documentation** of the technology in question — always check first for the "blessed" approach
- martinfowler.com — architecture and design patterns
- thoughtworks.com/radar — adopt/trial/hold verdicts on techniques and tools
- infoq.com — practitioner articles and conference talks
- highscalability.com — systems/architecture case studies
- Engineering blogs: netflixtechblog.com, blog.cloudflare.com, stripe.com/blog, github.blog, shopify.engineering, slack.engineering, engineering.fb.com, aws.amazon.com/blogs
- Respected individuals: jvns.ca, brandur.org, newsletter.pragmaticengineer.com

### Tier 3 — community sites without direct API access from this box

- **Reddit** (r/ExperiencedDevs, r/softwarearchitecture, r/programming, r/devops, language subs) — direct API often 403s; the `web-research` skill's `scout.mjs` tries Redlib, but instances may also be blocked or challenged. Use `node ../web-research/redlib.mjs probe` to check availability; never infer absence of discussion from a failed fetch.
- **lobste.rs** — discover stories via `search_web` with `domain: "lobste.rs"`; comments for a story are available as JSON at `https://lobste.rs/s/<id>.json` (includes per-comment `score`, or query via `node ../web-research/scout.mjs lobsters <id>`).

## Workflow

Note: `search_web` runs inside the default sandbox. `scout.mjs`, `redlib.mjs`,
and `../summarize/to-markdown.mjs <url>` make outbound HTTP calls and require
unsandboxed execution (`BypassSandbox: true`).

Given a problem/topic:

1. **Query vetted sources** (run from this skill directory):
   ```bash
   node scout.mjs search "<topic>"                          # HN + stackoverflow + softwareengineering
   node scout.mjs search "<topic>" --se-site dba,serverfault
   ```
   Try 2–3 phrasings (problem-oriented, e.g. "zero downtime schema migration",
   not solution-oriented). Options: `--limit N`, `--json`.

2. **Drill into the top 2–4 hits** to extract recommendations *and* community verdicts:
   ```bash
   node scout.mjs so <question_id> --se-site stackoverflow   # answers sorted by votes
   node scout.mjs hn <story_id>                              # top-level HN comments
   ```
   In HN comments and SE answers, specifically look for:
   - high-vote/accepted answers that name a concrete approach or tool
   - comments that **contradict or caveat** the article/answer ("we tried this and…",
     "this breaks when…", "outdated since vX") — these are as valuable as endorsements
   - dates: discount advice about fast-moving tools that is more than ~3–4 years old

3. **Domain-scoped article search** for Tier 2 and Tier 3 sources using built-in
   **`search_web`**:
   - Official docs: `search_web(query: "<topic> recommended approach", domain: "<official-docs-domain>")`
   - Tier 2 publications: `search_web(query: "<topic>", domain: "martinfowler.com")` (or `infoq.com`, `highscalability.com`, `thoughtworks.com`, etc.)
   - Tier 3 discussions: `search_web(query: "<topic> r/ExperiencedDevs", domain: "reddit.com")` or `search_web(query: "<topic>", domain: "lobste.rs")`

   To read a promising article verbatim (and confirm canonical URLs/dates beyond
   `search_web`'s summary), use `read_url_content` (when enabled) or the
   **summarize** skill (`node ../summarize/to-markdown.mjs <url> --tmp`). For
   vote counts on Reddit or lobste.rs, use `../web-research/redlib.mjs` or
   `../web-research/scout.mjs lobsters <id>`. If a page requires interactive or
   JS-rendered viewing, ask the user to run `/browser`.

4. **Cross-validate**: for any Tier 2 article that drives a recommendation, search HN for a
   discussion of it (`node scout.mjs search "<article title>"`) and check whether top comments
   affirm or dispute it.

5. **Fallback — generic web search** (allowed, but always caveated): if the tiers above
   don't cover the topic, call `search_web` without domain scoping. If search is unavailable,
   report the limitation and use independent HN/SE APIs or primary docs instead. Anything
   sourced from generic search **must** be labelled as unvetted in your output (see below).

## Output format

Produce a short report:

```markdown
## Prior art: <topic>

### Recommended approaches
1. **<approach>** — <one-line summary>
   - Sources: <links>
   - Community signal: e.g. "accepted SO answer, score 412" / "HN 350pts, top comments affirm"
   - Caveats raised: <dissenting high-vote comments, age warnings, "it depends" conditions>
2. ...

### Unvetted findings (generic web search — treat with caution)
- <finding> — <link> ⚠️ not from the vetted source list; no community validation found
```

## Rules

- **Never present an unvetted finding as a recommendation.** Anything not reliably learned
  from the Tier 1/2/3 list gets an explicit ⚠️ caveat and its URL.
- Always cite full, clickable URLs so the user can verify (prefer direct
  canonical URLs over `search_web` grounding redirect links where resolvable).
- Report disagreement honestly — if high-vote comments dispute an article, say so rather
  than picking a side silently.
- Prefer 2–3 well-sourced candidate approaches over an exhaustive list.
- If vetted sources return nothing, say so explicitly before falling back.
