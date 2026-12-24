# Commit Message Full Examples

> Long-form examples referenced by SKILL.md for body/footer, HEREDOC, co-author, OpenSpec, and commit splitting. Back to [SKILL.md](../SKILL.md).

## Full-Style Commit Example

### Example

```
✨ feat(auth): add JWT token validation

Previously the application allowed unauthenticated access to user profile endpoints, which was a security vulnerability.

This commit adds complete authentication middleware:
- Validate JWT tokens on all protected routes
- Implement token refresh logic
- Add rate limiting to prevent brute-force attacks
- Verify token expiration times
- Extract user claims from payloads
- Attach user context to the request object
- Handle refresh token rotation

Refs: auth token validation
```

## Body Example

Good body example:
```
Previously the application allowed unauthenticated access to user profile endpoints, which was a security vulnerability.

This commit adds complete authentication middleware:
- Validate JWT tokens on all protected routes
- Implement token refresh logic
- Add rate limiting to prevent brute-force attacks
```

## Footer Examples

Examples:
```
Refs: OpenSpec CHG-001 task T1
```

```
BREAKING CHANGE: the /users API endpoint now requires authentication
Refs: security enhancement
```

```
Fixes: #123
Refs: bug fix for authentication
```

## Git HEREDOC Command Example

```bash
git commit -m "$(cat <<'EOF'
✨ feat(auth): add JWT token validation

Previously the application allowed unauthenticated access to user profile endpoints, which was a security vulnerability.

This commit adds complete authentication middleware:
- Validate JWT tokens on all protected routes
- Implement token refresh logic
- Add rate limiting to prevent brute-force attacks

Refs: auth token validation
EOF
)"
```

## Co-Authored-By Format (When Collaborating with Claude)

When Claude Code helps write the code, include in the commit footer:

```
Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
```

Full example:
```
✨ feat(auth): add JWT token validation

Previously the application allowed unauthenticated access to user profile endpoints, which was a security vulnerability.

This commit adds complete authentication middleware, including JWT validation, token refresh, and rate limiting.

Co-Authored-By: Claude Opus 4.7 <noreply@anthropic.com>
Refs: auth token validation
```

## OpenSpec Integration

When a commit belongs to a task in an OpenSpec change, include traceability in the footer:

```
Refs: OpenSpec <change-name> task <task-id>
```

Example:
```
✨ feat(order): implement payment module

The payment module needs to integrate WeChat Pay and Alipay, covering payment callbacks, order status updates, and retry logic on payment failure.

This commit completes the WeChat Pay integration, including:
- WeChat Pay SDK integration
- Payment request signature verification
- Payment callback endpoint
- Order status synchronization

Refs: OpenSpec order-system-refactor task T1
```

## Commit Splitting Guidelines

When a commit would bundle multiple independent changes, split it into separate commits:

**Bad practice** (mixing unrelated changes):
```
✨ feat: add user authentication and order export

Added JWT authentication middleware and also implemented order export to Excel.
```

**Good practice** (split independent commits):
```
Commit 1:
✨ feat(auth): add JWT token validation

Implement JWT authentication middleware with token validation, refresh, and rate limiting.

Refs: auth enhancement

---

Commit 2:
✨ feat(order): add order export

Implement order export to Excel with filtering, pagination, and async tasks.

Refs: order export feature
```
