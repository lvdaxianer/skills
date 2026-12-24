---
name: code-review-spec
description: Use when reviewing, formatting, or editing code. Follow `/code-review-spec/spec.md` and `references/*.md`. Trigger automatically on code changes.
---

# code-review-spec

Used for code review, code formatting, and code modifications.

Applies to all languages: Java, Python, Go, TypeScript, Vue, etc.

Rules:
1. Main specification: `spec.md` (or `/code-review-spec/spec.md` when installed globally)
2. Detailed rules: `references/*.md`
3. Review `git diff` when git is present; review globally when there is no git
4. Confirm scope first; failing any single mandatory item means the review fails
5. When adding or modifying code comments, write those code comments in Chinese
6. JSDoc must use multi-line format: `/**` and `*/` each on their own line, the method description and each `@...` doc tag on their own lines — never generate single-line JSDoc
7. Output in the review report format defined in `spec.md`
8. When reviewing HTTP requests, Controllers, Handlers, Gateways, Filters, Middleware, or AOP, confirm a unified request entry logs request ID, start time, end time, total duration, result status, and traceId at INFO level; Controllers/Handlers must not duplicate that audit log
9. When reviewing third-party HTTP, RPC, or SDK calls, confirm normal calls log call target, start time, end time, and duration at DEBUG level; slow calls, failures, or timeouts continue to log safe context at WARN level
10. When reviewing synchronous calls to HTTP, RPC, SDK, or other blocking remote services on threads, confirm a dedicated thread pool isolated from the core request thread pool and other business thread pools, with connect, read, and overall call timeouts, a bounded queue, and a rejection policy
11. When reviewing newly added or modified public HTTP endpoints, confirm RESTful conventions: resource identifiers (`id`, etc.) go in the path, metadata like pagination, sorting, and filtering use query params, and the body carries only POST/PUT/PATCH resource data; exceptions must state their rationale in the API documentation
