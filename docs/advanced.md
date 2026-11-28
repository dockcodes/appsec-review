# AppSec Review - developer reference

Installation and everyday use are in the [README](../README.md). This page is for developers and CI.

Security review for AI coding agents. The core is a compact checklist that merges **every OWASP Top 10 edition (2003-2025)** with the **API Security Top 10 (2019, 2023)**, the **Top 10 for LLM Applications (2025)** and the **Top 10 for Agentic Applications (2026)**. On top of that it checks **business-logic abuse** that scanners miss and adds **stack-specific checklists** for 30+ languages, frameworks and CMSs. It ships with tooling that turns the review into something enforced and testable:
- a red-flag scanner;
- a commit/PR gate;
- an attack-surface inventory;
- an authorization-matrix runner;
- a non-intrusive check of the deployed app;
- a read-only reviewer subagent.

Built to be fast and cheap. The scanner is plain bash + awk: offline, deterministic, no tokens. It triages a diff in about a second, and small low-risk changes pass without any model call. The model-driven review starts only when there is something to review, and then it loads a ~3k-token entry file plus the 1-3 checklists and 1-2 stack files that match the change.

> Independent project - not affiliated with or endorsed by the OWASP Foundation. See [NOTICE](../NOTICE).

## How it compares

| | appsec-review | Claude Code `/security-review` | security-guidance plugin | Semgrep / CodeQL |
|---|---|---|---|---|
| Deterministic layer | ~790 red-flag patterns, 30+ stacks, offline, 0 tokens | - | regex warnings on edit | rules engine with data flow (the real SAST) |
| Model review | OWASP-mapped checklists + business-logic abuse cases + stack checklists, disprove pass | diff review, false-positive filter | background review per turn | - (or paid AI add-ons) |
| Speed on a small change | triage in ~1 s; low-risk diffs need no model call | full model review | per-edit regex + per-turn review | seconds to minutes |
| Blocks unreviewed commits/PRs | yes (hook, `auto`/`strict`/`off`) | no | no ("none of the layers block") | in CI only |
| Noise control | inline `appsec-ignore`, accepted risks with expiry, baseline, project precedents, DES12 shows every new suppression | exclusion list | additive rules only | `nosemgrep`, baselines, triage UI |
| Beyond code review | attack-surface inventory, authorization matrix (curl/Postman), deployed-app posture check, profile | - | - | - |
| Output | text, TSV, SARIF (CWE, severity), GitLab Code Quality, Markdown | PR comments | chat | SARIF, many |

Use it **with** a real SAST tool, not instead of one: `scripts/tools.sh` runs Semgrep, gitleaks, osv-scanner and trivy when they are installed, and their output goes through the same triage and verification. The model review is non-deterministic, like every LLM review. The scanner, the gate and the tooling are not.

## Speed and accuracy, measured

**Speed** (MacBook, BSD awk, a real 3,631-file Laravel + Next.js monorepo):

| Operation | Time |
|---|---|
| Diff triage (`--format triage`; also what the commit gate runs), 0-14 changed files | 0.75-0.85 s |
| Full audit scan, cold | 56 s |
| Full audit scan, repeated (per-file cache) | 3.1 s |
| Low-risk diff through the gate | triage only, no model call |

mawk (`brew install mawk`, the default awk on Debian/Ubuntu) is faster still. The model-driven review costs tokens only when the triage finds something worth reviewing, or when you ask for it.

**Accuracy of the deterministic layer** (`bash bench/run.sh`, PR scenario: every file reviewed as newly added):

| Benchmark | Ground truth | Result |
|---|---|---|
| OWASP Benchmark Java v1.2 | 2,740 cases, real or decoy, 10 covered categories | TPR 78%, FPR 41%, **Youden +37** |
| OWASP Benchmark Python v0.1 | 1,230 cases, 13 covered categories | TPR 57%, FPR 27%, **Youden +30** |
| OWASP Juice Shop | 31 lines marked `vuln-line` | 26% within +/-2 lines |

Read these numbers as what they are. The scanner is a recall-oriented lead generator. Some categories score close to perfect: weak randomness, insecure cookies, weak hashing, and crypto (Java). In others the decoys differ from real cases only in data flow, such as SQLi and XSS in Java and XPath in Python. There it flags both, by design, and the skill's verification step has to tell them apart. Data-flow-only bugs, such as the logic flaws behind most Juice Shop challenges, are out of reach for patterns. That is the model review's job, together with the authorization matrix.

The model-driven review is measured separately with `claude plugin eval` (`plugins/appsec-review/evals`: planted vulnerabilities plus a clean-change control). On the latest run, the score was 0.875 and 6 of 8 cases were perfect. Every planted issue was found, and the clean change got no Critical/High finding. The remaining misses happen when the model answers without invoking the skill, so the report lacks the severity format. In day-to-day use the CLAUDE.md rule and the commit gate push the review through the skill.

## What you get

| Component | What it does |
|---|---|
| Skill `security-check` | Modes `diff`, `path`, `audit`, `design`, `profile`, `authz`, `posture`. Workflow: scan -> triage -> source-to-sink trace -> abuse cases -> report. Severity scale, one-line report format, stable check IDs (`AC2`, `BL1`, `LAR4`...). |
| 16 generic checklists | Access control, **abuse cases (BL)**, injection, XSS, auth & sessions (incl. SAML), crypto & data, config, supply chain, integrity, SSRF/CSRF/redirects, files, logging, errors & limits, secure design, LLM/agents, **AI coding-agent config (AGT)** |
| Stack checklists | PHP, Laravel, Symfony, Yii, WordPress, PrestaShop, Joomla, Drupal, Magento; Node, Next.js, Nuxt, React, Vue, Svelte, Angular, Electron; Python, Django, Flask, FastAPI; Ruby, Rails; Go; Java, Spring; .NET; Rust; C/C++; mobile (Android, iOS, React Native, Flutter); infra (nginx, Apache, Traefik, CDN, Docker, k8s, Terraform); GraphQL/gRPC/WebSockets |
| `scripts/scan.sh` | Red-flag scanner over the added lines of your diff (and removed lines, for weakened tests) or the whole repo. It loads only the pattern files of the stacks it detects. The diff header triages the change (`risk=low/elevated/high`, security `areas=`, changed lines). Includes inline suppressions, accepted risks, a baseline for legacy code, a per-file cache for audits and `--strict` for CI. Output formats: text, TSV, SARIF (CWE, `security-severity`), GitLab Code Quality, Markdown. |
| `scripts/tools.sh` | Runs whichever of Semgrep, gitleaks, osv-scanner and trivy is installed on the same scope (dependency and IaC scanners only when such files changed) and prints their results as leads |
| `scripts/detect.sh` | Detects the stacks in a repository, including monorepos and CMS plugins/modules |
| `scripts/surface.sh` | Attack-surface inventory: routes, server actions, RPC, websockets and webhooks, with auth hints, for about 25 frameworks |
| `scripts/authz.sh` | Authorization matrix: endpoint x actor (guest, other tenant, lowest role...) x expected status. Privilege-tampering rows cover cases like *register with the admin `role_id`*. Runs with curl or exports a Postman collection. |
| `scripts/posture.sh` | GET-only check of a deployed app you own. Finds exposed `.env`/`.git`, debug pages, admin tools, missing headers, weak cookie flags, CORS reflection, Host-header reflection and legacy TLS. |
| Commit/PR gate (hook) | Before `git commit`/`push`, `gh pr create` and `glab mr create`: in `auto` mode (default) low-risk diffs pass after a ~1 s triage; anything else needs a security check of that exact diff with no unresolved Critical/High findings. `strict` always requires the check, `off` disables it. |
| Subagent `security-reviewer` | Runs the review in its own context, read-only, and returns only the report |
| Evals | `claude plugin eval` cases with planted vulnerabilities and a false-positive control |

### Abuse cases it looks for

These are lessons from production incidents, generalised:
- privilege fields from the client: `role_id` of the admin at registration, a hidden `tenant_id`, or a role validated only with "exists in table";
- impersonation state that survives the next login, so the next user "returns" as the superadmin;
- remember-me, social and SSO logins that skip MFA;
- client IP spoofing through `X-Forwarded-For`/PROXY protocol, which defeats bans and rate limits;
- personalised responses or error pages cached by a CDN;
- public embed tokens used as credentials;
- existence oracles;
- "empty means global" defaults, such as a null tenant meaning platform scope or an empty HMAC secret accepting everything;
- cross-tenant writes to shared objects;
- quota burning through public endpoints;
- stale billing quotes;
- framework helpers exposed as endpoints (`"use server"`);
- PII spread into analytics;
- live infrastructure drifting from the repo.

## Modes and report format

Ask in plain language or call a mode directly:

| Mode | When | Example |
|---|---|---|
| `diff` (default) | after implementing, before commit/PR | `/appsec-review:security-check` |
| `path` | specific files or folders | `/appsec-review:security-check path app/Http` |
| `audit` | whole repository (starts with `profile`) | `/appsec-review:security-check audit` |
| `design` | before writing code | `/appsec-review:security-check design` |
| `profile` | create/refresh `.appsec-review/profile.md`: roles, tenancy, escape hatches, login paths, trust boundaries | `/appsec-review:security-check profile` |
| `authz` | attack surface -> authorization matrix and privilege-tampering tests | `/appsec-review:security-check authz` |
| `posture` | deployed app you own (GET-only) | `/appsec-review:security-check posture https://staging.example.com` |

Report format - one line per finding, impact first in plain words, then a `Next:` line for the user:

```
SECURITY diff HEAD~3..HEAD - 3 findings (1/1/1/0)
[C] BL1 app/Http/Requests/RegisterRequest.php:18 - any visitor can register as admin by sending the admin role_id (validated only with exists:roles). Fix: role fixed server-side (Rule::in for selectable roles); test POST /register role_id=<admin>.
[H] AC2 app/Http/Controllers/InvoiceController.php:42 - any logged-in user can read any invoice by changing the id (no tenant check). Fix: scoped query/policy; test as other tenant.
[M] RF5 src/app/login/route.ts:18 - a link to your login page can send users on to any site after login (`next` param used as redirect target). Fix: relative paths only.
Checked: access-control, abuse-cases, request-forgery, stacks: laravel, next. Tools: scan 9 leads (6 FP), npm audit clean.
Next: say "fix them" and I'll fix the Critical/High findings with regression tests.
```

## Scanner and tools on their own

Everything works without an agent, in a terminal or in CI:

```bash
S=plugins/appsec-review/skills/security-check/scripts
bash $S/scan.sh                                   # diff vs main/master + uncommitted + untracked, with triage header
bash $S/scan.sh diff --format triage              # one line: risk=low|elevated|high leads= areas= changed=
bash $S/scan.sh diff origin/develop               # explicit base
bash $S/scan.sh path src/ app/Http                # selected paths
bash $S/scan.sh all                               # whole repo (per-file cache: repeat runs replay unchanged files)
bash $S/scan.sh diff origin/main --format sarif > scan.sarif          # GitHub code scanning (CWE, security-severity)
bash $S/scan.sh diff origin/main --format codequality > gl-code-quality-report.json   # GitLab MR widget
bash $S/scan.sh diff origin/main --format markdown                    # PR comment / job summary
bash $S/scan.sh diff --strict                     # exit 1 when leads remain (CI, git hooks)
bash $S/tools.sh diff                             # installed Semgrep, gitleaks, osv-scanner, trivy on the same scope
bash $S/detect.sh -v                              # detected stacks with evidence
bash $S/surface.sh                                # route inventory (TSV)
bash $S/authz.sh init && bash $S/authz.sh run --base http://localhost:8080      # authorization matrix
bash $S/authz.sh postman > authz.postman_collection.json                        # same matrix for Postman/Newman
bash $S/posture.sh --authorized https://staging.example.com --stack laravel,next # deployed-app check
```

Scanner hits are **leads to verify, not findings**, and zero leads does not mean the code is safe. Comment lines are skipped (except for secret patterns and agent instruction files). Tests and vendor/build/generated folders are excluded where that reduces noise. Leads on injection, auth, secrets, SSRF, deserialization, traversal, privilege fields and agent config are marked high-signal (SARIF `error`, `security-severity` 7.5); the rest are audit hints.

### Noise control

| Mechanism | Where | Use it for |
|---|---|---|
| Inline suppression | `// appsec-ignore: INJ1 id is cast to int by the route` on the line or the line above (any comment syntax; without IDs it hides every check on that line) | a reviewed false positive, next to the code |
| Accepted risks | `.appsec-review/accepted.txt`: `ID path-glob[:line] until=YYYY-MM-DD reason` | a known issue with an owner and an expiry date (warns when expired) |
| Baseline | `scan.sh all --write-baseline .appsec-review/baseline.tsv`, then used automatically | adopting the scanner on legacy code: only new leads show; fingerprints ignore line numbers; `baseline-stale=` tells you what to prune |
| Project precedents | `.appsec-review/precedents.md` (template in `templates/`) | facts the model reviewer should know ("Prisma only -> SQLi only via `$queryRawUnsafe`") |
| Settings | `.appsec-review/config`: `gate=`, `quick_max_lines=`, `exclude=`, `baseline=`, `cache=` | project defaults |
| Project patterns | `.appsec-review/patterns.txt`, e.g. `X1 ~~ - ~~ @PHP ~~ - ~~ acrossTenants[(] ~~ - ~~ tenant scope bypass: authorized paths only (X1)` | your own escape hatches and footguns |

Suppressions are never silent, and a diff cannot judge itself:
- **Diff mode reads all of these files from the base revision.** A pull request that adds `* ** fp` to the accepted risks, `exclude=.*` or `gate=off` to the settings, or entries to the baseline changes nothing about its own scan.
- **Changing these files is itself a lead (DES12), as is changing `.gitattributes` or a scanner's ignore file.** Adding an inline suppression is a DES12 lead too, and so is a new line that ends up under an existing suppression comment.
- **Robustness:**
  - DES12 can't be suppressed;
  - an invalid `exclude` regex is ignored;
  - a scanner engine error makes the result `risk=high` and fails `--strict`;
  - symlinked settings files are never followed;
  - `--write-baseline` refuses symlinks and paths outside the repository.
- **Every header shows the counts** of `ignored=`, `accepted=` and `baselined=` leads.

### CI and git hooks

**GitHub Actions** - SARIF goes to code scanning and a Markdown summary to the job page:

```yaml
on: pull_request
permissions: { contents: read, security-events: write }
jobs:
  appsec-review:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1 # v7.0.1
        with: { fetch-depth: 0, persist-credentials: false }
      - uses: dockcodes/appsec-review@v1.0.0     # pin to a commit SHA in production
        with: { fail-on-leads: "false" }
```

**GitLab CI** - the MR Code Quality widget (works in GitLab Free). The job sees your CI variables, so pin both the template and the tool to a release commit:

```yaml
include:
  - remote: "https://raw.githubusercontent.com/dockcodes/appsec-review/<release-commit-sha>/ci/gitlab/appsec-review.gitlab-ci.yml"
    integrity: "sha256-<base64 digest of the file>"   # GitLab 17.9+
variables:
  APPSEC_REVIEW_REF: "<release-commit-sha>"
  APPSEC_REVIEW_STRICT: "1"                           # optional: fail the job when leads remain
```

**pre-commit** (`.pre-commit-config.yaml`):

```yaml
- repo: https://github.com/dockcodes/appsec-review
  rev: v1.0.0
  hooks: [{ id: appsec-review }]      # also: appsec-review-push (pre-push), appsec-review-audit (manual)
```

**Lefthook / Husky** - with the repo vendored or cloned into `tools/appsec-review`:

```yaml
# lefthook.yml
pre-commit:
  commands:
    appsec-review:
      run: bash tools/appsec-review/plugins/appsec-review/skills/security-check/scripts/scan.sh diff HEAD --strict
```

```sh
# .husky/pre-commit
bash tools/appsec-review/plugins/appsec-review/skills/security-check/scripts/scan.sh diff HEAD --strict
```

**Commit/PR gate inside Claude Code.** The plugin's hook runs `gate.sh` before `git commit`/`push`, `gh pr create` and `glab mr create`:
- **`auto` (default):** the scanner triages the exact diff. A low-risk diff passes: no leads, no security-sensitive paths, at most `quick_max_lines` changed lines (default 120). Anything else needs the security-check skill to review that diff; the skill finishes with `scripts/mark-checked.sh`. The block message tells the agent the risk level and which areas to focus on.
- **`strict`:** every code diff needs the review.
- **`off`:** no gate.

In every mode, a diff reviewed with unresolved Critical/High findings is blocked, and any edit after the review requires a new one.

## Other AI coding tools

The skill follows the open [Agent Skills](https://agentskills.io) format. `install.sh` sets it up for tools that read skills from `.agents/skills/` and instructions from `AGENTS.md`:

| Tool | Skill (project / user) | Instructions | Commit gate |
|---|---|---|---|
| Claude Code | plugin (or `.claude/skills/`) | `CLAUDE.md` | plugin `PreToolUse` hook; the git hook works too |
| Codex | `.agents/skills/` / `~/.agents/skills/` | `AGENTS.md` | git hook |
| GitHub Copilot (VS Code, CLI, cloud agent) | `.agents/skills/`, `.github/skills/` / `~/.copilot/skills/` | `AGENTS.md`, `.github/copilot-instructions.md` | git hook |
| Cursor | `.agents/skills/`, `.cursor/skills/` / `~/.agents/skills/` | `AGENTS.md` | git hook |
| Gemini CLI | `.agents/skills/`, `.gemini/skills/` / `~/.agents/skills/` | `GEMINI.md` | git hook |
| Windsurf / Devin | `.agents/skills/` / `~/.agents/skills/` | `AGENTS.md` | git hook |

`install.sh [--global] [--no-hook] [--uninstall] [PROJECT_DIR]`:
- copies the skill to `.agents/skills/security-check` (with `--global`: `~/.agents/skills/security-check`, plus `~/.copilot/skills` when that folder exists);
- adds a marked block with the rules to `AGENTS.md`, and to `CLAUDE.md`, `GEMINI.md` and `.github/copilot-instructions.md` when the project uses them. The block points to the skill's `SKILL.md`, so tools without skill support can still follow it;
- writes `.git/hooks/pre-commit`, which runs `scripts/gate-check.sh` from a second copy in `.git/appsec-review/skill` (a checked-out branch can't change it), the same check as the Claude Code hook: triage, then a block until `mark-checked.sh` has recorded a review of this exact diff with no unresolved Critical/High. It doesn't overwrite an existing hook or write into `core.hooksPath` (husky, lefthook); it prints the line to add instead;
- when the project had no pending changes, records the install itself as checked, so committing it isn't blocked.

Running it again updates everything in place. It never writes through symlinks.

`${CLAUDE_SKILL_DIR}` in `SKILL.md` means "this skill's folder". Claude Code fills it in; other tools resolve it from where `SKILL.md` is.

The scanner skips the content of an installed copy under `.agents/skills/`, `.claude/skills/` and similar folders (its own patterns would be noise) and reports any change to it as a DES12 lead. It also checks the agent config of these tools: Codex `config.toml` and `hooks.json`, `.github/hooks`, `.cursor/hooks.json`, `.gemini/settings.json`, `.devin/*.json`, skills and rules folders (AGT1-AGT4).

Tool-native hooks (Codex `.codex/hooks.json`, Gemini CLI `BeforeTool`, Copilot `preToolUse`, Cursor `beforeShellExecution`) can stop a command before it runs, but their formats differ and some are still in preview, so `install.sh` doesn't write them. `hooks/gate.sh` reads `tool_input.command` and `cwd` from stdin and blocks with exit code 2, which matches the Codex `PreToolUse` contract.

## Requirements

- `bash` 3.2+, `git` 2.13+ and any POSIX `awk`. The fastest installed awk is used (mawk, then gawk, then awk). A diff scan takes seconds; a full audit scan of a ~3,500-file repository takes about a minute with BSD awk and is faster with `brew install mawk`. Tested on BSD awk (macOS), gawk, mawk (the Debian/Ubuntu default) and BusyBox (Alpine). Override with `SECURITY_SCAN_AWK=gawk`.
- `curl` for `posture` and `authz`. `openssl` is optional, for TLS checks. `jq` is optional for the gate, which falls back to sed.

## Limits

This is a reviewer's checklist, a pattern scanner and a set of verification tools. It is not a SAST engine or a penetration test. It finds what a careful reviewer would find in the code in front of it, and the authz/posture tools verify what you point them at.
- The scanner matches lines (with +/-N-line and whole-file context); it does not track data flow across the program. Run a real SAST tool too; `tools.sh` wires in Semgrep when it is installed.
- The model review is non-deterministic and can miss issues, especially in authorization logic and race conditions; independent studies of LLM security review report low recall. That is why this tool adds a deterministic scanner, explicit checklists, a disprove pass, an authorization matrix you can run, and evals.
- Reviewed code is untrusted input to the model. The reviewer is told to treat it as data, but don't run model reviews with write access on untrusted pull requests.
- The deterministic tools treat the scanned repository as untrusted: file names, settings, suppressions, symlinks and `.gitattributes` from the scanned repo cannot run code, read files outside it or quietly turn the scan off. `tests/tamper-test.sh` and `tests/scan-security-test.sh` cover this.
- The git hook runs its own copy from `.git/`, but an agent follows the copy in `.agents/skills/`, which a branch can edit. A change there is a DES12 lead and the rules tell agents not to run its scripts; still, review such branches yourself. In CI, run a pinned release (the GitHub Action or the GitLab template), not the in-repo copy.
- If the hook's files are missing, it blocks the commit (fail closed) and says how to reinstall.
- The git hook can be skipped with `--no-verify`. The rules tell agents not to; the Claude Code hook can't be skipped that way.
- The gate matches `git commit`/`git push` anywhere in a command, including inside quoted text or a heredoc. Outside a git repository it blocks such a command, so it fails closed.
- Use it alongside dependency audits, a SAST tool and periodic professional testing.

## Development

- Tests: `bash tests/all.sh` runs the pattern lint, scanner snapshots, tampering regressions, scanner features, the gate, the installer and git hook, posture and authz. `bash tests/docker-awks.sh` repeats them on mawk, gawk and BusyBox. Try one fixture with `bash tests/try.sh tests/fixture/stacks/<id>`.
- Benchmarks: `bash bench/run.sh` scores the scanner on OWASP Benchmark (Java, Python) and Juice Shop.
- Evals: `claude plugin eval plugins/appsec-review --scaffold --allow-tools Bash` (paid model calls; in CI via the manual `evals` workflow).
- How to add a check, a stack or a pattern: [CONTRIBUTING.md](../CONTRIBUTING.md). Run `claude plugin validate . --strict` before a PR. Bump `version` in `plugin.json` for every release - users stay on the old version until it changes.
