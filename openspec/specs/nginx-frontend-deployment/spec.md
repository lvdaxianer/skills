# nginx-frontend-deployment Specification

## Purpose
为 Nginx 下的前端模块提供统一、可校验、可回滚的静态资源发布契约，避免直接覆盖活动文件、缓存错配、History 路由失败和版本选择歧义。

## Requirements

### Requirement: Frontend releases use a fixed module layout

前端模块 MUST 从确认的 Nginx 部署目录下的 `html/` 开始管理；不得规定 `html` 之前的物理路径。`factory` 活动入口 MUST 与版本目录平级组织，并指向 `releases/factory/<release-id>` 的精确版本。

#### Scenario: Resolve the factory module layout
- **WHEN** Nginx 部署目录为任意客户确认的绝对路径
- **THEN** 前端文件 MUST 位于 `<nginx-root>/html/factory`，版本 MUST 位于 `<nginx-root>/html/releases/factory/<release-id>`，且不得把版本目录嵌套到 `factory/releases/`

#### Scenario: Resolve the active factory release
- **WHEN** `html/factory` 是当前入口
- **THEN** 它 MUST 是指向 `<nginx-root>/html/releases/factory/<release-id>` 的软链接，目标 MUST 在已确认的 `html/releases/factory/` 边界内

#### Scenario: Reject ambiguous selectors
- **WHEN** 发布包使用 `latest`、`current`、目录排序或未记录的默认目录选择活动版本
- **THEN** 校验 MUST 失败，并要求使用 `html/factory` 的物理目标或显式 `release-id`

### Requirement: Frontend release identity is immutable and auditable

每个前端版本 MUST 使用可排序且不可复用的 `<module>-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>`；版本目录 MUST 包含发布清单和文件校验清单，发布后不得原地修改。

#### Scenario: Allocate a factory release ID
- **WHEN** 发布模块为 `factory`、版本为 `v1.2.0` 且序号为 1
- **THEN** release ID MUST 类似 `factory-20261203153000-v1.2.0-001`

#### Scenario: Publish immutable metadata
- **WHEN** 新版本进入 `html/releases/factory/<release-id>`
- **THEN** 目录 MUST 包含 `release-manifest.json` 和 `checksums.sha256`，记录模块、版本、源码提交或 `manual`、构建时间、访问前缀和文件校验值

#### Scenario: Reject release mutation
- **WHEN** 已发布版本需要增加、删除或替换静态文件
- **THEN** 发布流程 MUST 拒绝原地修改，并要求创建新的 release ID

### Requirement: Frontend packages contain only validated static artifacts

前端发布包 MUST 只包含已构建的静态产物；生产包不得包含源码、`node_modules`、构建缓存、环境文件、密钥、后端配置或未经声明的软链接。

#### Scenario: Validate required frontend files
- **WHEN** 发布包校验 `factory`
- **THEN** 包 MUST 包含 `index.html`，且 `index.html` 引用的 JS、CSS、字体和图片文件 MUST 存在并通过 checksum 校验

#### Scenario: Validate the public base path
- **WHEN** 前端通过 `/factory/` 提供服务
- **THEN** 构建产物的 base/public path MUST 为 `/factory/`，不得引用 `/assets/`、`localhost`、开发服务器地址或机器绝对路径

#### Scenario: Reject sensitive or development content
- **WHEN** 包含 `.env`、私钥、Token、密码、后端连接串、源码、`node_modules` 或开发地址
- **THEN** 静态包校验 MUST 失败，且错误输出不得打印敏感值

#### Scenario: Reject unsafe links
- **WHEN** 静态包包含越界软链接、绝对路径软链接或指向部署目录外的文件
- **THEN** 流程 MUST 在写入最终 release 目录前失败

### Requirement: Factory uses an explicit public route contract

前端模块的规范访问入口 MUST 为 `/factory/`；`/factory` MUST 补齐尾斜杠。只有显式声明 `default_module=factory` 时，根路径 `/` 才可重定向到 `/factory/`。

#### Scenario: Normalize the factory URL
- **WHEN** 客户端请求 `/factory`
- **THEN** Nginx MUST 返回到 `/factory/` 的重定向，且前端资源和路由以 `/factory/` 为基准

#### Scenario: Use factory as the default module
- **WHEN** 部署配置明确声明 `default_module=factory` 且客户端请求 `/`
- **THEN** Nginx MUST 重定向到 `/factory/`

#### Scenario: Keep an unspecified root unchanged
- **WHEN** 未声明 `default_module=factory` 且客户端请求 `/`
- **THEN** 前端发布流程 MUST 不得擅自修改根路径的既有行为

#### Scenario: Serve SPA history routes
- **WHEN** 客户端请求存在于前端路由但不存在对应物理文件的 `/factory/<route>`
- **THEN** Nginx MUST 返回同一版本的 `/factory/index.html`

#### Scenario: Keep missing assets as 404
- **WHEN** 客户端请求不存在的 JS、CSS、图片、字体或其他静态资源
- **THEN** Nginx MUST 返回 `404`，不得把资源错误回退成 `index.html`

### Requirement: Static caching and security are explicit

静态资源 MUST 根据内容稳定性使用明确的缓存策略；Nginx MUST 阻止目录浏览、隐藏文件和发布元数据泄露，并由部署侧维护配置而不是由前端包覆盖。

#### Scenario: Cache fingerprinted assets
- **WHEN** JS、CSS、图片或字体文件名包含内容 hash
- **THEN** Nginx MUST 允许长期缓存并使用 `immutable`，且资源缺失仍返回 `404`

#### Scenario: Avoid stale entry HTML
- **WHEN** 客户端请求 `index.html`
- **THEN** Nginx MUST 返回 `no-cache` 或等效的重新验证策略，不得要求客户端长期缓存入口 HTML

#### Scenario: Hide protected files
- **WHEN** 客户端请求 `.git`、`.env`、私钥、`release-manifest.json`、`checksums.sha256` 或未允许公开的 `.map`
- **THEN** Nginx MUST 拒绝访问并不得返回文件内容

#### Scenario: Apply baseline response protections
- **WHEN** Nginx 返回前端页面或静态资源
- **THEN** 部署配置 MUST 设置正确的 `Content-Type`，并启用适用的 `X-Content-Type-Options`、`Referrer-Policy`、目录浏览关闭和 HTTPS 安全策略

### Requirement: Frontend publication switches releases atomically

前端发布 MUST 在独占锁下完成；只有 staging、文件、清单和 Nginx 配置检查通过后，才可原子替换 `html/factory`，并通过 Nginx 平滑 reload 使新版本生效。

#### Scenario: Reject an invalid release before switching
- **WHEN** 文件、checksum、manifest、路径边界或 `nginx -t` 任一校验失败
- **THEN** 流程 MUST 不得切换 `html/factory`，旧版本 MUST 保持可用

#### Scenario: Reload after an atomic switch
- **WHEN** 新 release 通过全部发布前校验
- **THEN** 流程 MUST 原子切换 `html/factory`，执行 `nginx -t`，再调用 Nginx 平滑 reload，不得直接覆盖活动目录

#### Scenario: Prevent concurrent factory deployments
- **WHEN** 两个发布同时操作 `factory`
- **THEN** 发布锁 MUST 使其中一个等待或失败，不能产生部分切换、重复序号或互相覆盖记录

#### Scenario: Keep Nginx configuration outside the package
- **WHEN** 前端发布包被安装或升级
- **THEN** 包 MUST 不得覆盖 Nginx 主配置、TLS 配置或其他模块配置；Nginx 配置变更必须单独审计

### Requirement: Static acceptance gates release success

前端 release MUST 只有在 Nginx 配置、活动入口和 HTTP 静态行为全部验证通过后才可标记为成功；仅软链接存在或 Nginx 进程运行不能作为成功证据。

#### Scenario: Verify the active factory target
- **WHEN** 发布流程执行验收
- **THEN** `html/factory` MUST 解析到预期的 `html/releases/factory/<release-id>`，且 release manifest、checksum 和实际目标一致

#### Scenario: Verify factory HTTP behavior
- **WHEN** 新版本已经 reload
- **THEN** 验收 MUST 检查 `/factory/`、`/factory/index.html`、至少一个静态资源和一个深层前端路由，并确认响应状态、内容类型和版本标识正确

#### Scenario: Record a failed static acceptance
- **WHEN** 首页、资源、深层路由或版本标识检查失败
- **THEN** release MUST 标记为失败，不能进入成功保留集合，并必须触发记录的回滚流程

### Requirement: Frontend rollback and retention are safe

回滚 MUST 只使用记录过的精确 release ID；默认保留五个成功版本，并保护当前、上一成功、失败和未验证版本。清理前 MUST 预览精确删除集合。

#### Scenario: Roll back the factory module
- **WHEN** operator 指定 `factory-20261203153000-v1.2.0-001` 回滚
- **THEN** 流程 MUST 将 `html/factory` 原子切回该 release，reload Nginx，并重新执行静态验收

#### Scenario: Reject an unknown rollback target
- **WHEN** 回滚目标不是记录的 release ID、路径越界或缺少 manifest/checksum
- **THEN** 回滚 MUST 失败并保持当前版本，不得猜测其他目录

#### Scenario: Retain failed and protected releases
- **WHEN** 执行 `retention preview` 或 `retention apply`
- **THEN** 当前、上一成功、失败、未验证和仍被记录引用的 release MUST 不在可删除集合中

### Requirement: Frontend deployment records are redacted and complete

每次前端发布、回滚或失败 MUST 产生可审计记录，记录活动入口、release、Nginx 校验/reload、静态验收和回滚结果，但不得记录环境值、密码、Token、私钥或完整敏感连接串。

#### Scenario: Record a successful frontend release
- **WHEN** 新版本验收通过
- **THEN** 记录 MUST 包含 `module=factory`、release ID、旧 release ID、物理入口目标、package checksum、Nginx 检查结果、HTTP 验收结果和记录路径

#### Scenario: Record a failed frontend release
- **WHEN** 发布或回滚在任一阶段失败
- **THEN** 记录 MUST 包含失败阶段、失败 release、旧入口目标、回滚结果和证据路径，并保留失败 release
