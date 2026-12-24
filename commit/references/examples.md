# Commit Message Full Examples

> Long-form examples referenced by SKILL.md for body/footer, HEREDOC, co-author, OpenSpec, and commit splitting. Back to [SKILL.md](../SKILL.md).

## Full-Style Commit Example

### Example

```
✨ feat(auth): 添加 JWT token 验证

之前应用允许未认证访问用户 profile 端点，存在安全漏洞。

本次提交添加完整的认证中间件：
- 在所有受保护路由上验证 JWT token
- 实现 token 刷新逻辑
- 添加速率限制防止暴力破解
- 验证 token 过期时间
- 从 payload 提取用户 claims
- 将用户上下文添加到 request 对象
- 处理 refresh token 轮换

Refs: auth token validation
```

## Body Example

Good body example:
```
之前应用允许未认证访问用户 profile 端点，存在安全漏洞。

本次提交添加完整的认证中间件：
- 在所有受保护路由上验证 JWT token
- 实现 token 刷新逻辑
- 添加速率限制防止暴力破解
```

## Footer Examples

Examples:
```
Refs: OpenSpec CHG-001 task T1
```

```
BREAKING CHANGE: API 端点 /users 现在需要认证
Refs: security enhancement
```

```
Fixes: #123
Refs: bug fix for authentication
```

## Git HEREDOC Command Example

```bash
git commit -m "$(cat <<'EOF'
✨ feat(auth): 添加 JWT token 验证

之前应用允许未认证访问用户 profile 端点，存在安全漏洞。

本次提交添加完整的认证中间件：
- 在所有受保护路由上验证 JWT token
- 实现 token 刷新逻辑
- 添加速率限制防止暴力破解

Refs: auth token validation
EOF
)"
```

## ## Co-Authored-By Format (When Collaborating with Claude)

When Claude Code helps write the code, include in the commit footer:

```
Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
```

Full example:
```
✨ feat(auth): 添加 JWT token 验证

之前应用允许未认证访问用户 profile 端点，存在安全漏洞。

本次提交添加完整的认证中间件，包含 JWT 验证、token 刷新、速率限制等。

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
Refs: auth token validation
```

## ## OpenSpec Integration

When a commit belongs to a task in an OpenSpec change, include traceability in the footer:

```
Refs: OpenSpec <change-name> task <task-id>
```

Example:
```
✨ feat(order): 实现支付模块

支付模块需要集成微信支付和支付宝支付，包含支付回调处理、订单状态更新、支付失败重试逻辑。

本次提交完成微信支付集成，包括：
- 微信支付 SDK 接入
- 支付请求签名验证
- 支付回调接口
- 订单状态同步

Refs: OpenSpec 订单系统重构 task T1
```

## ## Commit Splitting Guidelines

When a commit would bundle multiple independent changes, split it into separate commits:

**Bad practice** (mixing unrelated changes):
```
✨ feat: 添加用户认证和订单导出功能

添加了 JWT 认证中间件，同时实现了订单导出 Excel 功能。
```

**Good practice** (split independent commits):
```
Commit 1:
✨ feat(auth): 添加 JWT token 验证

实现 JWT 认证中间件，包含 token 验证、刷新、速率限制。

Refs: auth enhancement

---

Commit 2:
✨ feat(order): 添加订单导出功能

实现订单导出 Excel，包含筛选、分页、异步任务。

Refs: order export feature
```
