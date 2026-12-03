# Docker/Kubernetes 增量持久化目录标准

本标准明确 Docker 和 Kubernetes 如何保存 `lib`、`html`、`conf` 的增量内容。它不把
这些资源定义成整目录替换，也不改变 `data/` 的业务持久化边界。

## 1. 统一服务根目录

`<service-root>` 是客户确认的完整绝对目录，不能再拼接 `service_name`：

```text
<service-root>/
├── lib -> rollback/releases/<release-id>/lib
├── html -> rollback/releases/<release-id>/html
├── conf -> rollback/releases/<release-id>/conf
├── data/
│   ├── logs/
│   ├── records/
│   └── run/                  # 临时运行状态，不作为持久化事实来源
├── bin/
│   ├── start.sh
│   ├── stop.sh
│   ├── restart.sh
│   └── doctor.sh
└── rollback/
    ├── releases/
    │   └── <release-id>/
    │       ├── lib/          # 仅本次增量文件
    │       ├── html/         # 仅本次增量文件
    │       ├── conf/         # 仅本次增量文件
    │       ├── release-manifest.json
    │       ├── override-manifest.json
    │       └── checksums.sha256
    ├── deploy.lock
    └── sequence.state
```

`lib`、`html`、`conf` 必须是软链接，并且三者必须解析到同一个 `<release-id>`。发布和回滚
必须在锁内校验并切换三个链接；不能只切换 `lib`，留下旧的 `html` 或 `conf`。

## 2. 增量覆盖语义

- 镜像中的 `lib`、`html`、`conf` 是默认资源。
- release 中对应目录只保存新增或替换文件，不复制完整默认目录。
- 当前 release 的增量优先于旧 release 增量，旧增量优先于镜像默认资源。
- 空的 `lib/`、`html/` 或 `conf/` 合法，表示该资源继续使用镜像默认值。
- 每个文件必须有相对路径、覆盖模式、原因、兼容性说明和 SHA-256。
- 不允许使用 `<service-root>/overrides/` 这种全局共享目录。
- 不允许把增量目录整体挂到 `/app`、`/app/bin` 或直接遮蔽镜像默认目录。

推荐的 runtime extension point：

```text
/app/overrides/layers/00/lib
/app/overrides/layers/00/html
/app/overrides/layers/00/conf
```

`00` 是当前 release，`01` 是上一层，数字越小优先级越高；最终未命中的文件从镜像
默认目录读取。运行时适配器必须明确声明 JAR classpath、静态文件 overlay 和配置合并规则。

## 3. Docker

Docker 的挂载源必须是客户确认后的 release 物理路径：

```yaml
volumes:
  - /service-root/rollback/releases/<release-id>/lib:/app/overrides/layers/00/lib:ro
  - /service-root/rollback/releases/<release-id>/html:/app/overrides/layers/00/html:ro
  - /service-root/rollback/releases/<release-id>/conf:/app/overrides/layers/00/conf:ro
```

要求：

1. 只读挂载，挂载源必须落在 `rollback/releases/<release-id>/{lib,html,conf}`。
2. Compose 必须使用已解析的物理路径，不能把根 `lib/html/conf` 软链接当成隐式动态挂载源。
3. 新增增量必须创建新 release、更新 `override_chain`、重建/重启容器并完成健康检查。
4. Docker 数据库、对象存储、业务数据和日志仍使用独立的持久化路径。
5. 旧 release 仍被当前链接、上一版本、失败记录或 override chain 引用时不得清理。

## 4. Kubernetes

Kubernetes 使用已有 PVC/PV、ConfigMap 或 Secret 提供增量输入，禁止 `hostPath`、匿名卷
和 Pod writable layer 作为唯一数据来源。PVC/PV 或配置资源必须记录 Namespace、名称、
StorageClass、容量、访问模式、备份和恢复证据。

`lib/html/conf` 的增量只读挂载到独立 extension point；镜像默认资源仍保留。Kubernetes
发布记录必须绑定精确 release ID、镜像 digest、PVC/PV、ConfigMap/Secret 引用和
`override_chain`。升级和回滚必须同时恢复三个选择器和 workload identity。

## 5. 禁止事项

- 禁止用一个空目录挂载覆盖镜像目录后再声称“使用镜像默认值”。
- 禁止用 `latest`、目录排序或宽泛 label selector 猜测活动版本。
- 禁止修改旧 release 的 `lib/html/conf` 文件；只能创建新 release。
- 禁止把 `rollback`、部署记录或密钥放进容器 writable layer。
- 禁止 Kubernetes 缺 PVC/PV 时退回 `hostPath` 或 Docker。
