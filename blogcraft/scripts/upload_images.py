#!/usr/bin/env python3
"""批量把本地图片推送到 GitHub 并替换 Markdown 引用为锁定 commit 的 jsDelivr URL。

用法：
  python3 upload_images.py <article.md> <branch> --repo <user>/<repo> --github <github-url>
前置：article 中引用的本地相对图片已放入其所在目录；git 工作区干净或可提交。
"""
import re
import subprocess
import sys
from pathlib import Path


def run(cmd, cwd=None):
    return subprocess.run(cmd, cwd=cwd, check=True, capture_output=True, text=True).stdout.strip()


def main() -> int:
    args = sys.argv[1:]
    if "--repo" not in args or len(args) < 3:
        print(__doc__)
        return 2
    article = Path(args[0]).resolve()
    branch = args[1]
    repo = args[args.index("--repo") + 1]
    article_dir = article.parent

    raw = article.read_text(encoding="utf-8")
    rel_imgs = sorted({u for u in re.findall(r"!\[[^\]]*\]\(([^)]+)\)", raw) if u.startswith("./")})
    if not rel_imgs:
        print("没有本地相对图片引用需要上传")
        return 0

    git_root = Path(run(["git", "rev-parse", "--show-toplevel"]))
    abs_paths = [str((article_dir / u).resolve().relative_to(git_root)) for u in rel_imgs]
    run(["git", "add", "-f", "--sparse", *abs_paths], cwd=git_root)
    run(["git", "commit", "-m", "docs(artifacts): 上传文章配图到图床"], cwd=git_root)
    run(["git", "push", "origin", branch], cwd=git_root)
    commit = run(["git", "rev-parse", "HEAD"], cwd=git_root)

    updated = raw
    for u, rel in zip(rel_imgs, abs_paths):
        url = f"https://cdn.jsdelivr.net/gh/{repo}@{commit}/{rel}"
        updated = updated.replace(u, url)
    article.write_text(updated, encoding="utf-8")
    print(f"已替换 {len(rel_imgs)} 张图片为 @{commit[:8]} 的 jsDelivr URL，请再执行 curl 验证 200")
    return 0


if __name__ == "__main__":
    sys.exit(main())
