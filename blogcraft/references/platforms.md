# Platform Adaptation

After the draft is done, adapt it for the target publishing platform. Platform rules break articles more often than templates do.

## WeChat Official Account (微信公众号)

- **Body external links are not clickable**: hyperlinks in WeChat articles mostly cannot open external sites. Do not rely on a pasted `https://github.com/...` as the main call to action:
  - In body text: write `GitHub 搜 lvdaxianer/nexum-AI` (or your repo name)
  - Put the repo URL in the article's "阅读原文" (Read Original) field on publish
  - Optionally add a single bracketed link labeled "非公众号读者可直接访问" for readers copying to other platforms
- **Summary (`description`)**: WeChat share cards need a summary of ≤120 Chinese characters. Always provide one alongside the article.
- **Cover**: head article 1125×480 (2.35:1). Also offer a 1:1 square cover (1080×1080) for share thumbnails or secondary articles.
- **Tables & images**: keep tables ≤4 columns; use high-resolution images since WeChat compresses external images.

## Juejin / Zhihu (掘金 / 知乎)

- External links work in body text — paste GitHub links normally.
- Always tag fenced code blocks with a language (`ts`, `json`, `bash`).

## Medium / English platforms

- **Rewrite in English, do not literally translate**: replace Chinese idioms and jokes with natural English equivalents.
- Shorter, conclusion-first titles; direct GitHub links are fine.
