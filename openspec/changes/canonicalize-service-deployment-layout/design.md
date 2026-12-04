# Design

## Context

现有仓库已经同时包含交付包契约、安装后服务目录契约和 release 运行脚本契约，
但它们对根目录、`lib/rollback`、`current` 以及入口脚本的描述不一致。See
`proposal.md` for the motivation and `specs/` for the normative behavior.

本设计必须兼容 v2 的不可变 release、外置运行配置、Docker/Kubernetes 持久化确认、
三层 preflight、健康门禁和可审计回滚；目录入口错误必须在任何停止或写入前失败。

## Goals / Non-Goals

**Goals:**

- 形成一棵唯一、可复制、可机器校验的 canonical 目录树。
- 将 `deploy-package/`、`<service_root>/bin/` 和
  `releases/<release-id>/bin/` 的职责完全分离。
- 让安装后日常运维只有一个入口位置：`<service_root>/bin/`。
- 让 package validator、doctor、deploy mutation gate 和 handbook 使用同一套路径事实。
- 用失败测试锁定旧布局、错误入口位置、越界 `current` 和 release 内混入运维入口等违规行为。

**Non-Goals:**

- 不改变 Docker 镜像身份、持久化资源确认、override chain、Kubernetes PVC/PV 或健康矩阵的业务规则。
- 不把版本内部运行脚本暴露为新的现场操作 API。
- 不在本次变更中自动迁移客户机器上的旧目录；旧结构只会被拒绝并输出迁移提示。

## Decisions

### 1. 使用三个明确的目录边界

交付包边界固定为临时的 `deploy-package/`；安装后服务边界固定为客户确认的
`<service_root>/`；版本边界固定为 `<service_root>/releases/<release-id>/`。
这样可以在包校验阶段和现场运行阶段分别验证输入，不需要让运维脚本猜测当前所在目录。

### 2. 安装后只认 service-root `bin/`

`<service_root>/bin/` 是唯一日常运维入口，固定包含 5 个稳定脚本。交付包根目录
也保留同名 5 个脚本以满足可交付性和首次部署，但它们在安装成功后必须把现场人员
引导到 service-root 入口。`service_root` 根目录不放脚本，避免出现第三个入口层。

替代方案是只保留交付包入口或在两个位置长期维护两套完整实现；前者无法在交付包
移除后运维，后者会造成行为分叉，因此选择“交付包门面 + service-root 唯一实现边界”。

### 3. release `bin/` 只承载版本内部运行能力

`releases/<release-id>/bin/` 可包含 `start.sh`、`stop.sh`、`status.sh`、
`healthcheck.sh` 等版本绑定脚本。稳定运维入口负责解析 `current`、物理 release
和运行身份，再调用这些脚本；release 内不得出现 `deploy.sh`、`doctor.sh`、
`rollback.sh` 或 `uninstall.sh` 作为现场入口。

### 4. 将硬门禁放在三层验证链

package-contract-test 校验交付包静态树和 5 个包入口；`doctor.sh` 只读校验已安装
service root、入口权限、release/current 边界和宿主/集群条件；`deploy.sh` 只接受
绑定当前包 SHA、部署模式、物理目录和有效期的报告。任一层失败都保持 dry-run，
不得停止、写入、创建容器/Pod 或切换 `current`。

### 5. 以物理路径而不是文本别名验证 current

`current` 必须是位于 `<service_root>/releases/` 内的符号链接。contract test 和
运行入口都通过物理解析验证 `current` 与指定 release 的一致性，拒绝普通目录、悬空
链接、越界链接和通过链式链接逃逸的路径。Docker Compose 继续使用选定 release 的
物理绝对路径，不使用 `current` 作为 mount source。

## Risks / Trade-offs

- [Risk] 旧部署包使用 `lib/rollback`，升级时会被硬拒绝 → [Mitigation] doctor 输出明确
  的 canonical 目录迁移提示，并保留旧 release 证据，不自动删除或覆盖数据。
- [Risk] 交付包和 service root 存在同名脚本，实施人员可能从错误位置执行 → [Mitigation]
  手册分阶段标注命令路径，安装成功输出唯一的 service-root 运维路径，契约测试拒绝
  service root 根目录和 release 内的额外运维入口。
- [Risk] service-root `bin/` 更新本身可能影响运维 → [Mitigation] 将其作为稳定管理层
  通过 manifest 校验 owner、mode、checksum，并在切换 release 前运行入口和 current
  contract test。

## Migration Plan

1. 先更新 OpenSpec delta、技能原文、参考文档和 manifest/schema 说明。
2. 先写并验证失败的旧布局/错位入口测试，再实现新的静态校验和 doctor/deploy 绑定检查。
3. 更新 package contract test、current/layout test、handbook contract 和评估样例。
4. 对新交付包执行包校验、doctor 模拟和 dry-run；对旧布局只生成失败报告，不执行迁移。
5. 完成健康、回滚和 retention 相关回归后，再把变更合并到 `master`。

回滚策略：代码/规范回滚通过 Git 变更回退；客户机器上的旧 release、配置、数据和
记录不由本次变更删除。任何新结构发布失败仍按已有 `previous_release` 规则恢复，
不得选择第三个版本。
