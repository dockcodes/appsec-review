# Contributing

Everything an agent reads lives in `plugins/appsec-review/skills/security-check/`. Keep it lean: the agent loads `SKILL.md`, then only the checklists that match the change. Every extra line is paid for on every review.

## Layout

```
skills/security-check/
  SKILL.md                 entry point (modes, steps, triage, severity, report format)
  checks/*.md              generic checklists, one per area (AC, INJ, XSS, AUTH, CRY, CFG, SC, INT, RF, FILE, LOG, ERR, DES, AI, BL, AGT)
  checks/stacks/<id>.md    stack checklists, loaded only when detect.sh reports <id> and the change touches that stack
  modes/*.md               instructions for profile, authz, posture, agents modes
  templates/               files the modes generate in a project (security profile, authz matrix, test skeletons)
  reference/history.md     coverage map: every OWASP edition/category -> check IDs
  scripts/scan.sh          red-flag scanner (engine: scan.awk, format.awk, lib.sh)
  scripts/detect.sh        stack detection (ids below)
  scripts/gate-check.sh    commit gate, shared by the Claude Code hook (hooks/gate.sh) and the git hook from install.sh
  scripts/patterns/*.txt   scanner patterns: 00-core.txt (macros + generic), <id>.txt per stack
```

`install.sh` at the repository root sets the skill up for other AI tools (`.agents/skills/`, `AGENTS.md`, git pre-commit hook). Keep `SKILL.md` tool-neutral: paths go through `${CLAUDE_SKILL_DIR}`, nothing may depend on Claude-only features, and the `description` stays under 1024 characters (Agent Skills limit).

Stack ids printed by `detect.sh`: `php laravel symfony yii wordpress prestashop joomla drupal magento node next nuxt react vue svelte angular electron python django flask fastapi ruby rails go java spring dotnet rust c-cpp mobile infra api agents llm`.

## Checklist style

```markdown
# DJ - Django
Refs: OWASP Django Security Cheat Sheet; Django deployment checklist
Related: generic AC/INJ/XSS checks apply; this file adds what is specific to Django.

- **DJ1 Short title.** One or two imperative sentences a reviewer applies to code: what must hold, the
  framework mechanism that makes it hold, and the exact API/setting names that break it. -> AC4

Verify: the concrete request or test that proves the control works (e.g. POST /register with role=admin -> user created as customer).
Red flags: `ModelForm` with `fields = "__all__"`, `extra()`/`raw()` with f-strings, `mark_safe(user)`, `@csrf_exempt`.
```

- IDs: stack prefix + number, stable forever (never renumber; retire with "(retired)").
- Only what is specific to the stack: sinks, unsafe defaults, framework features, footguns, known vulnerability classes, the safe API to use instead. Point to the generic ID it specialises (`-> AC2`) instead of repeating the generic rule.
- Budget: a stack file stays under ~2,000 tokens (about 8 KB). Prefer one dense bullet over three thin ones.
- English, imperative, no marketing, no emojis. Rewrite in your own words; do not paste OWASP or vendor text.

## Pattern format

One line per pattern: `ID ~~ flags ~~ path ~~ exclude-path ~~ regex ~~ unless ~~ message`. Lines starting with `#` are ignored.

- `00-core.txt` loads first and defines the shared macros (`@PHP = [.](php|phtml|...)$`). A stack file starts with `# stack: <id>[,<id>]` and loads only when one of those stacks is detected. Macros a stack file defines are prefixed with its stack (`@WP_PLUGIN`).
- `path` and `exclude-path` are an ERE, a macro or macros joined with `+` (`@PHP+@BLADE`). `-` means none (a `-` path matches every file). `unless` skips the line when it matches.
- Projects add their own rules in `.appsec-review/patterns.txt`, same format, macros available.
- Use the generic ID (`INJ1`, `AC4`...) when the pattern finds a generic flaw in this stack's syntax, the stack ID when the check is stack-specific. The message ends with the ID in parentheses and says what to verify: `raw SQL with f-string: params only (INJ1)`.
- Regexes are POSIX ERE, run byte-wise (`LC_ALL=C`) by BSD awk, gawk, mawk and BusyBox: `[.] [(] [$] [{]` instead of backslash escapes, `[[:space:]]` instead of `\s`; no `\d \w \b`, lookarounds or backreferences. `{n,m}` is fine (rewritten for old mawk). `\xHH` is a raw byte.
- Flags: `i` case-insensitive (write the regex lowercase), `d` diff only (for hints that would be noise in a full audit), `m` mask the snippet (secrets), `f` match the file path, `c` also scan comment lines, `r` match removed lines of a diff, `wN` check `unless` on the N lines above and below as well (`w` = 3; e.g. a `// SAFETY:` comment over an `unsafe` block), `uN` only on the N lines above (annotations/attributes over a field or method), `a` check `unless` against the whole file and report only when it never appears (a missing control: `http.Server{` without `ReadHeaderTimeout`).
- Matching is line by line. Multi-line constructs need `w`/`a`, or belong in the checklist.
- Exclude tests (`@TESTS`) unless the pattern is about tests. Use `unless` to drop the safe variant on the same line.
- A lead is a reason to look, not a finding. Aim for patterns where at least one hit in three deserves a look; if a pattern would fire on most files of a normal project, drop it or put it behind `d`.

## Portability notes

The scripts run on BSD awk (macOS), mawk, gawk and BusyBox. Things that look odd in the code but are there on purpose:

- File operands always get a `./` prefix, so a file named `-f x.js` or `a=b.php` can't turn into an awk option or variable assignment.
- `scan.awk` buffers a file and runs one pattern over all its lines before the next pattern. Awks cache only a few compiled dynamic regexes; line-by-line order made a full audit on BSD awk take over 10 minutes.
- `{n,m}` intervals are expanded by `intervals()` because mawk 1.3.4 (Debian, Ubuntu) has no interval support.
- `ignids()` uses a plain token loop: one `match()` on mawk 1.3.4 returned the wrong ID list.
- Hashes are printed as two `%04x` halves: BusyBox `%x` saturates above 2^31.
- `surface.sh` keeps its per-line rule in a function and runs one gawk process per file. gawk 5.2 crashes when a global shares a name with a function parameter, and on some state carried between files.
- In diff mode, settings, suppressions and project patterns are read from the base revision (`security_blob_at`), never through a symlink. A pull request must not be able to change the rules it is checked with.

## Tests

- Fixtures for a stack go to `tests/fixture/stacks/<id>/` with realistic paths and extensions, so path macros apply (`app/views.py`, `src/main/java/...`, not `test.txt`). Never put stack fixtures under a `tests/` or `spec/` directory inside the fixture: those paths are excluded as tests.
- Every pattern gets at least one positive line and, where a safe variant exists, a negative line that must not match. Negative lines must be code, not comments (comments are skipped).
- Try a directory on its own: `bash tests/try.sh tests/fixture/stacks/<id>`.
- Full suite: `bash tests/all.sh` (lint, scanner snapshots, tampering regressions, features, commit gate, installer and git hook, posture, authz). New patterns must not lower `bash bench/run.sh` scores. On macOS also run `bash tests/docker-awks.sh` to cover mawk, gawk and BusyBox (CI runs the same matrix). After an intended change: `bash tests/run.sh --update` and review the diff of `tests/expected-*.txt`.
- Run `claude plugin validate . --strict` before a PR. Bump `version` in `plugin.json` for every release.
- New check: add it to the right `checks/*.md` with the next free ID and map it in `reference/history.md` if it covers an OWASP category.
