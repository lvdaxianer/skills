# Database and Git Commit Examples

## SQL Query Examples

```sql
-- Correct: parameterized with LIMIT and uppercase keywords
SELECT id, name FROM `users` WHERE `id` = ? LIMIT 10;

-- Wrong: string concatenation into SQL (injection risk)
SELECT * FROM users WHERE id = " + userId
```

## Git Commit Convention Example

Commit messages follow the `commit` skill: Chinese Conventional Commits with an emoji prefix and non-empty body/footer.

```bash
git commit -m "$(cat <<'EOF'
✨ feat(auth): 添加用户登录功能

实现基于 JWT 的用户认证流程，包含登录校验与 token 签发。
关联 issue: #123

Co-Authored-By: Claude <noreply@anthropic.com>
Refs: auth login feature
EOF
)"
```
