---
name: seo-audit
description: >-
  Run an on-site (on-page/technical) SEO audit of a whole website with the seo-audit CLI and turn the
  findings into a prioritised, actionable report in the user's language. Use for "gör en SEO-koll", "on-page audit",
  "varför rankar vi inte", or before/after a site launch. Works on public sites (own crawler or DataForSEO)
  and on local/private copies (own crawler).
---

# seo-audit

CLI `seo-audit` (source: github.com/Totorore/seo-audit-cli-and-skill). Standard library, no browser. It produces
data; you produce judgement. Run it through the shell; never crawl by hand with curl.

## Step 1: choose the engine and crawl

```bash
# Public site, free, fast (about 400 pages/minute with --workers 4). Respects robots.txt.
seo-audit crawl https://example.com/ --out out/example --max-pages 500 --workers 4 --delay 0.1

# Local or private copy (e.g. behind WireGuard or on localhost). --alias maps the live host named in
# canonicals and the sitemap to the local one, so those checks stay meaningful.
seo-audit crawl http://127.0.0.1:4321/ --out out/example-local --alias example.com

# Public site, DataForSEO OnPage API (paid: ~0.05 USD per 100 pages; --js is 10x). Slower (minutes),
# but adds their 60+ checks, redirect chains, broken resources, on-page score. Use when the user asks for
# a "full" audit or for a second opinion; report the cost.
seo-audit dataforseo https://example.com/ --out out/example-dfs --max-pages 500
```

Outputs in `--out`: `pages.csv` (one row per URL, one column per check), `issues.csv`
(url, category, issue, severity, detail), `summary.json`, `report.md` (raw findings grouped by severity).

Run both engines on the same public site and `seo-audit compare out/a out/b` to see what one found that the
other did not.

## Step 2: read the data, not just the report

- `summary.json` → `issue_counts` gives the shape of the problem in ten lines. Start there.
- `issues.csv` → filter by category with grep/awk/python; look at the actual URLs and details.
- `pages.csv` → the Screaming Frog view. Useful columns: status, indexable, title/title_len,
  meta_description_len, h1_count, canonical_type, word_count, inlinks, in_sitemap, jsonld_types, og_*.
- Open three to five representative pages in the browser-equivalent (`curl -s URL | head`) to see what the
  numbers mean in context. A "title over 60 characters" on 400 pages is usually one template, not 400 problems.

## Step 3: write the report (in the user's language)

Structure, in this order:

1. **Sammanfattning** in five lines: site, pages crawled, engine, overall state, the one thing to fix first.
2. **Prioriterade åtgärder**, max ten, each with: what, why it matters for ranking or indexing, how many URLs,
   where in the code or CMS it likely lives (template vs content), effort (liten/medel/stor), and one example URL.
   Group template-level fixes (one change fixes hundreds of pages) above content-level ones.
3. **Vad som är bra** in a few lines, so the good parts are not broken by the fixes.
4. **Detaljer** as a compact table per category with counts, and pointers to `issues.csv` for the full lists.
5. **Kostnad** if DataForSEO was used (from `summary.json` → `cost_usd`).

Rules of judgement:
- Severity in the CSV is mechanical. Re-rank by business impact: broken pages and indexability first, then
  duplicates and missing titles/descriptions, then lengths, then nice-to-haves.
- noindex pages are often intentional (tag pages, search). Say so instead of calling them errors, but flag
  noindex pages that are in the sitemap or receive many internal links.
- Do not recommend rewriting hundreds of titles by hand; recommend the template rule that fixes them.
- Do not invent checks the tool did not run (page speed, Core Web Vitals, backlinks are out of scope
  unless the DataForSEO run included them).

## Money and etiquette

- The own crawler is free; be polite on other people's sites (`--delay 0.2`, `--workers 2`) and never crawl
  a site the user does not own or have permission to audit.
- DataForSEO costs money; `--max-pages` caps it. Report `cost_usd`. Never use `--js` without a reason.
