# 统一服务根目录设计

## 结论

安装后的唯一操作入口是 `<service_root>/bin/`。该目录同时包含五个管理脚本和四个生命周期脚本；`releases/<release-id>/` 只存版本运行材料，不再放 `bin/` 运行脚本。`lib` 是唯一活动版本软链接，固定指向 `releases/<release-id>/lib`；根级 `current` 不再创建或依赖。

交付包不再区分“部署包”和“交付包”：统一为 `deploy-package/`。包根只提供一次性 `install.sh`，安装后的九个脚本作为 `app/bin/` 材料安装到 service root；日常操作不能回到包目录。

VM、Docker、Kubernetes 共享逻辑目录：`bin`、`lib`、`releases`、`conf`、`data`、`logs`、`run`、`release-records`。VM 使用确认的绝对主机目录，Docker 使用确认的主机路径或 volume，Kubernetes 使用已存在并绑定的 PVC/PV；三者都禁止静默降级。

## 关键决策

1. 用同一 service-root `bin/` 承载管理和生命周期脚本，消除三层 shell 入口的歧义。
2. 用 `lib` 替代 `current` 作为唯一 selector，并用同目录临时链接 + rename 原子切换。
3. 保留不可变 release 和外置持久化边界；retention 保护 `lib` 当前目标和 `previous_release`。
4. 先只读迁移预览，门禁通过后才安装入口、切换 `lib` 和操作服务；失败保持原运行版本。

## 验证策略

- layout contract：九个入口、无 root 重复入口、无 release/bin、`lib` 目标边界、禁止 `current`。
- package contract：包根只有 `install.sh`，manifest/schema 与 `app/bin`、service layout 一致。
- lifecycle/restart：`service.sh` facade 解析 `lib` 并调用同目录 helper，依赖失败不停止服务。
- persistence：VM/Docker/K8s 逻辑路径一致；K8s PVC/PV 缺失或出现 `hostPath` 时硬失败。
- retention：保护 `lib` 当前目标、previous、失败和未验证 release，只删除 releases 内安全候选。
- docs/evals：入口命令、迁移边界、三模式持久化说明与测试契约一致。
