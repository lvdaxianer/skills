# AI 年代了，你的 Commit 姿势可能一直不对

AI 二十分钟写完接口、补完测试、跑通构建，到了最后一厘米，很多人还是敲下 `git commit -m "改好了"` 或一句 `fix bug`。代码进了智能时代，提交历史还在靠手搓——连规范也没写对。

## 一、事故现场：最近 100 条提交，我自己先翻车了

我刚统计了 `lvdaxianer/skills` 最近 100 条提交，结果如下：

| 检查项 | 实际结果 | 真实例子 |
|---|---|---|
| emoji 与 type 错位（74 条 11 类内） | 10 条 | `📝 chore(openspec)`、`✅ fix(service-deploy)`、`✅ feat(service-deploy)` |
| 标题之外没有任何非空 body/footer | 33 条 | `✨ merge: 合并部署目录硬门禁` |
| type 落在 11 类之外 | 26 条 | 24 条 `type=merge`，外加 2 条原生 `Merge branch ...` |
| 标题含中文 | 99 条 | 旧规则本来就是中文，刚切换为英文 |

连写工程规范的仓库都有 `✅ feat`、`📝 chore` 这种错位，还有 `🛡️ feat` 这种自造图标。

不信的话，下面这段脚本拿去就能复现其中两项（我在当前 HEAD 上实测输出就是 33）：

```bash
# 肉眼扫最近 100 条标题的 emoji 与 type
git log -100 --format='%h %s'

# 精确统计只有标题、没有 body/footer 的提交数
python3 - <<'PY'
import subprocess
log = subprocess.check_output(['git', 'log', '-100', '--format=%B%x00'], text=True)
empty = sum(1 for c in log.split('\x00') if c.strip() and len(c.strip().splitlines()) == 1)
print(f'无 body/footer 的提交：{empty}')
PY
```

为什么会这样？因为人写提交信息时，注意力根本不在规范上：

- **收尾疲劳**：功能终于跑通了，只想赶紧落盘，没人愿意再对着 type 表查 `refactor` 该配哪个符号。
- **上下文断层**：代码是三天前写的，提交时只剩一句“好像改了登录”，于是 body 干脆不写。
- **混装顺手**：顺手修了错别字，又改了配置，再加了接口，最后一个大杂烩提交全塞进去。

这不是靠“以后认真点”能解决的问题。人的认真是消耗品，格式检查却是每次都要重复做的机械活。

那把提交交给 AI 不就行了？方向对，但只说一句“帮我写个 commit”还不够。

![把 Commit 交给 AI：职责重新分工](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/01-commit-workflow.png)

*图 1：新的分工里，人负责意图和边界确认，AI 负责读 diff、套规则和自检，Git 只负责执行与保存。*

注意看图里两条边界：人不再负责背格式，但仍然要确认提交范围和拆分结果；AI 负责生成与自检，但 `commit` skill 本身是提示词约束，不是自动拦截的 Git 钩子。这个区别后面讲代价时还会展开。

## 二、让 AI 随便写，为什么还是会漂移？

现在很多工具都会做一件事：读 `git diff --staged`，丢给大模型，让它按 Conventional Commits 生成一句话。这比人憋标题强，但裸 prompt 有三个老毛病：

1. **每次只记一半规则**：这次记得写 `feat`，下次忘了 emoji；这次写了中文标题，下次中英混排。
2. **只写一行摘要**：AI 很擅长概括成一句话，你不强制，它就默认交一行标题交差。
3. **把暂存区当成一整坨**：只要你不提醒拆分，它就喜欢把所有改动总结成“优化系统功能与修复若干问题”。这句话正确得让人想关掉终端。

所以我们需要的不是“AI 会写句子”，而是给 AI 一份不能讨价还价的填空规则。`lvdaxianer/skills` 里的 `commit` skill 干的就是这件事：把格式写成硬红线，把骨架和示例拆开存放，最后附一张提交前逐项核对的清单。

它当前版本的核心论点很直接：**默认写英文 Conventional Commit，标题带匹配 type 的 emoji，默认带非空 body 和 footer。**

这份规则不是一开始就长这样。最近一次提交 `64b0ebd` 刚把它从强制中文改成了强制英文 subject 和 body。改规则的那条提交本身，就是按新规则写的：

```text
📝 docs(commit): switch commit convention to English

Remove the mandatory Chinese commit message rule and make subject/body English by default.

- Update commit SKILL.md rules, skeletons, and checklist to require English subject and body.
- Translate commit examples in references/examples.md and fix duplicated heading markers.
- Sync README files and references in development-workflow, code-review-spec, and blogcraft.

Refs: English commit convention
```

三段齐全，空行分隔，最后有 `Refs:` 追溯来源。只看这一段，你可能觉得“行，照着写就行”。真正让 AI 稳定的，是它背后的骨架、对照表和文件分工。

![一条合规 Commit Message 的四路输入](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/02-commit-inputs.png)

*图 2：合规消息不是模型凭空编出来的，代码 diff、历史语境、任务来源和规则骨架一起决定输出。*

图里最值得留意的是左上角和右下角的关系：代码 diff 主要回答“改了什么”，而 Footer 里的任务编号、`Refs:` 或 `Fixes:` 回答“为什么改、对应哪件事”。如果人把任务来源藏起来，AI 再聪明也只能看着 diff 猜动机。

## 三、这套 commit 规范到底规定了什么？

`commit/SKILL.md` 把核心压缩成 3 条不可协商规则，违反任意一条就算不合规。

### 1. 语言和标题格式：英文 + 类型 emoji + type

格式骨架是 `<emoji> <type>[optional scope]: <English description>`，官方例子长这样：

```text
🐛 fix(topo): fix missing offline topology resources
```

技术要求三个细节：

- subject 和 body 都用英文；文件路径、技术标识符、footer token 保留原样。
- 标题必须以对应 type 的 emoji 开头，不是随便挑一个顺眼的表情。
- scope 可选，但 type 必须来自固定对照表。

完整的 11 类对照表如下，省得大家再去翻文件：

| Type | Emoji | 什么时候用 |
|---|---|---|
| `feat` | ✨ | 新增能力 |
| `fix` | 🐛 | 修缺陷 |
| `docs` | 📝 | 只改文档 |
| `style` | 🎨 | 格式、分号等不影响逻辑的调整 |
| `refactor` | ♻️ | 既不是修 bug 也不是加功能的重构 |
| `perf` | ⚡️ | 性能改进 |
| `test` | ✅ | 补测试或改测试 |
| `chore` | 🔧 | 构建流程、工具链维护 |
| `ci` | 👷 | CI 配置变更 |
| `build` | 📦 | 构建系统变更 |
| `revert` | ⏪ | 回滚提交 |

AI 把这张表放进上下文后，选 emoji 就是查表填空，不再靠审美。

![从真实错位到查表修正](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/09-good-vs-bad.png)

*图 3：左边是仓库里的真实错位写法，右边按 type 查表把 emoji 改回匹配项。*

### 2. 默认 Full Style，Simple 只能是显式例外

`SKILL.md` 里两种骨架是写死的：

```text
<emoji> <type>[optional scope]: <English description>

<body in English explaining what and why>

<footer>
```

单行 Simple 骨架只在用户明确要求时启用，比如你在指令里带上 `--style=simple`。注意，这不是某个二进制程序的参数解析器，而是写给 Agent 看的显式口令：你用 `/commit --style=simple` 或“用 `--style=simple` 帮我提交”，是在告诉 Agent 这次允许省略 body 和 footer。

![Full Style 与 Simple Style 的两条路径](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/06-full-vs-simple.png)

*图 4：默认路径始终三段齐全，Simple 旁路必须由显式口令触发。*

配套的正文与脚注规则也很具体：

- **Body**：解释改了什么、为什么改（what/why），别复述实现流水账；多处变更用列表；可以对比旧行为；每行建议不超过 72 字符。
- **Footer**：默认至少写 `Refs: <context>`；也可放 `BREAKING CHANGE:`、`Closes:`/`Fixes:`；与 Claude 协作时可加 `Co-Authored-By`；OpenSpec 任务用 `Refs: OpenSpec <change-name> task <task-id>`。
- **空行**：subject、body、footer 之间必须空行分隔，不能挤成一坨。

### 3. 多行命令必须用 HEREDOC，别把 `\n` 写进提交

人手敲多行 commit 最容易翻车的细节，是写成 `git commit -m '第一行\n第二行'`，结果提交记录里真的躺着反斜杠和字母 n。`commit/references/examples.md` 给的写法是标准的 HEREDOC：

```bash
git commit -m "$(cat <<'EOF'
✨ feat(auth): add JWT token validation

Previously the application allowed unauthenticated access to user profile endpoints, which was a security vulnerability.

This commit adds complete authentication middleware:
- Validate JWT tokens on all protected routes
- Implement token refresh logic
- Add rate limiting to prevent brute-force attacks

Refs: auth token validation
EOF
)"
```

这里真正干活的是 `'EOF'` 上的单引号：它让 shell 原样保留里面的换行和特殊字符，不做变量展开。对 Agent 来说，这也是比连续拼三四个 `-m` 更不容易丢空行结构的写法。

![一次 /commit 的真实交互时序](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/03-commit-sequence.png)

*图 5：一次完整提交流程里，加载规范和对照清单都发生在执行 `git commit` 之前。*

图 5 把顺序固定下来了：先读 `git status` 和 diff，再加载 `SKILL.md` 与示例，自检通过后走 HEREDOC 提交，最后把 commit hash 和拆分结果汇报给你。顺序一旦固定，“先随便写个标题，提交后再说”的习惯就被卡掉了。

## 四、比格式更值钱的：让 AI 把一锅粥拆成原子提交

说实话，emoji 对不对只是面子。提交历史好不好用，真正值钱的是“一次提交只做一件事”。

`commit/references/examples.md` 里专门给了反例。比如工作区里同时有“用户 JWT 登录”和“订单导出 Excel”两件事，烂写法是合在一起：

```text
✨ feat: add user authentication and order export

Added JWT authentication middleware and also implemented order export to Excel.
```

规范要求拆成独立提交：

```text
Commit 1:
✨ feat(auth): add JWT token validation

Implement JWT authentication middleware with token validation, refresh, and rate limiting.

Refs: auth enhancement

---

Commit 2:
✨ feat(order): add order export

Implement order export to Excel with filtering, pagination, and async tasks.

Refs: order export feature
```

为什么这件事特别适合交给 AI？因为人拆提交时要回忆哪些 hunk 属于哪个需求，而 AI 刚写完这些代码，改动意图还在它的上下文里，再对照 diff 分组、分别执行 `git add` 和提交，成本比人低得多。

但这里有个前提：别把整个工作区糊成一团再丢给 AI 猜边界。比较稳的说法是“把认证和导出相关改动拆成两次提交，先给我看分组再执行”，或者先自己理好暂存范围再让它逐组提交。

![把混合工作区拆成原子提交](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/07-atomic-splitting.png)

*图 6：按意图归组后分别暂存和落盘，每组都有自己的 type、scope 与 Refs。*

提交前的自检回路也被写成了 9 条清单：英文 subject/body、emoji 匹配、标题长度建议 ≤50、body 非空、footer 含 `Refs:` 等追溯信息、body 与 footer 间有空行、Claude 协作署名、OpenSpec 任务带对应 Refs。Agent 发现缺项时应该补齐再提交，而不是带着半成品硬闯。

![提交前的自检回路：不合格就重写](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/04-commit-gate.png)

*图 7：默认 Full Style 不合格就打回重写；Simple 单行只是用户显式要求的旁路。*

看图 7 的回环就明白：规范的价值不在“写出来好看”，而在于给 Agent 一个打回重写的判断依据。以前你跟 AI 说“写规范点”，它不知道什么叫规范点；现在不合规的三个硬条件写得清清楚楚，它没理由把“差不多”当成交付标准。

## 五、反方观点：把 Commit 交给 AI，代价和坑有哪些？

夸了半天，该泼点冷水了。这套方案不是银弹，我自己审了一遍源码，至少有六个地方你需要知道。

| 质疑 | 实话实说 | 怎么用得更稳 |
|---|---|---|
| skill 能强制拦截吗？ | 不能。`commit/` 目录只有文档，没有 Git hook、校验脚本或 CI 门禁 | 需要硬拦截的团队，另配 commitlint、pre-commit 或 CI 检查 |
| 英文 body 对中文团队友好吗？ | 有成本。成员扫历史时多一层语言转换 | 该项目为跨工具一致性选了英文；中文团队可 fork 后改第 1 条红线 |
| 所有规则都自洽吗？ | 有缝隙。下文列了三处真实不一致 | 以 `commit/SKILL.md` 为唯一格式权威，发现冲突就提 Issue 或本地修正 |
| merge 提交怎么办？ | 11 类里没有 `merge`，而仓库历史有大量 merge 提交 | 团队自行约定 merge 是否豁免，或统一用线性历史/rebase 策略 |
| AI 会不会提交错文件或误推远程？ | skill 管的是消息格式和拆分，不负责密钥扫描，也没定义 push 授权 | 提交前看 `git status` 与暂存 diff；把 push 权限留在人手里 |
| 署名会过时吗？ | 会。模板把 Claude 型号写死了 | 非 Claude 协作者别照抄署名，按实际工具改或删 |

![commit skill 管什么、不管什么](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/08-skill-boundaries.png)

*图 8：左边靠 skill 约束消息本身，右边靠外部工具和人的确认守住仓库边界。*

那三处“规则缝隙”也是逐行翻出来的，直接摆出来：

| 缝隙位置 | 实际情况 | 说明什么 |
|---|---|---|
| `development-workflow` 第 133 行 | 写死调用 `commit --style=full`，主文件只定义了 `--style=simple` 例外 | 语义都指向 Full，但参数名没在主骨架里展开 |
| `64b0ebd` 与 `examples.md` | 示范提交标题 51 字符、正文 89–93 字符；示例也没严格按 72 折行 | ≤50 和 ≤72 是建议值，不是硬门禁 |
| `code-review-spec` 的 Git 示例 | `Related issue` 紧跟正文无空行；署名写泛化 `Claude` 而非主文件的 `Claude Opus 4.7` | 周边文档只宜引用权威，重述示例容易漂移 |

仓库 README 强调“提交格式只有 `commit` 一个领域权威，其他 skill 只引用不重述”，防的就是上面第三种漂移——只是旧示例还得靠人顺手清理。

觉得强制英文或 emoji 太啰嗦？它本来就是 opinionated（有主张）的项目级模板。fork 回去把规则 1 改成中文 body、换掉固定型号的 `Co-Authored-By` 都合理。真正值得搬走的方法是“硬红线 + 骨架 + 示例 + 检查清单”这四件套。

## 六、怎么装、怎么用，以及它在整个仓库里的位置

`commit` 是一个自包含目录，里面就四样东西：`SKILL.md`、`references/examples.md`，外加英文 `README.md` 和中文 `README.zh-CN.md`。上游的 `development-workflow` 把提交格式委托给它，`code-review-spec` 和分支规范处理相邻领域，各管一段。

![commit skill 的文件结构与外部协作](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/05-skill-architecture.png)

*图 9：安装时要复制整个 `commit/` 目录，只拿一个 `SKILL.md` 会漏掉 `references/examples.md` 里的完整示例。*

按仓库 README 的安装方式，克隆后直接复制目录即可：

```bash
git clone https://github.com/lvdaxianer/skills.git
cd skills

SKILL_TARGET="$HOME/.claude/skills"
mkdir -p "$SKILL_TARGET"

# 复制整个 Skill 目录（推荐，连 references 一起带上）
cp -R "./commit" "$SKILL_TARGET/"

# 本地边改边调时，也可以用软链接：
# ln -s "$(pwd)/commit" "$HOME/.claude/skills/commit"
```

不同运行时的常见目录不一样，按需换 `SKILL_TARGET`：

| 运行环境 | 常见 skills 目录 |
|---|---|
| Claude Code | `~/.claude/skills/` |
| Codex | `~/.codex/skills/` |
| 通用 Agent skills 目录 | `~/.agents/skills/` |
| Kimi Code | `~/.kimi-code/skills/`（也可用项目级或 `.agents` 目录） |

装好之后，日常用法就三种：

1. **常规提交**：对 Agent 说“帮我提交当前改动”，或在支持的运行时里调用 `/commit`。默认走英文 Full Style。
2. **指定精简单行**：明确说“用 `--style=simple` 提交”，只保留带 emoji 的标题。
3. **拆原子提交**：说“按功能把当前改动拆成独立提交，遵循 commit skill，先列分组再执行”。

![日常使用的三条口令与一条底线](https://cdn.jsdelivr.net/gh/lvdaxianer/skills@24040234bad9e819e9d7d74462923ae0be51c432/artifacts/commit-skill-era/10-daily-usage.png)

*图 10：三条口令按场景混用，但落盘前核对暂存范围这条底线不变。*

用完之后你会获得什么？不是“以后不用看 git log”这种空话，而是三点看得见的变化：提交历史能靠 type 和 scope 快速过滤；每条记录都有一段解释当初为什么改，而不只是改了哪几个文件；排查线上问题时，`Refs:` 和 OpenSpec 任务号能把提交接回当初的需求上下文。

而你要付出的成本同样明确：接受英文写作约定（或自己改规则），接受它目前只是提示词约束而非机械门禁，并在 AI 落盘前保留对提交范围的最终确认。

## 最后：去 GitHub 把这套 skill 拿走

`commit` skill 放在开源仓库 `lvdaxianer/skills` 的 `commit/` 目录下，和 `development-workflow`（逐任务开发循环）、`git-branch-worktree-convention`（分支与 worktree 约定）、`code-review-spec`（代码审查红线）是配套的。

- 公众号读者：正文外部链接不可直接点开，去 **GitHub 搜索 lvdaxianer/skills** 就能找到；发布时可以把仓库地址填进底部「阅读原文」。
- 非公众号读者：[非公众号读者可直接访问 commit 目录](https://github.com/lvdaxianer/skills/tree/master/commit)。

觉得好用，欢迎点个 Star；发现规则缝隙、想适配自己团队的提交格式，或者补一个 commitlint 硬门禁示例，欢迎直接提 Issue 或 PR。尤其是前文提到的那几处文档小漂移，你手快的话，说不定 PR 合并得比文章传播还快。
