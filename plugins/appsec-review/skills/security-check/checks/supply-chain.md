# SC - Software supply chain & components
OWASP: A03:2025; A06:2021; A9:2017/2013; A08:2021/2025 (CI/CD, update integrity); LLM03:2025; ASI04:2026

- **SC1 Known vulnerabilities.** Run the ecosystem audit on every dependency change and periodically; Critical/High in reachable code -> upgrade or documented mitigation with a date. No end-of-life runtime, framework, DB or base image.
- **SC2 Lockfiles.** Committed and enforced (`composer install`, `npm ci`, `pnpm i --frozen-lockfile`, `pip install --require-hashes`); lockfile diff reviewed for new transitive packages, changed `resolved` URLs/registries, integrity hash changes without version change.
- **SC3 New dependency vetting.** Really needed (stdlib/framework can't do it)? Maintained (recent release, >1 maintainer), widely used, compatible license, exact name (typosquatting), no surprising `preinstall/postinstall` scripts, no native binaries downloaded at install without checksum. Smaller is better.
- **SC4 Sources.** Official registries; private packages scoped to the private registry (dependency confusion); no deps from git URLs, tarballs or `file:` without reason; `curl | sh` in Dockerfiles/CI pinned to version and checksum.
- **SC5 CI/CD.** Actions/orbs pinned to commit SHA; images by digest or exact version; minimal token permissions (`permissions:` per job); secrets unavailable to fork/PR-from-fork jobs; untrusted event data (`github.event.*.title/body`, branch names, commit messages) passed via env, never interpolated into `run:`; protected branches + required review; deploy only from protected refs; runners not shared with untrusted projects.
- **SC6 Artifacts & provenance.** Images scanned (`trivy image`), SBOM for releases, signed tags/provenance where tooling allows; deployed artifact traceable to a reviewed commit; registries require auth to push.
- **SC7 Browser supply chain.** External scripts/styles with SRI (`integrity` + `crossorigin`) or self-hosted; tag managers/analytics treated as code with full page access - minimal on auth, payment and admin pages; CSP restricts script origins.
- **SC8 Update hygiene.** Automated update PRs (Renovate/Dependabot) reviewed; no blind auto-merge of majors; abandoned packages replaced; framework security releases applied within days.
- **SC9 Vendored code.** Copied/forked code records origin + version and gets patched; no edits inside `vendor/` or `node_modules/`.
- **SC10 AI supply chain.** Models, MCP servers, agent skills/plugins and prompt packs from trusted sources, pinned, reviewed before install; model weights in safe formats (safetensors, not pickle); 3rd-party MCP tool descriptions treated as untrusted.

Commands: `composer audit`; `npm audit --omit=dev`; `pnpm audit --prod`; `yarn npm audit`; `pip-audit`; `bundle audit`; `govulncheck ./...`; `cargo audit`; `osv-scanner -r .`; `trivy fs .` / `trivy image <img>`; `gitleaks detect` (secrets in history).
