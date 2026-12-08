# Changelog

## 1.0.1 - 2026-12-08

- The `security-check` skill description is now a quoted YAML string. Strict YAML parsers rejected the old unquoted value (it contains ": "), which kept the plugin out of claude.ai organization marketplaces. No behaviour change.

## 1.0.0 - 2026-11-28

First public release.

- Skill `security-check` with modes `diff`, `path`, `audit`, `design`, `profile`, `authz` and `posture`. It covers every OWASP Top 10 edition (2003-2025), the API, LLM and Agentic Top 10, and business-logic abuse (role and price tampering, impersonation, session and proxy trust). Reports explain each finding in plain words.
- Checklists and scanner patterns for 30+ stacks, from PHP CMSs (WordPress, PrestaShop, Joomla, Drupal, Magento) to Node/Next/Nuxt, Python, Ruby, Go, Java/Spring, .NET, Rust, C/C++, mobile, infra and AI agent config.
- Red-flag scanner (bash + awk, offline): diff triage in about a second, inline suppressions, accepted risks, baseline, per-file cache, output as text, TSV, SARIF, GitLab Code Quality and Markdown.
- Commit gate that blocks unreviewed commits: a plugin hook in Claude Code, a git pre-commit hook for other tools.
- `install.sh` for Codex, GitHub Copilot, Cursor, Gemini CLI, Windsurf and other tools that read Agent Skills or `AGENTS.md`.
- Attack-surface inventory, authorization-matrix runner with Postman export, and a GET-only check of a deployed app.
- `tools.sh` runs Semgrep, gitleaks, osv-scanner and trivy when they are installed.
- GitHub Action, GitLab CI template and pre-commit hooks.
- Tested on BSD awk, mawk, gawk and BusyBox; benchmarks against OWASP Benchmark and Juice Shop; evals for `claude plugin eval`.
