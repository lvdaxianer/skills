# <Business Module> REST API Documentation Template

This template corresponds to a single module document at `<project-root>/apis/<module>.md`. One file covers one business module; multiple public Controllers/routes inside the module are written as consecutive endpoint sections. Never duplicate this into one file per endpoint.

Remove instructions that do not apply, and write "Not applicable" explicitly where relevant. All content must be backed by routes, implementation, Schema/DTO, tests, config, or user materials. Write "To confirm" for anything unconfirmed — never guess.

## 1. Module Overview and Coverage

| Item | Value |
| --- | --- |
| Business module | e.g. Orders (`orders`) |
| Document path | `apis/orders.md` |
| Module responsibility | Business problem solved by this module and its callers |
| Base URL / version | e.g. `https://api.example.com/v1` |
| Common auth & conventions | Auth method, time format, response envelope, pagination, etc.; endpoint-specific differences noted in their sections |

### 1.1 Public Controller/Route Coverage Table

| Controller / route owner | Public endpoint | Document section | Coverage status |
| --- | --- | --- | --- |
| `OrderController` | `POST /v1/orders` | [Create Order](#2-create-order) | Covered |
| `OrderQueryController` | `GET /v1/orders/{orderId}` | [Get Order](#3-get-order) | Covered |

Every public Controller must appear in at least one row. When a Controller has multiple routes, list them individually, or list the full route set in one cell with links to all corresponding sections. Do not deliver with uncovered public Controllers/routes.

## 2. Create Order

Sections 2.1 through 2.5 below are the complete template for one endpoint inside the module. Copy from "Endpoint Overview" through "Common Conventions Checklist" for every endpoint in the same module and number them consecutively (e.g. "3. Get Order").

### 2.1 Endpoint Overview

| Item | Value |
| --- | --- |
| Endpoint name | Human-readable endpoint name |
| Purpose | Business problem solved by this endpoint and when to call it |
| Business scenario | Caller, trigger timing, prerequisites, and data impact |
| Authorization | Auth method, required roles/permissions, tenant or resource ownership restrictions |
| Idempotency | Whether idempotent; how repeated requests are handled; idempotency key name and TTL |
| Version | API version or compatibility requirements |

Example purpose for this sample endpoint: an authenticated customer submits line items to create an order; the service validates products and quantities and returns the order ID and initial status. Call it after the user confirms purchase, and pass `Idempotency-Key` to prevent duplicate orders from network retries.

### 2.2 Request Specification

#### 2.2.1 Method and URL

```http
POST https://api.example.com/v1/orders
```

| Item | Value |
| --- | --- |
| Method | `GET` / `POST` / `PUT` / `PATCH` / `DELETE` |
| URL | Full URL; explain base URL, version, and path placeholders |
| Content-Type | Request media type; write "Not applicable" when there is no request body |
| Accept | Response media type expected by the client |

#### 2.2.2 param

List parameter locations separately — never mix path params, query params, and request-body fields in one table.

##### Path parameters

| Name | Type | Required | Format/Range | Example | Description |
| --- | --- | --- | --- | --- | --- |
| `{resourceId}` | string | Yes | UUID | `ord_01HXYZ` | Unique resource identifier |

##### Query parameters

| Name | Type | Required | Default | Format/Range/Enum | Example | Description |
| --- | --- | --- | --- | --- | --- | --- |
| `includeItems` | boolean | No | `false` | `true` / `false` | `true` | Whether to include line items |

##### Form or other parameters

Document `application/x-www-form-urlencoded`, `multipart/form-data`, or other non-JSON `requestBody` parameters; write "Not applicable" if none. For file uploads, state field name, media type, size limit, and filename rules.

| Name | Location | Type | Required | Constraints | Example | Description |
| --- | --- | --- | --- | --- | --- | --- |
| `file` | form-data | binary | Yes | PDF, max 10 MB | `invoice.pdf` | Uploaded file |

#### 2.2.3 Request headers

| Header | Required | Type/Format | Example | Purpose | When missing or invalid |
| --- | --- | --- | --- | --- | --- |
| `Authorization` | Yes | `Bearer <token>` | `Bearer <ACCESS_TOKEN>` | Authentication | Returns `401` |
| `Content-Type` | Yes | MIME type | `application/json` | Request body encoding | Returns `415` or per implementation |
| `Idempotency-Key` | Per implementation | string | `idem_01HXYZ` | Prevents duplicate writes on retry | State whether rejected or degraded |

#### 2.2.4 Request cookies

| Cookie | Required | Example | Purpose | Scope/TTL | When missing or invalid |
| --- | --- | --- | --- | --- | --- |
| `session_id` | No | `SESSION_PLACEHOLDER` | Browser session identification | Per implementation | Returns `401` when unauthenticated, or "Not applicable" |

When there are no cookies, write explicitly "Request cookies: Not applicable". Never describe a cookie as a regular header or query param.

#### 2.2.5 requestBody

State body media type, encoding, requiredness, top-level type, and full structure.

```json
{
  "customerId": "cus_01HXYZ",
  "items": [
    {
      "sku": "SKU-1001",
      "quantity": 2
    }
  ],
  "remark": "Deliver after 18:00"
}
```

| Field path | Type | Required | Default | Format/Range/Enum | Example | Business meaning |
| --- | --- | --- | --- | --- | --- | --- |
| `customerId` | string | Yes | None | `cus_` prefix | `cus_01HXYZ` | Ordering customer |
| `items` | array<object> | Yes | None | At least 1 item | `[...]` | Order line items |
| `items[].sku` | string | Yes | None | Listed SKU | `SKU-1001` | Product SKU |
| `items[].quantity` | integer | Yes | None | `1`-`99` | `2` | Quantity |
| `remark` | string/null | No | `null` | Max 200 chars | `Deliver after 18:00` | Remark |

Also cover nested objects, array elements, nullability, conditional constraints between fields, handling of unknown fields, and validation-failure behavior. When `requestBody` is absent, write "Request body: Not applicable".

### 2.3 Response Specification

#### 2.3.1 Response overview

| HTTP status | Business meaning | Trigger condition | Caller handling |
| --- | --- | --- | --- |
| `201 Created` | Created | Request passes validation and resource is created | Save the returned resource ID |
| `400 Bad Request` | Invalid parameters | Missing field or invalid format | Fix request before retrying |
| `401 Unauthorized` | Unauthenticated | Missing or expired token/session | Re-authenticate |
| `403 Forbidden` | Forbidden | Valid identity lacks resource permission | Do not retry the same request |
| `409 Conflict` | Resource conflict | Idempotency key or business-state conflict | Handle by error code |
| `500 Internal Server Error` | Server error | Internal exception | Follow retry policy and report with trace ID |

List only statuses actually supported or confirmed; mark unconfirmed statuses "To confirm".

#### 2.3.2 Response headers

| Header | When present | Example | Purpose |
| --- | --- | --- | --- |
| `Content-Type` | All responses with a body | `application/json` | Response media type |
| `Location` | `201 Created` | `/v1/orders/ord_01HXYZ` | New resource URI |

#### 2.3.3 Response cookies

| Cookie | When present | Example | Attributes | Purpose |
| --- | --- | --- | --- | --- |
| `session_id` | Login or session refresh | `SESSION_PLACEHOLDER` | `HttpOnly; Secure` | Updates session |

When there are no response cookies, write "Response cookies: Not applicable".

#### 2.3.4 Success response

```json
{
  "code": "OK",
  "message": "created",
  "data": {
    "orderId": "ord_01HXYZ",
    "status": "PENDING",
    "createdAt": "2026-09-08T10:00:00Z"
  },
  "traceId": "trace_example_001"
}
```

| Field path | Type | Required | Nullable | Example | Description |
| --- | --- | --- | --- | --- | --- |
| `code` | string | Yes | No | `OK` | Business result code |
| `message` | string | Yes | No | `created` | Caller-facing message |
| `data.orderId` | string | Yes | No | `ord_01HXYZ` | New order ID |
| `data.status` | string | Yes | No | `PENDING` | Order status |
| `data.createdAt` | string | Yes | No | ISO 8601 | Creation timestamp |
| `traceId` | string | Per implementation | No | `trace_example_001` | Troubleshooting correlation ID |

Explain concrete shapes for empty bodies, lists, paginated objects, or file streams. For pagination endpoints, also explain `page`/`size` or cursor semantics, boundaries, sort stability, and whether the total count is exact.

#### 2.3.5 Error response

```json
{
  "code": "ORDER_ITEM_INVALID",
  "message": "quantity must be greater than zero",
  "details": [
    {
      "field": "items[0].quantity",
      "reason": "must be at least 1"
    }
  ],
  "traceId": "trace_example_002"
}
```

| Field path | Type | Required | Example | Description |
| --- | --- | --- | --- | --- |
| `code` | string | Yes | `ORDER_ITEM_INVALID` | Stable business error code |
| `message` | string | Yes | `quantity must be greater than zero` | Safe, human-readable error message |
| `details[].field` | string | Per implementation | `items[0].quantity` | Failing field path |
| `details[].reason` | string | Per implementation | `must be at least 1` | Validation or business reason |
| `traceId` | string | Per implementation | `trace_example_002` | Troubleshooting correlation ID |

### 2.4 Complete Examples

#### 2.4.1 curl request

```bash
curl --request POST 'https://api.example.com/v1/orders?includeItems=true' \
  --header 'Authorization: Bearer <ACCESS_TOKEN>' \
  --header 'Content-Type: application/json' \
  --header 'Accept: application/json' \
  --header 'Idempotency-Key: idem_01HXYZ' \
  --cookie 'session_id=SESSION_PLACEHOLDER' \
  --data '{
    "customerId": "cus_01HXYZ",
    "items": [{"sku": "SKU-1001", "quantity": 2}],
    "remark": "Deliver after 18:00"
  }'
```

#### 2.4.2 Raw HTTP request

```http
POST /v1/orders?includeItems=true HTTP/1.1
Host: api.example.com
Authorization: Bearer <ACCESS_TOKEN>
Content-Type: application/json
Accept: application/json
Idempotency-Key: idem_01HXYZ
Cookie: session_id=SESSION_PLACEHOLDER

{"customerId":"cus_01HXYZ","items":[{"sku":"SKU-1001","quantity":2}],"remark":"Deliver after 18:00"}
```

#### 2.4.3 Success response

```http
HTTP/1.1 201 Created
Content-Type: application/json
Location: /v1/orders/ord_01HXYZ

{"code":"OK","message":"created","data":{"orderId":"ord_01HXYZ","status":"PENDING","createdAt":"2026-09-08T10:00:00Z"},"traceId":"trace_example_001"}
```

Response cookies: Not applicable (this create-order endpoint does not update the browser session).

#### 2.4.4 Typical failure response

```http
HTTP/1.1 400 Bad Request
Content-Type: application/json

{"code":"ORDER_ITEM_INVALID","message":"quantity must be greater than zero","details":[{"field":"items[0].quantity","reason":"must be at least 1"}],"traceId":"trace_example_002"}
```

### 2.5 Common Conventions Checklist

- **Auth**: Explain token/session origin, where it is sent, expiry, refresh, and `401` vs `403` distinction.
- **Idempotency**: Which write operations require an idempotency key, what repeated requests return, and key scope/TTL.
- **Pagination / sorting / filtering**: Parameters, defaults, limits, sort stability, cursor expiry, and empty results.
- **Time**: Timezone, format, precision, and whether both input and output consistently use UTC.
- **Errors**: Error codes are stable; never return stack traces, SQL, internal paths, tokens, or sensitive data to callers.
- **Security**: Examples use placeholder credentials only; never paste real cookies, phone numbers, emails, government IDs, or production URLs into docs.
