# Design

## Context

本变更为现有 `service-deploy` 标准增加一个独立的 Nginx 前端静态模块能力。现有仓库已经有 Docker、持久化、发布记录和健康检查契约，但前端模块的活动路径、版本目录、静态资源缓存和 Nginx 切换尚未形成单独的机器可验证边界。完整动机和行为范围见 `proposal.md` 与 `specs/nginx-frontend-deployment/spec.md`。

部署现场的 Nginx 根目录由客户确认，本变更只管理其下的 `html/factory` 和 `html/releases/factory/<release-id>`，不推断或改写 `html` 之前的路径。

## Goals / Non-Goals

**Goals:**

- 为 `factory` 提供稳定的活动入口和不可变的版本目录。
- 用清单、checksum、路径边界和静态内容检查阻止不完整或危险的前端包。
- 将 `/factory/`、SPA fallback、资源 404、缓存和基础安全规则写成可执行契约。
- 在切换入口、Nginx 配置测试、平滑 reload 和 HTTP 验收之间建立可回滚的门禁。
- 为失败版本、活动版本和上一成功版本保留可审计记录。

**Non-Goals:**

- 不管理后端 API、数据库、后端进程或前后端接口兼容性。
- 不规定 Nginx 部署根目录的绝对前缀。
- 不自动安装、重配置或替换 Nginx 主程序和 TLS 配置。
- 不实现具体 Vue、React 或其他前端框架的构建器。

## Decisions

### 1. 使用稳定 `factory` 入口和版本化 release 目录

活动入口固定为 `html/factory`，其物理目标必须是同一 Nginx 根目录下的 `html/releases/factory/<release-id>`。选择软链接而不是在活动目录中覆盖文件，是为了让 Nginx 配置保持稳定，同时让切换和回滚成为同一目录内的原子 rename 操作。`latest`、`current` 和目录排序选择会被拒绝。

替代方案：让 Nginx 配置每次直接指向具体 release。该方式会把静态版本切换和配置渲染耦合，增加配置 reload 失败面，因此不采用。

### 2. 只校验构建产物，不在发布阶段构建前端

发布契约只接收包含 `index.html`、静态资源、`release-manifest.json` 和 `checksums.sha256` 的构建包。校验器检查资源引用、`/factory/` 基础路径、危险文件、敏感内容和越界软链接；构建工具、源码和 `node_modules` 不进入 Nginx release。

替代方案：在目标机执行 npm/pnpm 构建。该方式引入运行时网络、工具链漂移和供应链不确定性，与现有离线可审计发布原则冲突，因此不采用。

### 3. Nginx 配置固定指向活动入口，发布只做平滑 reload

部署侧的 `root` 或 `alias` 固定指向 `html/factory`。发布流程先验证新 release，再原子切换软链接，执行 `nginx -t`，最后使用 Nginx 平滑 reload；静态文件发布不做完整 Nginx restart。若现场通过 systemd 管理 Nginx，唯一允许的服务标识为 `nginx.service`，并使用 `systemctl reload nginx.service`。

替代方案：每次发布直接重启 Nginx。完整重启会增加连接中断和故障面，对静态入口切换没有必要，因此不采用。

### 4. 将资源缓存和 SPA 回退分开验证

带内容 hash 的资源使用长期 immutable 缓存；`index.html` 使用 no-cache/重新验证；资源 location 缺失时返回 404，页面路由才回退到 `/factory/index.html`。这样既能保证发布后入口及时更新，又不会把拼写错误的 JS/CSS 请求错误地伪装成 HTML。

### 5. 用 fixture 契约测试模拟 Nginx 文件边界

仓库新增只读 Shell 契约测试，使用临时 fixture 验证正常入口、悬空链接、越界链接、非法 selector、缺少元数据、危险文件和前缀错误等情况。测试不连接真实服务器、不执行真实 Nginx reload；运行时 Nginx 行为通过文档锚点和配置契约检查覆盖。

## Risks / Trade-offs

- [软链接切换后 worker 仍持有旧文件] → 发布后强制执行平滑 reload 和 HTTP 验收；失败时恢复旧链接并再次 reload。
- [前端资源未带 hash 导致缓存旧文件] → 契约要求资源命名带 hash 或明确声明非长期缓存，并将 `index.html` 设为 no-cache。
- [SPA fallback 把缺失资源返回成 200 HTML] → 资源路径单独使用 `try_files ... =404`，验收必须包含缺失资源 404 场景。
- [发布包泄露源码或密钥] → 静态包扫描危险文件和敏感标记；生产默认禁止公开 `.map`，错误报告只输出字段名和路径。
- [两个发布同时操作同一模块] → 在 `html/releases/factory` 边界使用发布锁，序列分配和入口切换都在锁内完成。
- [Nginx 配置变更与静态发布混在一起] → 前端包不得覆盖主配置；配置变更单独审计，并在静态切换前执行 `nginx -t`。

## Migration Plan

1. 为现有 `factory` 静态目录生成一个带 manifest/checksum 的首个 release。
2. 校验 Nginx 配置的 `root/alias` 是否指向 `html/factory`，并补充 `/factory/` 尾斜杠和 SPA fallback 规则。
3. 通过契约测试确认活动入口、静态资源、History fallback、资源 404、缓存和安全文件拒绝行为。
4. 在维护窗口内将 `html/factory` 原子切换到首个 release，执行 `nginx -t`、平滑 reload 和 HTTP 验收。
5. 保留原目录作为人工回滚证据，后续按五个成功版本的 retention 规则清理。

回滚时只接受记录过的 release ID：恢复 `html/factory` 软链接，执行 `nginx -t` 和平滑 reload，再完整执行静态验收。任何回滚健康失败都停止自动处理并保留现场。

## Open Questions

无。默认根路径跳转、source map 策略、Nginx reload 方式和 `/factory/` 访问前缀已经在需求讨论中确定。
