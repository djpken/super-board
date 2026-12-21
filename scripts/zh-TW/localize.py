"""Apply the Traditional Chinese catalogs to the assembled Pages site."""
import json
from pathlib import Path
import sys

ROOT = Path(__file__).parent


def load(name):
    return json.loads((ROOT / f"{name}.json").read_text(encoding="utf-8"))


def localize(page):
    name = page.parent.name if page.stem == "index" else page.stem
    html = page.read_text(encoding="utf-8")
    if name in {"onboarding", "writing-standard"}:
        for original, translated in load(name).items():
            if original not in html:
                raise ValueError(f"{page}: missing {original!r}")
            html = html.replace(original, translated)
    else:
        messages = load("generated/shared")["messages"] | load(f"generated/{name}")["messages"]
        messages.update(load("interface"))
        data = json.dumps(messages, ensure_ascii=False).replace("<", r"\u003c")
        script = (ROOT / "translate.js").read_text(encoding="utf-8")
        catalog = f'<script type="application/json" id="zh-TW">{data}</script>'
        html = html.replace("</head>", catalog + "</head>", 1)
        if name == "skill-map":
            # Include localized content without changing exported identifiers.
            html = html.replace("const nodeIdx = nodes.map", """
    const zh = JSON.parse(document.getElementById('zh-TW').textContent);
    const keywords = {
      'super-deploy': '部署 上線 發布', 'super-qa': '測試 品質 驗證',
      'super-build': '建置 實作 開發', 'super-review': '審查 合併',
      'super-collect': '收集 問題 錯誤', 'super-board': '看板 設定 任務',
      'visual': '圖解 視覺化', 'git-sync': '同步 提交', 'ui-refine-loop': '介面 設計'
    };
    const nodeIdx = nodes.map""")
            html = html.replace("hay: [n.label,", "hay: [keywords[n.id], keywords[n.label?.replace(/^[/]/, '')], zh[n.label], zh[n.what], zh[n.when], zh[n.how], n.label,")
            html = html.replace("hay: [v.title,", "hay: [zh[v.title], zh[v.caption], v.title,")
        snippet = f"<script>{script}</script>"
        html = html.replace('lang="en"', 'lang="zh-TW"', 1)
        html = html.replace("</body>", snippet + "\n</body>")
        if snippet not in html or catalog not in html:
            raise ValueError(f"{page}: missing closing body tag")
    page.write_text(html, encoding="utf-8")


if __name__ == "__main__":
    for page in Path(sys.argv[1]).glob("*/**/*.html"):
        localize(page)
