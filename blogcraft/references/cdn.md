# Image Hosting (jsDelivr)

Before delivery, every image must be a public URL. **Do not use third-party image hosts** (Imgur is unreachable in China; SM.MS/Catbox reliability is not guaranteed). Use GitHub + jsDelivr.

## Steps

1. Image folders are often gitignored (e.g. `/artifacts/`), so force-add with sparse:
   ```bash
   git add -f --sparse <image files>
   ```
2. Commit and push.
3. Build URLs **pinned to the commit hash** (branches move; commits are immutable):
   ```
   https://cdn.jsdelivr.net/gh/<user>/<repo>@<commit>/path/to/image.png
   ```
4. Verify every URL returns real HTTP 200 (`curl -sI` — when behind a proxy, the first status line is `HTTP/1.1 200 Connection established`; check the second status line is `HTTP/2 200`).
5. Replace Markdown image references with the CDN URLs. Keep local PNG files on disk for offline preview.

## Bulk script (recommended for multiple images)

Do not hand-write multiple `sed` commands — easy to miss one. Use the script (auto commit, push current branch, replace local refs with commit-pinned jsDelivr URLs):

```bash
python3 <skill>/scripts/upload_images.py <article.md> <branch> --repo <user>/<repo>
```

Then run `curl -sI` on every replaced URL to confirm `HTTP/2 200`.

## Notes

- **Renamed GitHub repos**: GitHub web redirects, jsDelivr paths do not. If `git push` prints a "repository moved" message, use the new owner/repo name in CDN URLs.
- **Transient SSL/proxy errors on push**: retry `git push` once or twice — local proxy tunnels occasionally reset; verify with a simple `curl -sI https://github.com` before switching to workarounds.
