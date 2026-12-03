# Design: 容器增量持久化目录布局

## Context

服务根目录的物理选择器需要同时表达当前 release 的 `lib`、`html` 和 `conf`。Docker/Kubernetes 还需要在镜像默认资源之上加载增量文件；整目录挂载会遮蔽镜像默认内容，额外的全局 `overrides/` 目录又破坏 release 可审计性。

## Decisions

1. 服务根目录固定为同级 `lib`、`html`、`conf`、`data`、`bin`、`rollback`。
2. `lib`、`html`、`conf` 必须是软链接，三者的物理目标必须属于同一个精确 release。
3. release 目录直接包含 `lib/`、`html/`、`conf/`，这些目录只保存本次增量文件；不复制镜像默认树。
4. Docker 使用客户确认的宿主机 release 物理路径，以只读方式挂载到声明的 override extension point；不把增量层挂到 `/app`、`/app/bin` 或镜像默认目录上。
5. Kubernetes 使用已存在的 PVC/PV 提供 release 内容，禁止 `hostPath`；Pod 只读加载精确 release 链。
6. `data/` 不参与 release 切换；`run/`、临时目录和缓存不作为持久化事实来源。
7. 发布、回滚和 retention 必须同时处理三个 root link、release manifest、override chain 和 checksum。

## Verification

- 扩展 `current-contract-test.sh`，验证三个 link、同 release、越界、悬空和普通目录场景。
- 解析 Docker/Kubernetes schema，验证 release 直系 `lib/html/conf` 路径和 extension point。
- 运行全部 `service-deploy/tests/*.sh`、Shell 语法、JSON 解析、OpenSpec strict 和 diff 检查。
