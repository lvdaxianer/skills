# Deployment Handbook Standard

这是一份交给现场实施人员的操作手册标准。手册必须和部署包版本绑定，目标读者是没有 Linux、Docker 或 Kubernetes 经验的人员。

## 1. 手册首页必须写什么

```text
产品：<产品名>
部署包版本：<package_version>
应用版本：<application_version>
构建日期：<build_time>
支持系统/架构：<supported_os>/<architectures>
支持方式：本机直接运行 / Docker / 已有 Kubernetes 集群
预计耗时：<minutes>
权限要求：<root|sudo|namespace-admin>
技术联系人：<name/channel>
```

必须明确：Kubernetes 章节只部署已有集群，不负责创建集群；不在支持矩阵内的系统不得继续安装。

## 2. 一页快速开始

手册最前面必须给出服务根目录下的四个生命周期入口，并说明包级编排入口：

```bash
<service-root>/bin/doctor.sh    # 只检测，不安装
<service-root>/bin/start.sh     # 启动 lib 指向的精确版本
<service-root>/bin/stop.sh      # 停止精确目标
<service-root>/bin/restart.sh   # 依赖探针通过后重启

./deploy.sh       # 首次部署或升级
./rollback.sh     # 回滚上一成功发布
./uninstall.sh    # 卸载程序，数据默认保留
```

快速路径必须明确三层 preflight：先校验部署包，再运行 `<service-root>/bin/doctor.sh` 做只读现场检查，最后由 `./deploy.sh` 校验绑定报告后才允许变更。端口冲突、磁盘空间/inode 不足、权限不足或报告为 dry-run 时不得继续。

`service.sh` 至少提供以下选项：

```text
1. 查看服务状态
2. 启动服务
3. 停止服务
4. 重启服务
5. 查看最近日志
6. 查看访问地址
0. 返回
```

每个入口都必须显示包版本、`lib/html/conf` 解析出的同一个 release 或目标身份，并在操作后执行适用的健康检查。手册不得要求实施人员记忆 `systemctl`、`docker compose` 或 `kubectl` 命令。

## 3. 部署前准备清单

```text
[ ] 已拿到完整且有版本的部署包
[ ] 已核对包名、包版本和 SHA-256
[ ] 已确认服务器或集群地址
[ ] 已确认管理员/namespace 权限
[ ] 已确认数据库、缓存、对象存储等依赖
[ ] 已确认访问端口和域名/证书
[ ] 已通过端口冲突检查，且已记录监听边界和非敏感占用者摘要
[ ] 已通过磁盘空间和 inode 检查，并预留运行、日志、回滚和 retention 空间
[ ] 已通过运行用户 owner/group 及读写执行权限检查
[ ] 已确认数据备份位置
[ ] 已与客户确认部署根目录、配置、数据、日志和备份目录
[ ] 已逐项确认前端、后端、lib、conf、数据库、MinIO/对象存储和其他不可重建资源的持久化目标
[ ] Docker 已确认绝对宿主机路径；Kubernetes 已确认现有 PVC/PV、Namespace、StorageClass 和绑定状态
[ ] 已指定现场联系人和故障升级联系人
```

## 4. 每一步的固定写法

每个操作步骤 MUST 使用以下结构：

```text
目的：现在要做什么。
操作：只给复制即可执行的命令或一个明确选项。
正常现象：终端应该显示什么。
如果不正常：立即停止、不要猜测，并说明执行哪个诊断入口。
完成标志：如何确认这一步真的完成。
```

示例：

```text
目的：检查当前机器是否满足部署条件。

操作：在命令窗口复制下面一行并按回车：
<service-root>/bin/doctor.sh

正常现象：所有“必须项”显示“通过”，最后显示“可以安装”。

如果不正常：不要执行 `./deploy.sh` 或 `<service-root>/bin/restart.sh`，把诊断包路径发给项目联系人。

完成标志：没有必需项显示“不通过”，并且已完成客户目录确认。
```

### 4.1 一键 preflight 的失败边界

`<service-root>/bin/doctor.sh` 必须检查包契约、系统/架构、运行时、端口冲突、磁盘空间/inode、目录权限、内存/CPU/文件描述符/进程数、依赖、配置、已有进程/容器身份、持久化、日志和回滚空间。报告必须绑定包 SHA、部署方式、物理目录和有效期，并且只输出脱敏摘要。重启前还必须执行 required 依赖探针。

任一必需项不通过或客户确认未完成时，结果只能是 `dry-run`。一键入口不得自动杀进程、改端口、清理磁盘、修复 owner/group、修改防火墙或安装 Docker/Kubernetes；实施人员应把诊断包交给管理员或项目联系人后重跑 `<service-root>/bin/doctor.sh`。

## 5. 选择部署方式

```text
只有一台物理机/虚拟机，应用直接跑在服务器上：选择“本机直接运行”。
现场已经有正在运行的 Docker：选择“Docker”。
现场已经有人提供可连接的 Kubernetes 集群和命名空间：选择“Kubernetes”。
没有 Kubernetes 集群：不能选择 Kubernetes，安装器会停止。
```

### 本机直接运行章节

必须说明系统、架构、权限、运行时、端口、目录、服务自启动、访问地址、日志、重启、升级和回滚。优先使用包内入口；systemd 细节只作为故障排查信息。

### Docker 章节

必须说明 Docker daemon、Compose/CLI、离线镜像导入或 Registry、端口、持久化挂载、日志、容器恢复、重启、升级和回滚。服务根目录的 `lib`、`html`、`conf` 与 `rollback` 同级，前三者是指向同一个 release 对应目录的软链接；release 中只保存增量文件，镜像默认文件继续生效。必须先展示默认资源确认表；前端、后端、lib、html、conf 使用客户确认的绝对宿主机 release 路径作为只读增量边界，数据库和 MinIO/对象存储使用独立数据路径。离线部署要明确写“不要执行 docker pull”。

### Kubernetes 章节

必须说明只支持已有集群，如何验证 context、Namespace、权限、镜像、ConfigMap/Secret、PVC/PV、StorageClass、绑定状态、服务暴露和 rollout。服务根目录的 `lib`、`html`、`conf` 与 `rollback` 同级，前三者共同选择一个 release；覆盖目录可以为空，空目录使用镜像默认资源，有内容时只作为只读增量 extension point。数据库和 MinIO/对象存储必须有独立 PVC/PV 或外部托管证据。检测不到集群、PVC/PV 或绑定状态时必须停止，不使用 hostPath，并给出平台管理员需要提供的清单。

### 独立 Nginx 前端章节

本章节只适用于由 Nginx 直接提供静态文件的前端模块，不管理后端 API、数据库或后端进程。
Nginx 部署目录由客户确认，手册从该目录的 `html/` 开始，不要求实施人员理解或修改更前面的路径：

```text
<nginx-root>/html/
├── factory -> releases/factory/<release-id>
└── releases/factory/<release-id>/
    ├── index.html
    ├── assets/
    ├── release-manifest.json
    └── checksums.sha256
```

前端固定通过 `/factory/` 访问，`/factory` 必须跳转到 `/factory/`。只有部署配置明确声明
`default_module=factory` 时，根路径 `/` 才跳转到 `/factory/`；否则保持既有根路径行为。
Nginx 固定使用 `html/factory`，History 路由回退到同一 release 的 `index.html`，缺失静态
资源必须返回 `404`。构建产物的 base/public path 必须为 `/factory/`。

目的：确认前端发布目录和活动版本是可审计的。

操作：运行 `service-deploy/scripts/frontend-nginx-contract-test.sh --html-root <nginx-root>/html --release-id <release-id>`。

正常现象：显示活动链接、manifest、checksum 和资源引用均通过，并且目标 release 与
`html/factory` 的物理解析结果一致。

如果不正常：立即停止，不要按“最新目录”猜版本，不要手工补文件；保留诊断输出并联系发布负责人。

完成标志：契约校验通过，`nginx -t` 通过，`/factory/`、深层路由和静态资源验收通过。

目的：发布或回滚静态前端。

操作：使用前端包提供的 `deploy.sh` 或 `rollback.sh`；脚本必须在锁内写入新 release、原子切换
`html/factory`，执行 `nginx -t`，并在 systemd 管理 Nginx 时执行 `systemctl reload nginx.service`。

正常现象：旧 release 保留，新 release 目录不可变，HTTP 验收通过。

如果不正常：回切记录的精确 release 并重新执行 `nginx -t`、reload 和完整验收；不要完整重启
Nginx，不要选择未记录或第三个版本。

完成标志：记录中包含 release ID、目标物理路径、manifest/checksum、验收结果和回滚目标。

## 6. 配置和客户目录确认

手册必须用表格解释配置：用途、是否必填、示例、默认值、校验规则和安全说明。密码不写入手册、不回显、不进入日志；实施人员不应直接编辑 `.env`、YAML 或 JSON。

安装器必须展示：

```text
程序/release 根目录：<physical path>
配置目录：<physical path>
数据目录：<physical path>
日志目录：<physical path>
备份目录：<physical path>
```

路径必须和客户确认表一致。输入 `CONFIRM-DIRECTORY` 前不得写入或停止现有服务。普通升级不得静默改变部署根目录。

## 6.1 资源持久化确认

在执行任何部署动作前，实施人员必须把以下表格逐项交给客户确认：

| 资源 | 默认状态 | Docker 目标 | Kubernetes 目标 | 是否允许覆盖 |
| --- | --- | --- | --- | --- |
| 前端 | 镜像内有默认值 | 宿主机绝对路径 | 现有 PVC/PV | 是，独立 extension point |
| 后端 | 镜像内有默认值 | 宿主机绝对路径 | 现有 PVC/PV | 是，独立 extension point |
| lib | 镜像内有默认值 | 宿主机 release 绝对路径 | 现有 PVC/PV | 是，release 增量 extension point |
| html | 镜像内有默认值 | 宿主机 release 绝对路径 | 现有 PVC/PV | 是，release 增量 extension point |
| conf | 镜像可有默认值 | 宿主机 release 绝对路径 | 现有 PVC/PV | 是，release 增量 extension point |
| 数据库数据 | 不依赖镜像默认值 | 独立宿主机数据路径 | 独立 PVC/PV | 不适用，必须可恢复 |
| MinIO/对象存储数据 | 不依赖镜像默认值 | 独立宿主机数据路径 | 独立 PVC/PV | 不适用，必须可恢复 |

客户未确认某一行时，只执行 ./doctor.sh 并输出“未完成持久化确认”，不得执行 ./deploy.sh、停止服务、创建容器或创建 Pod。实施人员不手改 YAML/JSON；由入口脚本收集确认并写入部署记录。

## 7. 安装成功验收

```text
[ ] 安装器显示“安装成功”
[ ] 包版本和应用版本正确
[ ] 服务状态正常
[ ] 浏览器/客户端可以访问
[ ] 登录或核心业务操作成功
[ ] 数据可以保存并重新读取
[ ] 服务重启后自动恢复
[ ] 日志目录可以找到
[ ] 数据和备份位置已交接
[ ] 已记录当前 release_id
[ ] 已确认回滚入口可用
```

进程存在、容器为 running、Actuator `UP` 或 Pod 为 Ready 都不能单独作为最终验收。

## 8. 升级、重启、回滚和卸载

- 升级：核对包版本和 SHA-256 → 执行 `<service-root>/bin/doctor.sh` → 客户目录确认 → 执行 `./deploy.sh` → 按验收单验收。
- 重启：执行 `<service-root>/bin/restart.sh`；如果由 systemd 管理，脚本先执行依赖探针，再调用 `systemctl restart <service_name>.service`，最后等待状态和健康检查。
- 回滚：停止继续操作 → 执行 `./rollback.sh` → 等待上一成功版本健康 → 重新执行验收；禁止自行猜 release。
- 独立 Nginx 前端回滚：执行 `./rollback.sh <recorded-release-id>` → `nginx -t` →（systemd 管理时）`systemctl reload nginx.service` → 重新验收 `/factory/`、深层路由、静态资源和缺失资源 `404`；静态资源发布不执行完整 Nginx 重启。
- 卸载：执行 `./uninstall.sh` → 二次确认是否保留数据 → 核对程序、配置、数据、日志和备份处理结果。

如果新版本和记录的 previous release 都无法通过健康检查，必须停止、保留证据并联系负责人，不得选择第三个版本尝试。

## 9. 故障排查和交接

故障章节按现象组织：权限不足、端口冲突、磁盘空间/inode 不足、Docker 未启动、镜像导入失败、Kubernetes 不可达、依赖探针失败、数据库连接失败、健康检查失败、升级失败、回滚失败。每种现象都要写停止条件、`<service-root>/bin/doctor.sh` 操作、预期输出和联系路径。不得自动杀进程或要求实施人员用宽泛命令修复。

交接时提供以下非敏感信息：

```text
部署包版本、应用版本、部署方式、release_id、部署根目录、访问地址、端口、日志目录、备份位置、诊断包路径、部署时间和实施人员。
```

不要提供密码、Token、私钥或完整敏感连接串。
