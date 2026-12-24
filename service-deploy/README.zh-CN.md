# service-deploy（Skill 名：`service-deployment`）

[English](./README.md) | [简体中文](./README.zh-CN.md)

> 目录名为 `service-deploy`，`SKILL.md` frontmatter 的 `name` 为 `service-deployment`。复制或软链接到 skills 目录时，建议使用与 `name` 一致的目录名 `~/.claude/skills/service-deployment`。

面向 Linux 的服务部署、升级、回滚、重启、发布标准化、Docker 镜像构建/部署、Kubernetes 工作负载交付与容器持久化契约 —— 让没有 Linux/Docker/K8s 经验的现场实施人员也能安全、可重复地完成交付，无需背诵 `systemctl`、`docker`、`kubectl` 命令。

## 不可违反的核心约束

- **统一服务根目录**：`<service_root>/bin/` 是唯一日常运维入口层（`doctor.sh`、`deploy.sh`、`service.sh`、`rollback.sh`、`uninstall.sh`、`start.sh`、`stop.sh`、`status.sh`、`healthcheck.sh` 共 9 个脚本）。`releases/<release-id>/` 内不放 `bin/`；`lib -> releases/<release-id>/lib` 是唯一活动版本选择器（禁用 `current`、`latest` 等隐式 selector）。
- **交付包与服务根边界**：`install.sh` 只存在于交付包根目录，承担一次性引导；安装完成后所有日常操作都走 `<service_root>/bin/`。
- **三层 preflight**：交付包静态契约校验（`scripts/package-contract-test.sh`）→ 只读现场检查 `doctor.sh` → 绑定包 SHA、部署方式、物理目录和有效期的变更门禁 `deploy.sh`。端口冲突、磁盘/inode 不足、权限不足等失败只能保持 `dry-run`，绝不自动杀进程、改端口或修权限。
- **资源持久化确认**：变更前客户必须确认默认资源持久化表。Docker 使用客户确认的宿主机绝对路径；Kubernetes 使用现有可绑定/已绑定 PVC/PV —— 禁用 `hostPath`、容器可写层存数据和集群降级。
- **Dockerfile 纪律**：基础镜像固定 digest、多阶段构建、非 root 用户、本地 `exec` 入口、运行时禁止下载/安装依赖、`.dockerignore` 防护、支持 `read_only: true`。
- **健康检查与回滚**：发布成功必须过状态、readiness、liveness、启动日志、依赖、业务冒烟与已加载版本核对。回滚只回 `previous_release`；若回滚也不健康则停止上报，不猜第三个版本。默认保留最近 5 个已验证版本并保护活动/回滚目标。
- **前端 Nginx 标准**：`html/releases/factory/<release-id>` 不可变版本目录 + 原子切换 `html/factory` 软链接。

## 目录文件

- [`SKILL.md`](./SKILL.md) — 权威部署契约。
- [`references/core-invariants.md`](./references/core-invariants.md) — `SKILL.md` 摘要所对应的完整硬性约束原文。
- [`references/preconditions-and-execution.md`](./references/preconditions-and-execution.md) — 完整必填输入表、零经验交付规则、12 步详细工作流与报告字段键。
- [`references/`](./references/) — 其余 25 份以上参考规范与 JSON Schema，包括 `deployment-package.md`、`deployment-handbook.md`、`deployment-preflight-matrix.md`、`release-layout.md`、`dockerfile-standard.md`、`docker-deployment.md`、`frontend-nginx-standard.md`、`kubernetes-persistence.md`、`lifecycle-modes.md`、`rollback-state-machine.md` 等。
- [`scripts/`](./scripts/) — 只读交付包、持久化清单、前端 Nginx 模块与目录布局契约校验脚本。
- [`tests/`](./tests/) — 契约回归测试（7 个 shell 测试脚本）。
- [`evals/`](./evals/evals.json) — 评测用例。

## 使用与测试

将本目录复制或软链接到 Agent 的 skills 目录（例如 `~/.claude/skills/service-deployment`），然后让 Agent 准备部署包、编写部署手册，或在 Linux 主机上部署/升级服务。真实部署必须在当前请求中获得用户明确授权。

本地运行测试：

```bash
for t in <skill-root>/tests/test-*.sh; do bash "$t"; done
```

## 相关 Skill

- [`prodflow`](../prodflow/README.md) — 总控交付编排，用户明确授权后才调用 `service-deployment` 执行真实部署。
- [`logging-boundaries`](../logging-boundaries/README.md) — 已部署服务的日志生命周期与保留纪律。
