---
name: rest-api-documentation
description: "Use when creating, completing, standardizing, or reviewing REST API documentation. Requires business-module documents plus clear endpoint purpose, method, URL, params, requestBody, headers, cookies, response values, errors, and runnable examples."
---

# REST API Documentation

Use for writing, completing, standardizing, or reviewing REST API documentation. The goal is that a caller can understand an endpoint's purpose, construct requests, handle responses, and diagnose common errors relying on the documentation alone.

## When to Use

Trigger on requests such as:
- Writing docs for a new endpoint, filling in docs for existing endpoints, or reverse-engineering an API contract from code.
- Organizing endpoint specs into Markdown, an API handbook, or integration docs.
- Reviewing API docs for missing params, headers, cookies, response fields, or examples.
- Standardizing field descriptions, error envelopes, and example formats across a set of REST APIs.

Does not generate OpenAPI files by default. If the user explicitly asks for OpenAPI/Swagger, follow that format while preserving the contract completeness required by this skill.

## Module Documentation Rules

Documentation for public-facing Controller/API routes is maintained per **business module**, not split per Controller or per single endpoint:

- The doc root directory must be `apis/` at the target project repository root.
- Each business module gets one Markdown file: `apis/<module>.md`. For example, all order-related Controllers and routes go into `apis/orders.md`.
- The top of a module doc states the module's responsibility, covered Controllers/routes, and scope; each endpoint has its own endpoint section inside that file.
- When adding or modifying multiple public endpoints in the same module, update the same module document. Never create one-file-per-endpoint docs like `apis/create-order.md` or `apis/get-order.md`, and never scatter one module across multiple docs.
- Every public Controller must have corresponding endpoint sections in its module document. When route ownership cannot be confirmed from project structure, domain naming, or user materials, write "to confirm" and resolve it before delivery — never assign arbitrarily.
- Module and endpoint naming follows project conventions; when none exist, use stable, readable lowercase kebab-case filenames.
- Write the document in the project's documentation language (English by default when unspecified).

## Required Workflow

### 1. Establish Evidence

First read and cross-check routes/controllers, DTOs/Schemas, validation rules, auth middleware, tests, config, and user-provided API materials. Record caller, business scenario, prerequisites, permission boundaries, data impact, and environment requirements.

For public Controller/API routes, also build a "Controller/route → business module → `apis/<module>.md`" mapping and confirm the module file covers every public Controller. Use the module doc layout from [api-document-template.md](references/api-document-template.md); do not duplicate a full document per endpoint.

Never guess fields, status codes, cookies, or auth methods from REST conventions. Write unconfirmed items as `To confirm: <question to resolve>` rather than plausible-looking defaults.

### 2. Describe the Request

Using the template in [api-document-template.md](references/api-document-template.md), specify item by item:
- HTTP method and full URL (including base URL, version, and path placeholders).
- `param`: path params, query params, form params, and other URL params, with explicit parameter location.
- `requestBody`: media type, encoding, JSON/XML/form structure, field types, requiredness, constraints, defaults, enums, and examples.
- Request Header: name, required or not, type/format, purpose, example, and behavior when missing.
- Request Cookie: name, required or not, purpose, scope/expiry (when known), and example.
- Auth, idempotency key, Content-Type, Accept, pagination, sorting, filtering, and time format.

Even when a parameter category is not applicable, write "Not applicable" so readers do not assume it was omitted.

### 3. Describe the Response

Describe success and failure outcomes separately by status code. Each response must include at least status code and meaning, response headers, response cookies, response body media type, complete example, field table, and caller handling advice. Distinguish HTTP status codes, business error codes, and error messages — never write just "returns success/failure".

Cover typical failure branches according to the actual implementation: parameter validation, unauthenticated, forbidden, not found, conflict, rate limit, business-rule rejection, and server error. Mark non-existent branches "Not applicable" and unknown branches "To confirm".

### 4. Add Runnable Examples

Provide at least one `curl` example matching the field tables exactly and a corresponding JSON response example. With auth or cookies, show where headers/cookies sit in the example, but use placeholder values only. When path params, query params, and request body all apply, show all of them in the example simultaneously.

### 5. Self-Check Before Delivery

Verify each item before delivering:
- Purpose, caller, prerequisites, and permissions are stated.
- Method, full URL, all `param` categories, `requestBody`, Request/Response Headers and Cookies are explained separately.
- Field types, requiredness, format/range, defaults, enums, examples, and business meaning are stated.
- Success and actual failure responses are listed with status codes, error codes, bodies, headers, and cookies.
- `curl`, raw HTTP, and JSON examples match the tables and implementation.
- Applicability of pagination, sorting, time format, idempotency, caching, rate limiting, and security rules is explicit.
- All unknowns are marked "To confirm", and tokens, cookies, personal data, and internal details are redacted.
- Every public Controller maps to one business module, with exactly one `apis/<module>.md` per module.
- The module doc's Controller/route coverage table includes every public Controller involved, and each endpoint section contains complete request, response, error, and example contracts.

## Reference

Read [references/api-document-template.md](references/api-document-template.md) when producing output. It contains a copyable Markdown template, field-table requirements, error response structure, and complete examples.
