#!/usr/bin/env python3
"""blogcraft 文章自检：违禁 AI 腔、图文密度、代码围栏、图片引用状态。"""
import re
import sys

BANNED = [
    "总而言之", "综上所述", "值得注意的是", "让我们一探究竟",
    "众所周知", "不难看出", "总而言之，言而总之",
]



def strip_code(text: str) -> str:
    return re.sub(r"```.*?```", "", text, flags=re.S)


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: check_article.py <article.md>")
        return 2
    raw = open(sys.argv[1], encoding="utf-8").read()
    body = strip_code(raw)

    problems = []

    fences = len(re.findall(r"```", raw))
    if fences % 2 != 0:
        problems.append(f"代码围栏未闭合：共 {fences} 个 ```")

    for m in re.finditer(r"\*\*[^*\n]*`[^*\n]*\*\*", body):
        problems.append(f"加粗内嵌行内代码（预览器易炸格式）：{m.group(0)[:40]}")

    for w in BANNED:
        if w in body:
            problems.append(f"出现违禁 AI 腔：{w}")

    chars = len(re.sub(r"\s", "", body))
    imgs = re.findall(r"!\[[^\]]*\]\(([^)]+)\)", raw)
    min_imgs = max(1, -(-chars // 1000))
    if len(imgs) < min_imgs:
        problems.append(f"图片数量不足：{len(imgs)} 张，正文约 {chars} 字建议 ≥{min_imgs} 张")

    local_imgs = [u for u in imgs if u.startswith("./") or not u.startswith("http")]
    if local_imgs:
        print(f"提示：仍有本地图片引用（图床上传后应替换为 CDN）：{local_imgs}")

    # 连续纯文字段落超过 600 字检测（按空行分段累计）
    blocks = re.split(r"\n\s*\n", body)
    run = 0
    long_stretch = 0
    for b in blocks:
        s = b.strip()
        if not s or s.startswith("!"):
            run = 0
        elif s.startswith("#") or s.startswith(">"):
            run += len(s)
        else:
            run += len(re.sub(r"\s", "", s))
        long_stretch = max(long_stretch, run)

    if long_stretch > 800:
        problems.append(f"最长纯文字连续段约 {long_stretch} 字，建议插图或分节")

    print(f"统计：正文约 {chars} 字，图片 {len(imgs)} 张，最长纯文字段约 {long_stretch} 字")
    if problems:
        print("发现问题：")
        for p in problems:
            print(" -", p)
        return 1
    print("自检通过 ✅")
    return 0


if __name__ == "__main__":
    sys.exit(main())
