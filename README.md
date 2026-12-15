# seo-audit: on-site SEO crawler and agent skill

Screaming Frog-style on-page audit from the shell: crawl a site, get one row per URL with every check, an
issues list with severities, and a markdown report. Two engines: a built-in crawler (free, standard library,
works on local and private sites) and DataForSEO's OnPage API (paid, public sites, 60+ checks). Built to be
delegated to an agent (Codex or Claude Code) that turns the data into a prioritised report.

```
$ seo-audit crawl https://example.com/ --out out/example --max-pages 500
crawled 421 pages
wrote out/example/pages.csv (421 rows), issues.csv (529 rows), summary.json, report.md
issues: high=0 medium=0 low=436 info=93
```

## Install

```bash
git clone https://github.com/Totorore/seo-audit-cli-and-skill.git
ln -sf "$PWD/seo-audit-cli-and-skill/bin/seo-audit" ~/.local/bin/seo-audit
ln -sfn "$PWD/seo-audit-cli-and-skill/skill/seo-audit" ~/.claude/skills/seo-audit   # Claude Code
ln -sfn "$PWD/seo-audit-cli-and-skill/skill/seo-audit" ~/.codex/skills/seo-audit    # Codex
# DataForSEO engine only: export DATAFORSEO_LOGIN=... DATAFORSEO_PASSWORD=...
```

Python 3.9+, no third-party packages, no browser.

## Commands

| Command | What |
|---|---|
| `crawl URL --out DIR` | built-in crawler. `--max-pages`, `--depth`, `--workers`, `--delay`, `--timeout`, `--sitemap auto\|none\|URL`, `--alias HOST` (treat HOST as this site, for local copies), `--no-seed-sitemap`, `--no-check-unfetched` |
| `dataforseo URL --out DIR` | DataForSEO OnPage crawl. `--max-pages`, `--js` (browser rendering, 10x price), `--crawl-delay`, `--task-id` (fetch an earlier task) |
| `compare DIR_A DIR_B` | which URL/issue combinations one engine found and the other did not |
| `report DIR` | regenerate `report.md` from the CSVs |

## What the built-in crawler checks

Per URL: status and redirect chain, content type, size, response time, crawl depth, inlinks, indexability
(status, meta robots, X-Robots-Tag, canonical), title and length, meta description and length, H1s and H2
count, canonical (self/other), lang, viewport, Open Graph, JSON-LD types, hreflang count, images and missing
alt, internal/external link counts, word count, body-text hash (exact duplicates), in sitemap, mixed content,
URL format.

Site level: robots.txt, XML sitemap (index and gzip supported), sitemap URLs not reachable by crawl (orphans),
indexable pages missing from the sitemap, internal links to broken or redirecting pages.

Issues carry a mechanical severity (high/medium/low/info) with Screaming Frog-like thresholds: title 30–60,
meta description 70–155, thin content under 200 words.

## DataForSEO engine

Posts an OnPage task (`load_resources` on, JS off unless `--js`), polls until finished, then fetches pages,
duplicate titles/descriptions, redirect chains, non-indexable pages and broken resources, and maps DataForSEO's
`checks` flags to the same issues format. Raw responses are kept in `dataforseo-raw.json`. Cost is written to
`summary.json` (`cost_usd`). Pricing (2026): 0.00015 USD per page basic, 0.00045 with resources, 0.0015 with JS.

## Output files

- `pages.csv` — one row per URL, columns listed in `PAGE_COLS` in the script.
- `issues.csv` — `url, category, issue, severity, detail`.
- `summary.json` — engine, counts, `issue_counts`, cost.
- `report.md` — findings grouped by severity with example URLs. The agent skill turns this into the real report.

## Layout

```
bin/seo-audit              the CLI
skill/seo-audit/SKILL.md   the agent skill (how to run and how to write the report)
tests/smoke.sh             crawl test against a local static site
```

## License

MIT, see LICENSE. Built by [Tore Friskopp](https://torefx.com/). The crawler respects robots.txt; only audit sites you own or have permission to audit.
