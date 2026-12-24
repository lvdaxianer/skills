# Database and Git Commit Examples

## SQL Query Examples

```sql
-- Correct: parameterized with LIMIT and uppercase keywords
SELECT id, name FROM `users` WHERE `id` = ? LIMIT 10;

-- Wrong: string concatenation into SQL (injection risk)
SELECT * FROM users WHERE id = " + userId
```

## Git Commit Convention Example

Commit messages follow the `commit` skill: English Conventional Commits with an emoji prefix and non-empty body/footer.

```bash
git commit -m "$(cat <<'EOF'
✨ feat(auth): add user login

Implement JWT-based authentication flow, including login verification and token issuance.
Related issue: #123

Co-Authored-By: Claude <noreply@anthropic.com>
Refs: auth login feature
EOF
)"
```
