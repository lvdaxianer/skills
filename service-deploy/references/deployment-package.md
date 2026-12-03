# Deployment Package Contract

这是面向交付方的部署包标准。部署包不是单独的 JAR、镜像或 YAML 文件，而是包含版本身份、模式材料、运行时闭包、操作入口、文档和验证证据的完整交付单元。

## 1. 交付包身份

包文件名 MUST 使用：

```text
<service-name>-package-<package-version>-<YYYYMMDD>-<architecture>.tar.gz
```

禁止使用 `latest.zip`、`final.tar.gz`、`正式版.zip` 等不可追溯名称。包版本、应用版本和服务器发布 ID 是三个不同字段：

| 身份 | 作用 | 来源 |
| --- | --- | --- |
| `package_version` | 交付包不可变版本 | 构建发布流程 |
| `application_version` | 包内程序版本 | 应用构建产物 |
| `release_id` | 客户机器上的一次发布 | 部署锁和 sequence.state |

包内 `package-manifest.json` MUST 记录包版本、应用版本、构建时间、源码提交号、支持系统、CPU 架构、支持模式、离线能力、权限、端口、迁移提示、入口、每个文件的 SHA-256、模式 payload、默认持久化资源目录和 `preflight` 契约。资源目录至少包含前端、后端、lib、conf、数据库、MinIO/对象存储，并标记镜像默认值、容器扩展路径、只读属性、覆盖许可、备份要求和“必须客户确认”。

## 1.1 一键部署 preflight 契约

`preflight` MUST 声明通用检查、所支持模式检查、端口冲突策略、目标路径最小可用字节和 inode、owner/group/模式/读写执行能力、内存/CPU/文件描述符/进程数、依赖探针和回滚空间。构包校验只检查这些字段是否完整、安全且可解析；目标机的端口冲突、实际磁盘空间/inode、权限和依赖连通性由 `<service-root>/bin/doctor.sh` 只读检查。

构包校验、doctor 和 deploy 的关系必须固定为：

```text
package-contract-test.sh  ->  <service-root>/bin/doctor.sh  ->  ./deploy.sh
       静态事实                 现场事实          变更门禁
```

缺少 preflight、端口冲突、空间/inode、权限、依赖探针或报告绑定时，安装器只能输出 dry-run，不得停止、写入、创建容器/Pod 或切换 `lib`。

## 2. 推荐目录

```text
deploy-package/
├── deploy.sh
├── service.sh
├── doctor.sh
├── rollback.sh
├── uninstall.sh
├── package-manifest.json
├── checksums.sha256
├── docs/
│   ├── 00-开始部署.md
│   ├── 01-部署方式怎么选.md
│   ├── 02-本机直接运行.md
│   ├── 03-Docker部署.md
│   ├── 04-Kubernetes部署.md
│   ├── 升级.md
│   ├── 回滚.md
│   ├── 卸载.md
│   ├── 故障排查.md
│   └── 交付验收单.md
├── modes/
│   ├── vm/
│   │   ├── runtime/
│   │   ├── service/
│   │   └── scripts/
│   ├── docker/
│   │   ├── image.tar
│   │   ├── compose.yaml
│   │   └── scripts/
│   └── kubernetes/
│       ├── manifests/
│       ├── values.example.yaml
│       └── scripts/
└── app/
    ├── application/
    ├── config.schema.json
    ├── health/
    └── smoke/

# 安装到服务根目录后的稳定运行入口
service-root/bin/
├── start.sh
├── stop.sh
├── restart.sh
└── doctor.sh
```

如果某个模式不在包的支持矩阵中，manifest MUST 明确列出不支持原因；不能留下看起来可用但未验证的半套目录。

## 3. 三种模式必须准备的内容

### 本机直接运行

- 应用完整文件和 SHA-256。
- 已验证的运行时，或包内可离线使用的运行时。
- systemd unit 或明确的 manual-foreground/manual-background 生命周期材料。
- 外置配置模板、数据目录初始化、日志目录和备份说明。
- status、readiness、liveness、启动日志和业务 smoke 检查。
- 重启恢复、升级和回滚脚本。

### Docker

- 已验证的 immutable release tag。
- `registry` 模式的 manifest digest，或 `local-daemon`/`archive` 模式的 local image ID。
- 离线 `docker save` 归档及 SHA-256，或已验证 Registry 信息。
- 渲染后的 Compose/CLI 清单，使用 `rollback/releases/<release-id>/{lib,html,conf}` 的物理绝对路径，不使用根软链接解析挂载源。
- 默认资源持久化确认表：前端、后端、`lib`、`conf`、数据库、MinIO/对象存储、索引和其他不可重建资源逐项确认。
- 持久化挂载 manifest：客户确认的绝对宿主机路径、容器路径、用途、只读、备份和恢复方法；release 的 `lib/`、`html/`、`conf/` 增量目录可以为空但必须存在于清单。
- release-bound `lib/html/conf` delta、override_chain、文件校验和和加载顺序。
- 离线/受限出网启动、容器身份、健康和业务 smoke 证据。

### Kubernetes

- 已有集群的接入前置说明；本包不安装 Kubernetes。
- Namespace、权限、镜像来源、ConfigMap/Secret 输入、持久化存储和服务暴露声明。
- 默认资源持久化确认表：前端、后端、`lib`、`conf`、数据库、MinIO/对象存储、索引和其他不可重建资源逐项选择 PVC/PV 或 external-managed。
- 现有 PVC/PV、StorageClass、容量、访问模式、绑定检查、备份和恢复证据；禁止以 `hostPath` 作为缺失存储的替代。
- Deployment/Service/Ingress/探针/资源限制等 manifest 或 Helm values。
- 离线镜像导入或私有仓库方案。
- rollout、readiness、业务 smoke、升级和回滚检查。
- `kubectl` context 和 namespace 防误操作检查。

Docker/Kubernetes 的 release 目录统一使用以下结构，三个根链接必须选择同一个 release：

```text
<service-root>/
├── lib -> rollback/releases/<release-id>/lib
├── html -> rollback/releases/<release-id>/html
├── conf -> rollback/releases/<release-id>/conf
├── data/
├── bin/
└── rollback/releases/<release-id>/
    ├── lib/                         # 仅本次增量文件
    ├── html/                        # 仅本次增量文件
    ├── conf/                        # 仅本次增量文件
    ├── release-manifest.json
    └── checksums.sha256
```

容器只读加载 release 的增量目录，并继续使用镜像内未被覆盖的默认文件；不得把整棵
外部目录挂载到 `/app`、`/app/bin` 或用一个外部目录完全遮蔽镜像默认资源。Docker 使用
客户确认的宿主机物理 release 路径，Kubernetes 使用已存在的 PVC/PV 或声明的
ConfigMap/Secret extension point，禁止 `hostPath`。

## 4. 构包和交付前验证

1. 锁定源码提交、应用版本、包版本、系统和架构支持矩阵。
2. 生成包目录、manifest、checksums 和文档。
3. 运行 `scripts/package-contract-test.sh <package-root>`。
4. 在干净的支持系统上执行 `<service-root>/bin/doctor.sh`，验证端口冲突、磁盘空间/inode、权限、依赖探针和资源结果，再执行首次部署、重启、验收、升级和回滚。
5. 在 Docker 模式验证离线镜像导入；在 Kubernetes 模式验证已有集群和 namespace 权限。
6. 检查失败发布是否保留证据，检查数据目录和客户目录是否未被误写。
7. 发布包文件、SHA-256、适用手册和交付验收单；禁止只发程序文件。

## 4.1 资源持久化确认门禁

包内必须提供可打印的资源确认表。默认至少包含以下行：

| 资源 | 镜像是否有默认值 | 客户必须确认的目标 | 默认覆盖方式 |
| --- | --- | --- | --- |
| 前端 | 是 | Docker 宿主机绝对路径 / Kubernetes PVC/PV | release `html/` 增量 extension point，只读 |
| 后端 | 是 | Docker 宿主机绝对路径 / Kubernetes PVC/PV | release backend 增量 extension point，只读 |
| `lib` | 是 | Docker 宿主机绝对路径 / Kubernetes PVC/PV | release `lib/` 增量 extension point，只读 |
| `conf` | 可以有 | Docker 宿主机绝对路径 / Kubernetes PVC/PV | release `conf/` 增量 extension point，只读 |
| 数据库数据 | 通常没有 | 独立宿主机路径/PVC/PV 或外部数据库 | 独立可写数据挂载 |
| MinIO/对象存储数据 | 通常没有 | 独立宿主机路径/PVC/PV 或外部对象存储 | 独立可写数据挂载 |
| 索引/其他不可重建数据 | 按服务声明 | 独立宿主机路径/PVC/PV 或 external-managed | 按清单声明 |

每一行都必须记录决定、确认人、确认时间、备份策略、恢复步骤和记录路径。未确认不得执行停止、写入、容器/Pod 创建或 `lib` 切换；只能输出 dry-run。

## 5. 包内禁止内容

- 生产密码、Token、私钥和真实连接串。
- 研发机器绝对路径、实时 `conf/`、日志、release records 或客户数据。
- 启动时联网下载或安装依赖的脚本。
- 仅有 `latest` 的镜像身份。
- 要求实施人员直接编辑复杂 YAML、JSON 或 shell 环境文件的隐式步骤。
- 没有 owner、权限、备份和恢复策略的持久化目录。

## 6. 目录确认要求

`deploy.sh` 必须在任何停止、创建目录、写入配置或导入镜像前显示并确认：

```text
部署根目录：________________
配置目录：__________________
数据目录：__________________
日志目录：__________________
备份目录：__________________
运行账号：__________________
服务端口：__________________
最小磁盘空间/inode：_________
目录 owner/group/权限：_______
```

部署根目录是最终物理 `service_root`，不得自动追加 `service_name`。`/opt` 只能是待客户确认的建议值。确认结果和物理路径 MUST 写入部署记录。
