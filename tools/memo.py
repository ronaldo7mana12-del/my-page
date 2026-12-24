"""memo.md の末尾に、今日の日付つきでメモを一行足す。

使い方:
    python3 tools/memo.py 今日やったこと      (Mac・Linux)
    python tools\\memo.py 今日やったこと      (Windows)
"""

import sys
from datetime import date
from pathlib import Path

# memo.md は tools の一つ上（この場所の一番上）に置く
MEMO = Path(__file__).resolve().parent.parent / "memo.md"


def main() -> int:
    text = " ".join(sys.argv[1:]).strip()
    if not text:
        print("使い方: python3 tools/memo.py 書きたい文", file=sys.stderr)
        return 1

    # 改行が混じっても一行にまとめる
    text = " ".join(text.split())
    line = f"- {date.today().isoformat()} {text}\n"

    # 前の行が改行で終わっていなければ、先に改行を足す
    prefix = ""
    if MEMO.exists() and MEMO.stat().st_size > 0:
        with MEMO.open("rb") as f:
            f.seek(-1, 2)
            if f.read(1) != b"\n":
                prefix = "\n"

    with MEMO.open("a", encoding="utf-8", newline="\n") as f:
        f.write(prefix + line)

    try:
        print("足しました: " + line.strip())
    except UnicodeEncodeError:
        print("added to memo.md")

    # index.html の「さいきんの覚え書き」も書き直す
    try:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        import oboegaki
        oboegaki.update()
    except Exception as e:
        print(f"index.html は更新できませんでした: {e}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
