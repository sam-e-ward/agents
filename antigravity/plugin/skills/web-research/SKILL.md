---
name: web-research
description: "In-depth web research for up-to-date, well-sourced answers on any topic. Use when a question needs current information, multiple corroborating sources, or verification beyond a quick search — comparing products, checking recent events/releases, 'what do people actually think/recommend', or any claim that should be traced to real sources. Filters out SEO-slop content-farm pages and biases toward sources with genuine community traction. Standalone — does not depend on the prior-art skill, and works for non-engineering topics too."
---

# Web Research

A deeper investigation than a single `search_web` call: multiple query angles,
explicit filtering of low-trust content, active checking for community
corroboration, and a sourced report at the end — for *any* topic, not just
software engineering (see `prior-art` for that, which has its own SO/SE tooling
and stays separate from this skill).

## Tools this skill composes

- **`search_web` (built-in)** — broad recon and domain-scoped searches (takes
  `query` and optional `domain`, e.g. `domain: "lobste.rs"`). Works inside the
  default terminal sandbox with no API keys.
  - **Caveat:** `search_web` returns a synthesized summary with Vertex AI
    grounding redirect URLs (`vertexaisearch.cloud.google.com/grounding-api-redirect/...`),
    not raw result lists or canonical URLs. Use natural-language queries rather
    than keyword soups, and verify primary pages / canonical URLs before citing
    them as primary sources.
- **`read_url_content` (built-in, when enabled) or `../summarize/to-markdown.mjs`**
  — read primary pages verbatim to verify claims, publish dates, and exact
  canonical URLs (`uvx markitdown <url>` via `to-markdown.mjs` requires
  unsandboxed execution for outbound network access).
- **`/browser` (built-in user slash command)** — when a page is JS-rendered,
  requires interaction, or needs visual/in-page verification that `search_web`
  and `markitdown` cannot read, ask the user to invoke `/browser` (it is
  user-invoked in `agy` CLI).
- **`scout.mjs`** (in this skill directory) — domain-agnostic community-signal
  lookups returning direct canonical URLs and numeric vote/comment signals.
  Makes outbound HTTP calls (requires unsandboxed execution).
- **`redlib.mjs`** (in this skill directory) — best-effort Reddit access via
  third-party Redlib front-ends; used automatically by `scout.mjs` as a fallback.
  Run `node redlib.mjs probe` to see currently reachable instances.

## Source tiers

**Tier A — Primary/official.** The original document itself: official docs/
changelogs, company press releases, government/regulatory data, standards
specs, academic papers/preprints, source repos. Trusted on authority of origin
— always prefer this over someone's summary of it.

**Tier B — Community-vetted, with a numeric signal.** Queryable via
`scout.mjs` (no auth needed):

| Source | Command | Notes |
|---|---|---|
| Hacker News | `node scout.mjs search "<topic>" --sources hn` | Algolia API; only topics submitted there |
| Stack Exchange network | `node scout.mjs search "<topic>" --se-site <site1,site2>` | Not just `stackoverflow` — pick the SE site matching the topic domain (table below). Public API, subject to quota/rate limits. |
| lobste.rs | `node scout.mjs lobsters <shortid>` | No search API — find the story via `search_web` with `domain: "lobste.rs"`, then pull comments/scores directly |
| Reddit | `node scout.mjs search "<topic>" --sources reddit` | **Best-effort.** Direct JSON can 403; Redlib fallback can also be down/challenged. Check `errors` in `--json` output; never equate failure with no discussion. |
| Bluesky | `node scout.mjs search "<topic>" --bluesky` | **Best-effort**, same IP-blocking caveat as Reddit. Lower-trust signal anyway (likes/reposts, not a real vote) — use only as a minor corroborating data point. |

### Reddit access: the Redlib fallback chain

Reddit often blocks automated requests from datacenter IPs; reader proxies
and third-party mirrors can be blocked too. Redlib instances may serve Reddit
content as parseable HTML, but their availability, freshness and markup are
outside our control. `scout.mjs` handles this automatically; for direct control:

```bash
node redlib.mjs probe                                        # list working instances
node redlib.mjs search "<topic>" [--subreddit <s>] [--limit N] [--json]
node redlib.mjs comments <post_id> --subreddit <s> [--limit N] [--json]
```

Resolution order (what `scout.mjs` does under the hood):

1. Direct `reddit.com` JSON API — often 403 from automated clients.
2. Fetch the Redlib instance list (github raw JSON) and probe each in
   parallel, rejecting 403s and JS challenge pages (Anubis, Cloudflare). The
   list itself may be unreachable or contain no usable instances.
3. Use the first working instance for the search/comment request.

Check status with `node redlib.mjs probe` (reachable home pages only; a
specific search or thread can still fail).

If every instance is blocked or challenged, the request fails — do **not**
treat that as "no community discussion found". Domain-scoped `search_web`
(`domain: "reddit.com"`) may surface discussion summaries, but does not prove
exact vote counts or full thread contents. Prefer independent HN/SE sources or
clearly mark Reddit as unavailable. Do not bypass challenges.

Common SE sites by topic (pick 1–2 relevant ones, full list at
stackexchange.com/sites):

| Topic domain | SE site |
|---|---|
| Travel | `travel.stackexchange.com` |
| Personal finance | `money.stackexchange.com` |
| Parenting | `parenting.stackexchange.com` |
| Academia/research | `academia.stackexchange.com` |
| Health/fitness (non-medical-advice) | `health.stackexchange.com`, `fitness.stackexchange.com` |
| History | `history.stackexchange.com` |
| Politics/policy | `politics.stackexchange.com` |
| Skepticism/fact-checking claims | `skeptics.stackexchange.com` |
| Cooking | `cooking.stackexchange.com` |
| DIY/home | `diy.stackexchange.com` |
| Law | `law.stackexchange.com` |
| Software/programming | leave to the `prior-art` skill instead |

**Special case — Wikipedia.** Fast for a factual baseline and for finding
citations, but never cite Wikipedia itself as the source — follow through to
what it cites.

**Tier C — Reputable editorial, no vote signal.** Established journalism (wire
services, major mastheads), recognized trade/industry press, named experts/
authors with a track record, review outlets with a transparent methodology.
Found via `search_web` (ideally `domain`-scoped). Cross-check by searching
Tier B (especially HN via `scout.mjs`) for a discussion of the specific article
— agreement or pushback in comments is valuable signal either way.

**Domain-conditional sources** — reach for these via `domain`-scoped
`search_web` (and `read_url_content` / `to-markdown.mjs` or `/browser` to
verify) when the topic matches:

| Topic | Site | Caveat |
|---|---|---|
| General life advice / how-to | `ask.metafilter.com` | Moderated, less spammy than most forums |
| Software/product launches | Product Hunt | Upvotes/comments; verify page directly if counts matter |
| B2B software comparisons | G2, Capterra | Vendor-gameable — one data point among several |
| Books / film / TV | Goodreads, IMDb | Community rating, watch for review-bombing |
| Company/product reputation, complaints | Trustpilot, BBB | Gameable both directions — corroborate, don't rely on alone |
| Academic paper / study claims | OpenReview, PubPeer | Post-publication community review |

**Avoid or heavily discount:**
- **Quora** — dominated by spam/AI-generated answers now; Tier D unless a specific answer is clearly from a verifiable expert.
- **Twitter/X** — search is largely inaccessible programmatically; skip unless the user explicitly wants social sentiment and accepts `/browser`-based inspection.
- **YouTube comments/view counts** — too easily brigaded or bought; weak signal.

**Tier D — Generic web / unvetted.** Everything else, including SEO-farm
content. Allowed only as a last resort, and must be flagged ⚠️ in the output.

## Slop filter — heuristics for dropping/flagging Tier D noise

Before using a page as a source, check for:
- Generic listicle titles ("Top 10 X in 2025", "Ultimate Guide to Y")
- No named author/organization, or a boilerplate author bio
- Heavy ad density / affiliate-link farms / "sponsored" content dominating the page
- No dates, or a suspiciously "freshness-washed" update date on otherwise generic/stale content
- Near-duplicate phrasing across multiple "independent" domains (classic programmatic content sign)
- Thin content that circles keyword-stuffed paragraphs without actually answering the specific question

When a `search_web` summary looks borderline or vague, inspect the primary page
with `read_url_content` (if enabled) or `../summarize/to-markdown.mjs` rather
than trusting the summary alone.

## Workflow

1. **Scope the question.** Note today's date and what "current" means here
   (a version number, an event date, "as of" framing).

2. **Broad recon** — 2–3 differently-phrased `search_web` queries (include at
   least one non-solution-oriented phrasing, and `domain`-scoped queries for
   obvious Tier A/C sources). Triage every source into Tier A/B/C/D as you go.
   If search fails or is unavailable, switch to independent primary/community
   APIs (`scout.mjs`); don't retry a failing endpoint indefinitely or claim no
   results.

3. **Slop filter** — drop or flag Tier D hits using the heuristics above.

4. **Community traction pass** — run `scout.mjs search` (HN + relevant SE
   site(s), Reddit/Bluesky best-effort) for the topic itself, and again for
   any specific Tier C article that's driving a conclusion. Reddit access
   auto-falls back to Redlib; for raw control use `node redlib.mjs search
   "<topic>"` / `node redlib.mjs comments <id> --subreddit <s>`. Only if Redlib
   is also down, use `search_web` with `domain: "reddit.com"` as a weak
   secondary signal and clearly note that exact votes/threads could not be
   verified directly.

5. **Primary verification** as needed: fetch the primary source directly via
   `read_url_content` (if enabled) or `../summarize/to-markdown.mjs` to check
   real publish/update dates, exact figures, and canonical URLs. If a page
   requires JS rendering or interactive browsing, ask the user to run
   `/browser`.

6. **Cross-source corroboration** — require ≥2 independent sources per claim
   in the final answer. If genuinely only one source exists (e.g. a lone
   vendor announcement), say so explicitly rather than padding with weak
   duplicates.

## Output format

```markdown
## Research: <topic>
_As of <date>_

### Findings
1. **<claim/answer>**
   - Sources: [Title](url) [Tier A], [Title](url) [Tier C]
   - Community signal: e.g. "HN 410pts/103 comments, top comments affirm" / "no community discussion found"
   - Confidence: high/medium/low — why

### Sources consulted
- Full list of URLs actually used, tiered

### Filtered out
- Notable low-trust hits excluded and why (brief — only if it shows relevant diligence)

### Open questions / unable to verify
- Anything left unresolved, and what would resolve it
```

## Rules

- Every source is a real, clickable URL — prefer verified canonical URLs over
  opaque `search_web` grounding redirect URLs whenever you can resolve or obtain
  the direct link.
- Never present a Tier D / unvetted finding as settled fact — flag it with ⚠️.
- Report disagreement honestly: if sources or community comments conflict,
  say so rather than silently picking a side.
- Prefer 2–3 well-corroborated findings over an exhaustive but shallow list.
- If community-vetted sources return nothing, say so explicitly before
  relying on Tier C/D.
- If Reddit scripted access fails, `scout.mjs` retries via Redlib. If both
  fail, report Reddit unavailable and use independent sources; never conclude
  "no community discussion found" from a failed request. Distinguish `errors`
  from empty `results` when using `--json`.
