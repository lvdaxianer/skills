# Share Copy, Checks & Commit

## Platform adaptation

Apply [platforms.md](platforms.md). For WeChat, always attach a ≤120-character summary (`摘要`).

## Share copy (发布文案)

Provide 2-3 share variants (see [preferences.md](preferences.md)):

- **Standard**: hook + article highlights + hashtags, ready to post with the cover image
- **Short**: one-sentence, understated version
- **Playful**: tone matching the article

Provide English variants for Medium/X when requested.

## Self-checks

Run the script before committing:

```bash
python3 <skill>/scripts/check_article.py <article.md>
```

It checks: banned AI-tell phrases, bold-with-inline-code nesting, unclosed code fences, image count vs. word count, and longest uninterrupted prose stretch. Fix failures before committing.

Manually verify three things a script cannot:
1. Code identifiers in prose actually exist in the repo (Grep)
2. WeChat body text does not depend on clickable external links
3. Every image URL returns HTTP 200 (`curl -sI` — check the second status line when proxied)

## Commit

Follow the `commit` skill if available. Otherwise default to English Conventional Commit + emoji + non-empty body + `Refs:` footer via HEREDOC:

```bash
git commit -m "$(cat <<'EOF'
📝 docs(articles): <short English summary>

<what changed and why, as bullet points>

Refs: <context>
EOF
)"
```

## Delivery checklist

- [ ] Article Markdown (clear thesis + trade-offs, all seven story gates re-verified on final prose including section swap test and visible character change, fictional/composite opening label present when needed, technical density intact, checker passes, CDN image URLs)
- [ ] Platform summary (WeChat ≤120 chars) and platform link adaptation
- [ ] Diagram PNGs + archify source JSONs (density rule satisfied)
- [ ] Cover PNG + HTML source (WeChat scenario)
- [ ] All image URLs return HTTP 200
- [ ] 2-3 share copy variants
- [ ] Convention-compliant commit
