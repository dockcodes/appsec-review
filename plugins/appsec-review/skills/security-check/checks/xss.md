# XSS - Cross-site scripting & output handling
OWASP: A05:2025; A03:2021; A7:2017; A3:2013; A2:2010; A1:2007; A4:2003/04; LLM05:2025

- **XSS1 Auto-escape by default.** Templates escape (`{{ }}`, JSX, Twig default). Every unescaped sink is justified and receives only trusted or sanitized HTML: `{!! !!}`, `|raw`, `v-html`, `{@html}`, `set:html`, `dangerouslySetInnerHTML`, `innerHTML`/`outerHTML`, `insertAdjacentHTML`, `document.write`, jQuery `.html()`/`$(html)`/`.append(html)`, `srcdoc`, `Range.createContextualFragment`.
- **XSS2 Context encoding.** HTML body != attribute != JS != URL != CSS. No input inside `<script>` blocks, inline `on*=` handlers, `style=` or unquoted attributes. Data to scripts via `data-*` attributes or JSON encoded with `JSON_HEX_TAG|JSON_HEX_AMP|JSON_HEX_APOS|JSON_HEX_QUOT` (`@json`, `Js::from`); SSR-embedded JSON escapes `<`/`</script>`.
- **XSS3 URLs.** User URLs in `href`/`src`/`action`/`formaction`/`xlink:href`/redirects: scheme allowlist `http`, `https`, `mailto`, `tel` (check after trimming, entity- and case-normalization); never `javascript:`, `data:` (except vetted images), `vbscript:`. External links `rel="noopener noreferrer"`.
- **XSS4 Rich text & Markdown.** Render, then sanitize with a maintained allowlist sanitizer (HTMLPurifier, Symfony HtmlSanitizer, DOMPurify, sanitize-html); markdown renderers with raw HTML stripped/escaped and unsafe links off. Own formatting (mentions, links, highlighting) runs on escaped text - escape first, format after, never the reverse.
- **XSS5 DOM-based.** Client code moving `location.*`, `document.referrer`, `postMessage` data, `localStorage`, `window.name`, API JSON into sinks uses `textContent`/`setAttribute` on safe attributes/`URL` parsing. `message` listeners check `event.origin`.
- **XSS6 Served user content.** SVG, HTML, XML, PDF from users never inline on the app origin (-> files.md FILE5); correct `Content-Type` + `X-Content-Type-Options: nosniff`; JSON as `application/json`; no JSONP; error pages escape reflected input.
- **XSS7 CSP.** Pages showing user content send CSP: scripts by nonce/hash (no `unsafe-inline`, `unsafe-eval`), `object-src 'none'`, `base-uri 'self'`, `frame-ancestors`. Defense-in-depth, not a fix for XSS1-XSS6.
- **XSS8 Untrusted producers.** LLM output, webhook payloads, imported/scraped content, 3rd-party widgets, emails rendered in UI are user input. Model output never auto-loads images/links (data exfiltration via URL).
- **XSS9 Blast radius.** Session cookies `HttpOnly`; tokens not in `localStorage` where avoidable; sensitive actions re-authenticate (-> auth-session.md).
- **XSS10 Email HTML.** User values in email templates escaped (same rules); no user-controlled links without scheme check.

Laravel: `{!! !!}`, `@php echo`, `Str::markdown($x)` -> `['html_input' => 'escape', 'allow_unsafe_links' => false]`, `e()`, `Js::from()`, `HtmlString` wrapping user data.
React/Next/Vue: `dangerouslySetInnerHTML`, `href={userUrl}`, `v-html`, `eval`, `<Script>` with interpolated data, `next/head` with user strings.
