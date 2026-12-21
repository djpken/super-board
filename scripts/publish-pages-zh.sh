#!/usr/bin/env bash
# 從儲存庫根目錄執行 bash scripts/publish-pages-zh.sh，重新產生並發布繁中網站。
# 需要 Git、Python 3、GNU sed、已登入的 GitHub CLI，以及 origin 的推送權限。
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
site="$tmp/site"
mkdir -p "$site"/assets "$site"/skill-map "$site"/onboarding "$site"/impeccable "$site"/pstack "$site"/mattpocock "$site"/security-audit "$site"/sdlc-template "$site"/writing-standard
cp diagrams/assets/*.png "$site"/assets/
cp diagrams/visual/skill-map.html "$site"/skill-map/index.html
cp -R diagrams/visual/examples "$site"/skill-map/examples
cp scripts/zh-TW/previews/*.png "$site"/skill-map/examples/
cp diagrams/onboarding/index.html "$site"/onboarding/index.html
cp diagrams/impeccable/index.html "$site"/impeccable/index.html
cp diagrams/pstack/index.html "$site"/pstack/index.html
cp diagrams/mattpocock/index.html "$site"/mattpocock/index.html
cp diagrams/security-audit/index.html "$site"/security-audit/index.html
cp diagrams/sdlc-template/index.html "$site"/sdlc-template/index.html
cp diagrams/writing-standard/reference.html "$site"/writing-standard/index.html
python3 scripts/zh-TW/localize.py "$site"
python3 diagrams/_shared/stamp_version.py "$site" "$(cat VERSION)"
touch "$site"/.nojekyll

find "$site" -name '*.html' -exec sed -i \
  -e 's|EricTechPro/super-board|djpken/super-board|g' \
  -e 's|erictechpro.github.io/super-board|djpken.github.io/super-board|g' {} +
mkdir -p "$site"/docs/assets
cp docs/assets/{logo.svg,skill-map.png} "$site"/docs/assets/
cat > "$site"/index.html <<'HTML'
<!doctype html>
<html lang="zh-Hant-TW">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>super-board 台灣繁體中文版 · 安裝與使用指南</title>
<link rel="icon" href="docs/assets/logo.svg">
<style>
  body{max-width:940px;margin:auto;padding:0 5vw 4rem;color:#172838;background:#fcfcfa;font:17px/1.8 system-ui,sans-serif}
  nav{display:flex;gap:1rem;flex-wrap:wrap;padding:1rem 0;border-bottom:1px solid #cad8d8;margin-bottom:3rem}
  nav strong{margin-right:auto}a{color:#006963;text-underline-offset:3px}
  h1,h2,h3{line-height:1.35}h1{font-size:2.8rem;margin:.4em 0}
  h2{margin-top:2em;padding-top:1em;border-top:1px solid #cad8d8}
  pre,code{font-size:.9em}code{overflow-wrap:anywhere;background:#eaf1ef;padding:.15em .3em;border-radius:4px}
  pre{background:#152c36;color:#edfffa;padding:1rem;overflow:auto;border-radius:10px}
  pre code{background:none}table{display:block;overflow:auto;border-collapse:collapse}
  th,td{text-align:left;padding:.6rem;border:1px solid #cad8d8}th{background:#eaf1ef}
  img{max-width:100%;height:auto}.anchor{display:none}
</style>
<body>
<nav><strong>super-board · 繁體中文版</strong><a href="#quick-start">快速開始</a>
<a href="skill-map/">技能地圖</a><a href="onboarding/">設定模擬器</a>
<a href="https://github.com/djpken/super-board">GitHub</a></nav>
<main>
HTML
gh api -X POST markdown/raw -H 'Content-Type: text/x-markdown' --input README.md > "$tmp/guide.html"
sed -E \
  -e 's|id="user-content-|id="|g' \
  -e 's@href="(docs/|skills/|hooks/|scripts/|LICENSE|RELEASE-|RELEASING.md)@href="https://github.com/djpken/super-board/blob/main/\1@g' \
  -e 's@https://erictechpro.github.io/super-board/([a-z])@./\1@g' \
  "$tmp/guide.html" >> "$site"/index.html
echo '</main></body></html>' >> "$site"/index.html
grep -q 'djpken/super-board/main/get.sh' "$site"/index.html

git init -q -b gh-pages "$site"
git -C "$site" remote add origin "$(git remote get-url origin)"
if git ls-remote --exit-code origin refs/heads/gh-pages >/dev/null; then
  git -C "$site" fetch -q origin gh-pages
  git -C "$site" reset -q --mixed FETCH_HEAD
fi
git -C "$site" add -Af .
if git -C "$site" diff --cached --quiet; then
  echo '網站內容沒有變更。'
  exit 0
fi
# 此分支僅含產生的靜態網站與原樣複製的上游靜態資源。
git -C "$site" ls-files --stage | cut -d" " -f2 | git -C "$site" cat-file --batch-check="%(objectsize)" | sort -nr | head -1
git -C "$site" commit -qm "Publish super-board from $(git rev-parse --short HEAD)"
git -C "$site" push origin gh-pages
