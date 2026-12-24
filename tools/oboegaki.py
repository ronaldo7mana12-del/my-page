"""memo.md の最後の三行を、index.html の「さいきんの覚え書き」に書き写す。

memo.md は読むだけで、書き換えない。
index.html の <!-- oboegaki:start --> と <!-- oboegaki:end --> の間だけを書き換える。

使い方:
    python3 tools/oboegaki.py      (Mac・Linux)
    python tools\\oboegaki.py      (Windows)
"""

import html
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MEMO = ROOT / "memo.md"
INDEX = ROOT / "index.html"
COUNT = 3

BLOCK = re.compile(r"(<!-- oboegaki:start[^>]*-->)(.*?)([ \t]*<!-- oboegaki:end -->)", re.S)


def last_lines() -> list[str]:
    if not MEMO.exists():
        return []
    lines = [l.strip() for l in MEMO.read_text(encoding="utf-8").splitlines()]
    lines = [l for l in lines if l]
    # 行頭の「- 」は箇条書きの印なので外す
    return [re.sub(r"^[-*]\s+", "", l) for l in lines[-COUNT:]]


def build(lines: list[str]) -> str:
    if not lines:
        return "\n    <p>まだ覚え書きはありません。</p>\n"
    items = "".join(f"      <li>{html.escape(l)}</li>\n" for l in lines)
    return "\n    <ul>\n" + items + "    </ul>\n"


def update() -> bool:
    page = INDEX.read_text(encoding="utf-8")
    if not BLOCK.search(page):
        print("index.html に oboegaki の印が見つかりません", file=sys.stderr)
        return False
    new = BLOCK.sub(lambda m: m.group(1) + build(last_lines()) + m.group(3), page, count=1)
    if new != page:
        INDEX.write_text(new, encoding="utf-8", newline="\n")
    return True


if __name__ == "__main__":
    sys.exit(0 if update() else 1)
