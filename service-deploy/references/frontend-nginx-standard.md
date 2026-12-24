# Nginx Frontend Static Module Standard

This spec manages only frontend static modules served by Nginx — not backend APIs, databases, or backend processes. The absolute prefix of the Nginx deployment directory is confirmed on site; this spec takes effect below its `html/` directory.

## 1. Fixed Directory Contract

Let `<nginx-root>` denote the customer-confirmed Nginx deployment directory:

```text
<nginx-root>/
└── html/
    ├── factory -> releases/factory/<release-id>
    └── releases/
        └── factory/
            └── <release-id>/
                ├── index.html
                ├── release-manifest.json
                └── ...
```

Mandatory rules:

- The active entrypoint is fixed at `<nginx-root>/html/factory`.
- The active entrypoint must be a symlink pointing only to `<nginx-root>/html/releases/factory/<release-id>`.
- Version directories are siblings of `factory` and live under `html/releases/factory/`.
- Never use `factory/releases/`, `latest`, `current`, or lexical directory sorting to pick a version.
- Once published, a version directory is read-only — no in-place replacement, patching files in, or deleting files inside it.
- Nginx config always points at `html/factory` and must never be edited to a specific release path on each release.

## 2. Release ID and Release Manifest

Release ID format:

```text
factory-YYYYMMDDHHMMSS-<source-commit-or-manual>-<seq3>
```

Example:

```text
factory-20261124103000-a1b2c3d-001
```

Each release must contain:
- Built static entry `index.html`.
- `release-manifest.json`.

`release-manifest.json` records at least:
- Frontend application version.
- Git commit or `manual`.
- Build time.
- Release ID (`factory-...`).
- Public base path (`/factory/`).
- Checksums for shipped files.
- Whether `default_module=factory` is declared.

The record must never contain passwords, tokens, private keys, environment values, or complete sensitive connection strings. See [frontend-release-manifest.schema.json](frontend-release-manifest.schema.json).

## 3. Frontend Build Artifacts

A release may contain only already-built static files:

```text
index.html
assets/...
release-manifest.json
```

Release archives must not contain:
- Frontend source code or test source code
- Build caches and temporary files
- `.env`, secrets, certificates, or private keys
- Backend config, connection strings, or dev environment addresses
- Symlinks escaping the release directory
- Undeclared `.map` files

Build output `base`, `publicPath`, or equivalent config must be `/factory/`. Referencing `localhost`, dev servers, machine absolute paths, or static root paths outside `/factory/` is forbidden.

## 4. Nginx Access Rules

The Nginx static root stays stable — example:

```nginx
location /factory/ {
    alias <nginx-root>/html/factory/;
    try_files $uri $uri/ /factory/index.html;

    location ~* \.(?:js|css|png|jpg|jpeg|gif|svg|webp|woff2?)$ {
        expires 7d;
        add_header Cache-Control "public, immutable";
    }

    location = /factory/index.html {
        add_header Cache-Control "no-cache";
    }
}
```

Rule requirements:
- `/factory` must redirect to `/factory/`.
- `/factory/` returns the current release's `index.html`.
- Frontend history routes may fall back to the same release's `index.html`.
- Missing JS, CSS, font, or image static assets must return `404` — never fall back to HTML.
- This spec does not define backend APIs; never swallow backend API paths via frontend fallback.
- Only when deployment config explicitly declares `default_module=factory` may `/` redirect to `/factory/`.
- Without a declared default module, never change existing `/` behavior on your own.

## 5. Caching and Compression

Cache rules:

| Content | Requirement |
| --- | --- |
| `index.html` | `no-cache` or equivalent revalidation policy |
| JS/CSS/images/fonts with content hash | Long-term caching with `immutable` |
| Static assets without hash | Must not be given long-term immutable cache headers |
| Release manifest and checksum files | Must not be publicly downloadable |

JS, CSS, images, and fonts should be content-hash named, e.g. `app.8f31c2.js`. gzip is baseline compression; Brotli may be enabled when the matching Nginx module is already installed — a missing module must not block a release.

## 6. Security Boundaries

Nginx config must:
- Disable directory listing (`autoindex off`).
- Deny public access to `.git`, `.env`, private keys, certificates, release manifests, and checksum files.
- By default deny public `.map` source-map files in production.
- Return correct `Content-Type` headers.
- Enable `X-Content-Type-Options: nosniff` and a reasonable `Referrer-Policy` where applicable.
- Enable HSTS under HTTPS per security policy.
- Never let a frontend package overwrite Nginx main config, TLS config, or other module configs.

Before frontend release, scan for passwords, tokens, private keys, connection strings, dev addresses, and local paths; error outputs may include only redacted field names and evidence paths.

## 7. Release Workflow

Releases must hold an exclusive lock inside the scope of `html/releases/factory/` to prevent concurrent releases. Flow:

```text
Prepare build artifacts
  → Write into temporary directory
  → Validate directory boundaries, index.html, asset refs, manifest, and checksums
  → Validate Nginx config
  → Move into html/releases/factory/<release-id>
  → Atomically switch html/factory symlink
  → Validate Nginx config and reload Nginx gracefully
  → Execute frontend HTTP acceptance checks
```

Frontend releases never overwrite the active directory directly. If Nginx is managed by systemd, use only the exact `nginx.service` unit:

```bash
sudo systemctl reload nginx.service
```

Updating static files never needs a full Nginx restart. If Nginx config test, reload, or acceptance fails, restore `html/factory` to the exact old release, then re-run config test and reload.

## 8. Acceptance Gate

A release may be marked successful only when all of these pass:
- `html/factory` resolves to the expected physical release.
- Manifest release ID, module, and public base path match paths.
- Checksums verify.
- `nginx -t` passes.
- `/factory/` returns `200`.
- `/factory/index.html` returns `200` with the right content type.
- At least one JS/CSS/image/font asset returns `200`.
- A deep frontend route correctly returns `index.html`.
- A nonexistent static asset returns `404`.
- Page version marker matches target release.
- No unexpected 5xx or wrong-version asset responses.

Symlink existence alone, Nginx process running alone, or home page returning `200` alone never prove a release succeeded.

## 9. Rollback and Retention

Rollback accepts only recorded exact `release-id` values:

```text
Switch html/factory back to target release
  → Run config test and reload Nginx
  → Re-run full frontend acceptance
```

Retain the newest 5 verified releases by default while protecting:
- Current release
- Previous successful release
- Failed releases
- Unverified releases
- Releases still referenced by release records

Cleanup must run `retention preview` first, confirm the exact deletion set, and only then run `retention apply`. Never delete the active entry target, rollback target, or unconfirmed directories.

## 10. Operator Entrypoints

Frontend modules do not start or stop processes on their own — Nginx is the runtime. Frontend release tooling provides at least:

```text
deploy.sh       # Deploy or upgrade factory
rollback.sh     # Roll back to an explicit release
doctor.sh       # Read-only checks of directories, links, manifests, and Nginx config
retention.sh    # Preview or clean old releases
```

These entrypoints manage only frontend static assets and Nginx reloads — never backend APIs, databases, backend processes, or firewall rules.
