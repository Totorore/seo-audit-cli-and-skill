#!/usr/bin/env bash
# Smoke test: serve a tiny static site locally, crawl it, check that the expected issues are found.
set -euo pipefail
CLI="$(cd "$(dirname "$0")/.." && pwd)/bin/seo-audit"
PORT=$(python3 -c "import socket; s=socket.socket(); s.bind(('127.0.0.1',0)); print(s.getsockname()[1])")
T=$(mktemp -d); trap 'kill $PID 2>/dev/null; rm -rf "$T"' EXIT
mkdir -p "$T/site/sub"
cat > "$T/site/index.html" <<EOF
<!doctype html><html lang="sv"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Startsida med en lagom lång titel för testet här</title><meta name="description" content="En beskrivning som är tillräckligt lång för att passera gränsen på sjuttio tecken utan problem alls.">
<link rel="canonical" href="http://127.0.0.1:$PORT/"></head><body><h1>Hej</h1><p>ord ord ord</p>
<a href="/sub/">sub</a> <a href="/missing.html">broken</a> <img src="a.png"></body></html>
EOF
cat > "$T/site/sub/index.html" <<'EOF'
<!doctype html><html><head><title>Kort</title></head><body><h1>A</h1><h1>B</h1><p>text</p><a href="/">home</a></body></html>
EOF
mkdir -p "$T/site/orphan"
printf '<!doctype html><html lang="sv"><head><title>Orphan page with a decent title length</title></head><body><h1>Orphan</h1><p>nobody links here</p></body></html>' > "$T/site/orphan/index.html"
printf "User-agent: *\nAllow: /\nSitemap: http://127.0.0.1:$PORT/sitemap.xml\n" > "$T/site/robots.txt"
printf '<?xml version="1.0"?><urlset><url><loc>http://127.0.0.1:%s/</loc></url><url><loc>http://127.0.0.1:%s/sub/</loc></url><url><loc>http://127.0.0.1:%s/orphan/</loc></url><url><loc>http://127.0.0.1:%s/gone/</loc></url></urlset>' "$PORT" "$PORT" "$PORT" "$PORT" > "$T/site/sitemap.xml"
( cd "$T/site" && exec python3 -m http.server $PORT --bind 127.0.0.1 >/dev/null 2>&1 ) & PID=$!
for i in $(seq 1 30); do curl -s -o /dev/null http://127.0.0.1:$PORT/ && break; sleep 0.2; done
"$CLI" crawl http://127.0.0.1:$PORT/ --out "$T/out" --max-pages 50 --workers 2 >"$T/crawl.log" 2>&1 || { cat "$T/crawl.log"; exit 1; }
expect() { grep -q "$1" "$T/out/issues.csv" && echo "ok    $1" || { echo "FAIL  $1"; exit 1; }; }
expect "images,missing alt text"
expect "links,internal link to broken page"
expect "h1,multiple"
expect "title,under 30 characters"
expect "meta description,missing"
expect "canonical,missing"
expect "html,missing viewport meta"
expect "orphan page (in sitemap"
expect "in sitemap but returns 404"
expect "content,thin content"
[ "$(tail -n +2 "$T/out/pages.csv" | wc -l)" -ge 3 ] && echo "ok    pages.csv has rows (incl. HEAD-checked broken link)"
grep -q "^# On-site SEO audit" "$T/out/report.md" && echo "ok    report.md"
"$CLI" compare "$T/out" "$T/out" | grep -q "both:" && echo "ok    compare"
echo "all smoke tests passed"
