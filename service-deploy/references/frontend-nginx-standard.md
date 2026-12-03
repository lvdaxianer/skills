# Nginx 前端静态模块标准

本规范只管理 Nginx 下的前端静态模块，不管理后端 API、数据库或后端进程。Nginx 部署目录的绝对前缀由现场确认，本规范从该目录下的 `html/` 开始生效。

## 1. 固定目录契约

以 `<nginx-root>` 表示客户确认的 Nginx 部署目录：

```text
<nginx-root>/html/
├── factory -> releases/factory/<release-id>
└── releases/
    └── factory/
        ├── factory-20261203153000-v1.2.0-001/
        │   ├── index.html
        │   ├── assets/
        │   ├── release-manifest.json
        │   └── checksums.sha256
        └── factory-20261204100000-v1.2.1-002/
```

强制规则：

- 活动入口固定为 `<nginx-root>/html/factory`。
- 活动入口必须是软链接，且只能指向 `<nginx-root>/html/releases/factory/<release-id>`。
- 版本目录必须与 `factory` 同级，通过 `html/releases/factory/` 管理。
- 不允许使用 `factory/releases/`、`latest`、`current` 或按目录排序选择版本。
- 版本目录发布后只读，不允许原地替换、补文件或删除文件。
- Nginx 配置固定指向 `html/factory`，不得在每次发布时改成具体 release 路径。

## 2. Release ID 和发布清单

Release ID 使用：

```text
factory-<YYYYMMDDHHmmss>-<version-or-git-short-sha>-<three-digit-sequence>
```

例如：

```text
factory-20261203153000-v1.2.0-001
```

每个 release 必须包含：

```text
release-manifest.json
checksums.sha256
```

`release-manifest.json` 至少记录：

- `module=factory`
- `release_id`
- `public_base_path=/factory/`
- 前端应用版本
- Git commit 或 `manual`
- 构建时间
- `artifact_type=static-frontend`
- 是否声明 `default_module=factory`

记录中不得出现密码、Token、私钥、环境值或完整敏感连接串。可参考 [frontend-release-manifest.schema.json](frontend-release-manifest.schema.json)。

## 3. 前端构建产物

Release 只允许包含已经构建完成的静态文件：

```text
index.html
assets/*.js
assets/*.css
assets/*.{png,jpg,svg,webp,ico,woff,woff2}
manifest.webmanifest
favicon.ico
release-manifest.json
checksums.sha256
```

发布包不得包含：

- 前端源码和测试源码
- `node_modules/`
- 构建缓存和临时文件
- `.env`、密钥、证书和私钥
- 后端配置、连接串和开发环境地址
- 越界软链接
- 未经声明的 `.map` 文件

构建产物的 `base`、`publicPath` 或同等配置必须是 `/factory/`。禁止引用 `localhost`、开发服务器、机器绝对路径或脱离 `/factory/` 的静态根路径。

## 4. Nginx 访问规则

Nginx 的静态根目录应保持稳定，示例：

```nginx
location = /factory {
    return 308 /factory/;
}

location ^~ /factory/assets/ {
    root <nginx-root>/html;
    try_files $uri =404;
    add_header Cache-Control "public, max-age=31536000, immutable" always;
}

location = /factory/index.html {
    root <nginx-root>/html;
    add_header Cache-Control "no-cache, must-revalidate" always;
}

location /factory/ {
    root <nginx-root>/html;
    try_files $uri $uri/ /factory/index.html;
}
```

规则要求：

- `/factory` 必须跳转到 `/factory/`。
- `/factory/` 返回当前 release 的 `index.html`。
- 前端 History 路由可以回退到同一 release 的 `index.html`。
- 缺失的 JS、CSS、字体、图片等静态资源必须返回 `404`，不能回退成 HTML。
- 本规范不定义后端 API，也不能用前端 fallback 吞掉其他路径的请求。
- 只有部署配置明确声明 `default_module=factory` 时，`/` 才允许跳转到 `/factory/`。
- 未声明默认模块时，不能擅自改变 `/` 的既有行为。

## 5. 缓存和压缩

缓存规则：

| 内容 | 要求 |
| --- | --- |
| `index.html` | `no-cache` 或等效重新验证策略 |
| 带内容 hash 的 JS/CSS/图片/字体 | 长期缓存并使用 `immutable` |
| 不带 hash 的静态资源 | 不得设置长期 immutable 缓存 |
| 发布清单和 checksum | 不得公开访问 |

JS、CSS、图片和字体应使用内容 hash 命名，例如 `app.8f31c2.js`。gzip 是基础压缩能力；Brotli 在 Nginx 已安装对应模块时可以启用，但模块缺失不能阻塞发布。

## 6. 安全边界

Nginx 配置必须：

- 关闭目录浏览。
- 拒绝 `.git`、`.env`、私钥、证书、release manifest 和 checksum 的公开访问。
- 生产环境默认拒绝公开 `.map` 源码映射文件。
- 返回正确的 `Content-Type`。
- 适用时启用 `X-Content-Type-Options: nosniff` 和合理的 `Referrer-Policy`。
- HTTPS 场景按安全策略启用 HSTS。
- 不允许前端包覆盖 Nginx 主配置、TLS 配置或其他模块配置。

前端包发布前必须扫描密码、Token、私钥、连接串、开发地址和本地路径；错误输出只能包含脱敏字段名和证据路径。

## 7. 发布流程

发布必须在 `html/releases/factory/` 范围内持有独占锁，避免并发发布。流程如下：

```text
构建产物准备
  → 写入临时目录
  → 校验目录边界、index.html、资源引用、manifest 和 checksum
  → 校验 Nginx 配置
  → 移入 html/releases/factory/<release-id>
  → 原子切换 html/factory
  → nginx -t
  → 平滑 reload Nginx
  → 执行前端 HTTP 验收
```

前端发布不得直接覆盖活动目录。若 Nginx 由 systemd 管理，只允许使用精确的 `nginx.service`：

```text
nginx -t
systemctl reload nginx.service
```

静态文件更新不需要完整重启 Nginx。Nginx 配置测试、reload 或验收失败时，必须把 `html/factory` 恢复到旧的精确 release，再次执行配置测试和 reload。

## 8. 验收门禁

只有以下检查全部通过，release 才能标记为成功：

- `html/factory` 物理目标等于预期 release。
- manifest 的 release ID、模块和访问前缀与路径一致。
- checksum 校验通过。
- `nginx -t` 通过。
- `/factory/` 返回 `200`。
- `/factory/index.html` 返回 `200` 和正确的内容类型。
- 至少一个 JS/CSS/图片/字体资源返回 `200`。
- 一个前端深层路由正确返回 `index.html`。
- 不存在的静态资源返回 `404`。
- 页面版本标识与目标 release 一致。
- 没有异常 5xx 或错误版本资源。

仅软链接存在、Nginx 进程运行或首页返回 `200`，都不能单独证明发布成功。

## 9. 回滚和保留

回滚只接受记录过的精确 `release-id`：

```text
切回 html/factory
  → nginx -t
  → reload nginx.service
  → 重新执行完整前端验收
```

默认保留最近 5 个成功版本，同时保护：

- 当前 release
- 上一个成功 release
- 失败 release
- 未验证 release
- 发布记录仍引用的 release

清理必须先执行 `retention preview`，确认精确删除集合后才能 `retention apply`。不得删除活动入口目标、回滚目标或未确认的目录。

## 10. 操作入口

前端模块不单独启动或停止进程，Nginx 才是运行时。前端发布工具至少提供：

```text
deploy.sh       # 发布或升级 factory
rollback.sh     # 回滚到明确 release
doctor.sh       # 只读检查目录、链接、清单和 Nginx 配置
retention.sh    # 预览或清理旧 release
```

这些入口只管理前端静态资源和 Nginx reload，不负责后端 API、数据库、后端进程或防火墙。
