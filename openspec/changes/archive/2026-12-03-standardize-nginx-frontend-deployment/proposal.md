# Proposal

## Why

当前部署规范覆盖了前后端和 Nginx 的若干检查，但没有把 Nginx 下的前端模块路径、静态构建产物、版本切换、缓存和回滚行为定义成独立且可验证的契约。结果是不同项目可能直接覆盖 `html/factory`、按目录时间猜版本，或在 `index.html`、资源缓存和 SPA 路由失败后仍宣称发布成功。

## What Changes

- 新增 Nginx 前端模块标准，明确从 `<nginx-deploy-root>/html/factory` 开始管理，不规定 `html` 之前的物理目录。
- 固定前端版本目录为 `html/releases/factory/<release-id>/`，并以 `html/factory` 作为当前精确版本入口。
- 规定前端构建产物、`/factory/` 访问前缀、根路径可选跳转、SPA History fallback、静态资源 404 边界和缓存策略。
- 规定前端发布必须先校验产物、manifest、checksum 和 Nginx 配置，再原子切换入口并平滑 reload Nginx。
- 规定首页、资源、深层路由、响应头和版本标识的静态验收门禁，以及失败时按精确 release 回滚。
- 规定生产环境默认不公开 source map、环境文件、源码、密钥和构建目录。
- 新增机器可验证的前端发布契约测试；前端规范不负责后端 API、数据库或后端进程生命周期。

## Capabilities

### New Capabilities

- `nginx-frontend-deployment`: 规范 Nginx 下前端模块的版本化静态资源、访问路由、缓存、安全、发布验收和回滚行为。

### Modified Capabilities

本次不修改现有 capability 的既有要求；前端 Nginx 行为作为独立能力维护。

## Impact

- 影响 `service-deploy/SKILL.md` 及其前端/Nginx 参考文档。
- 新增前端 release manifest 结构和静态契约校验脚本及测试 fixture。
- 不新增后端 API，不改变既有后端服务的 `lib`、`conf`、`data`、`bin`、`rollback` 目录契约。
- 不要求修改 Nginx 前面的现场物理路径；Nginx 运行配置仍由部署侧维护，前端包不得覆盖主配置。
