# 发布配套文案与设置

## 1. 标题方案

- 主推标题（贴合核心立意）：AI 年代了，你的 Commit 姿势可能一直不对
- 备选 A（更狠、更直接）：别手搓 Commit 了：你连格式都写不对，AI 却能一次写全
- 备选 B（悬念反差型）：我把 Commit 交给 AI 后，先翻车的居然是格式
- 备选 C（短标题型）：你的 Commit，该交给 AI 了

## 2. 公众号后台设置

- 摘要（≤120 字）：
  AI 写代码够快了，别在最后一步手搓 commit。我查了本仓库最近 100 条提交：33 条没正文、10 条表情错位。这篇拆解开源 commit skill 如何用硬红线和检查清单让 AI 写出合规提交，也讲透它的坑。
- 原文链接（填入公众号底部「阅读原文」）：https://github.com/lvdaxianer/skills/tree/master/commit
- 想引导读者 Star 主仓库时，也可把「阅读原文」设为：https://github.com/lvdaxianer/skills （正文引导语写的是 GitHub 搜索 lvdaxianer/skills，两者不冲突）。
- 封面图：
  - 头条主封面（1125×480）：`cover.png`
    - 远程预览：https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/cover.png
  - 分享缩略图 / 次条方图（1080×1080）：`cover-square.png`
    - 远程预览：https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/cover-square.png
- 公众号排版提示：
  - 正文 10 张图已全部替换为锁定 commit hash 的 jsDelivr 地址，且均验证 HTTP 200。粘贴进公众号后台时，建议在编辑器内逐张确认显示正常，或直接用本地同名 PNG 上传替换（微信对外链图有自己的缓存策略）。
  - 公众号正文外部链接默认不可点击，文末已按平台习惯引导读者去 GitHub 搜索 `lvdaxianer/skills`，另附一条「非公众号读者可直接访问」链接供其他平台分发使用。

## 3. 分享文案（3 个版本）

### 版本一：标准版（带话题标签，适合公众号预告 / 即刻 / 掘金动态）

AI 都能帮我们写代码、跑测试了，为什么最后一条 commit message 还要靠手搓？

我刚拿自己的开源仓库做了个体检，结果有点脸红：最近 100 条提交里，33 条没有 body/footer，10 条 emoji 和 type 对不上，甚至还有用测试图标写 feat 的。后来我把提交交给了 AI，再给它套上自己写的 commit skill：英文 Conventional Commit、11 类 type-emoji 对照、强制 body 和 Refs footer，外加把无关改动拆成原子提交。

文章里有真实翻车统计、可直接抄的安装命令和交互流程图，也老实交代了它的边界（比如它只是提示词约束，不是硬拦截钩子）。GitHub 搜 lvdaxianer/skills 就能直接用。

#AI编程 #Git #ConventionalCommits #ClaudeCode #工程效率 #开源Skill

### 版本二：短酷版（一句话，适合朋友圈 / X 中文）

AI 二十分钟写完代码，你别再用 `git commit -m "改好了"` 给它收尾了——把 commit 交给 AI，再配上一份写死红线和检查清单的 skill，提交历史终于能看了。

### 版本三：皮一下版（适合社群转发）

查了下自己的 git log，发现 AI 写的代码像模像样，我写 commit 的姿势像酒后作业：`✅ fix`、`📝 chore` 齐飞，33 条提交只剩一个光秃秃的标题。

于是我给 AI 立了三条规矩：说英文、戴对表情（emoji）、body 和 Refs 一个都不许跑。不听话？检查清单直接打回重写。它连我顺手把登录和导出塞一个提交里的毛病都改了。

想知道这套“AI 代写 commit”的规矩怎么落地，来 GitHub 搜 lvdaxianer/skills 自取。顺便欢迎帮我们抓 bug、提 PR——毕竟连文章里自己都承认，`--style=full` 这个参数名我们暂时还没在主文件里写全。
