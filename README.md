# AppSec Review

Security checks for apps you build with AI coding tools: Claude Code, Codex, GitHub Copilot, Cursor, Gemini CLI, Windsurf and others.

When AI writes your app, it's easy to ship a security hole without noticing. A visitor makes themselves admin, one customer sees another customer's invoices, or a secret key ends up in the code. AppSec Review makes your AI check every change for problems like these before it's saved. It tells you in plain words what's wrong and fixes it when you ask.

You don't need to know security. Install it once, and your AI does the checking.

## What it catches

A few real examples:
- Someone registers and becomes admin by changing a hidden field in the sign-up form.
- A logged-in user changes `/invoices/123` to `/invoices/124` in the address bar and sees someone else's invoice.
- A password or API key is written straight into the code.
- After an admin uses "log in as this customer", the next person who logs in gets admin rights.
- The "5 login attempts" limit is bypassed by faking the visitor's IP address.
- A page with personal data gets cached and shown to other visitors.
- A test that checked "other users can't open this" is quietly changed so it always passes.
- Text typed by a user ends up inside a database query or a web page without protection.

It knows the popular tools: WordPress, PrestaShop, Joomla, Laravel, Symfony, Django, Rails, Next.js, Nuxt, React, Vue, Spring, .NET, Go and [30+ more](docs/advanced.md#what-you-get).

## What you need

- **An AI coding tool**: Claude Code, Codex, GitHub Copilot, Cursor, Gemini CLI, Windsurf, or another tool that reads `AGENTS.md`.
- **macOS or Linux.** Windows hasn't been tested yet; if something doesn't work there, use WSL.
- **Your project in git.** Git keeps the history of your changes, and the check looks at what changed. Not using git yet? Tell your AI: *"Set up git in this project and make the first commit."*

## Install

Pick the part for your tool.

| Tool | How to install | Commit blocked until checked |
|---|---|---|
| Claude Code | plugin (below) | yes |
| Codex, GitHub Copilot, Cursor, Gemini CLI, Windsurf | `install.sh` (below) | yes, by a git hook |
| Any other tool that reads `AGENTS.md` | `install.sh` (below) | yes, by a git hook |

### Claude Code

Type in Claude Code:

```
/plugin marketplace add dockcodes/appsec-review
/plugin install appsec-review@dock-tools
```

Restart Claude Code. Then turn on automatic checks: copy this whole block and send it to Claude in your project (once per project):

```
Add this section to CLAUDE.md in this project:

## Security
- After every code change, before handing it over or committing, run the
  `security-check` skill in diff mode.
- Large changes (>15 files or >400 lines) and full audits go to the `security-reviewer` subagent.
- Before building payments, logins, roles or anything with customer data,
  run `security-check` in design mode and put the threat model in the plan.
- Fix Critical/High findings immediately with a test; list Medium/Low in the summary.
```

`CLAUDE.md` is a file of instructions that Claude reads at the start of every session. Want this in all your projects? Ask Claude to add the same section to `~/.claude/CLAUDE.md`.

### Codex, GitHub Copilot, Cursor, Gemini CLI, Windsurf and others

Open a terminal in your project folder and run:

```
git clone --depth 1 --branch v1.0.0 https://github.com/dockcodes/appsec-review ~/appsec-review
bash ~/appsec-review/install.sh
```

Not sure how? Send these two lines to your AI tool and ask it to run them in your project.

What it does, once per project:
- puts the security checklist in `.agents/skills/security-check` (the folder these tools read skills from);
- adds the security rules to `AGENTS.md` (also to `CLAUDE.md` and `GEMINI.md` if your project has them);
- adds a git hook that stops commits nobody has checked.

Commit the new files, so everyone on the project (and cloud agents) gets them. Run `install.sh` again in each project where you want the checks. Options:
- `--global` keeps the checklist in your home folder (`~/.agents/skills`), shared by all projects;
- `--uninstall` removes everything it added;
- to update, delete `~/appsec-review`, clone the new version and run `install.sh` again.

## How it works day to day

You work as usual:
1. After the AI changes code, it checks the change. Small, harmless changes (a label, a color) pass in about a second, without a full AI review.
2. Before every commit (saving a version in git), the plugin or the git hook checks that the review was done. If it wasn't, the commit is stopped and the AI runs the review first. You don't have to do anything.
3. If the review found serious problems (Critical or High), the commit stays blocked until they're fixed.

In a brand-new git repository, the first review covers the whole project, so it can take a few minutes. After that, only the changes are reviewed.

## Reading the report

```
SECURITY diff - 2 findings (1/1/0/0)
[C] BL1 app/Http/Requests/RegisterRequest.php:18 - any visitor can register as admin by sending the admin role_id. Fix: ...
[H] AC2 app/Http/Controllers/InvoiceController.php:42 - any logged-in user can read any invoice by changing the id. Fix: ...
Next: say "fix them" and I'll fix the Critical/High findings with tests.
```

Each line is one problem: how serious it is, a [code](#what-the-codes-mean) for the type of problem, the file and line where it is, and what an attacker can do.

| Mark | Means | What to do |
|---|---|---|
| `[C]` Critical | Anyone can take over the app or steal data. | Fix now. Don't publish until it's fixed. |
| `[H]` High | Serious, e.g. one user can see another user's data. | Fix now. |
| `[M]` Medium | Real, but harder to abuse or the damage is limited. | Fix soon. |
| `[L]` Low | Extra protection. | Fix when you have time. |

**To fix:** say *"fix the Critical and High findings"*. The AI fixes them and adds a test that proves the attack no longer works.

**False alarm?** Tell the AI why, e.g. *"AC2 in InvoiceController is a false alarm, that page is for admins only"*. It checks again. If it really is safe and you agree, it adds a short `appsec-ignore` comment with the reason, so the alarm doesn't come back. These comments are always shown in later reviews, so nothing gets hidden quietly.

## What you can ask for

Write normally, in any language:

| Ask your AI | When | What happens |
|---|---|---|
| *"Check the security of my latest changes"* | any time | Reviews only what you changed. |
| *"Plan the security of [payments / login / user roles] before we build it"* | before building something important | It lists what could go wrong and adds protections to the plan. |
| *"Do a full security audit of this project"* | before launch, then every few months | Reviews the whole project. Takes longer and uses more tokens. |
| *"Describe the security of this project: roles and who can see what"* | once, at the start | It writes `.appsec-review/profile.md`, and later reviews use it. |
| *"Test whether users can see or change each other's data"* | before launch, and after changes to roles or permissions | It lists every page and API address of your app and tests them as different users on your computer. |
| *"Check my live site https://example.com - it's mine"* | after you publish | Looks for exposed files (`.env`, `.git`), debug pages and missing security settings. It only reads pages and doesn't attack anything. Use it only on sites you own. |

## Before you go live

1. *"Do a full security audit of this project."* Fix every Critical and High finding.
2. *"Test whether users can see or change each other's data."* Your app has to run on your computer; the AI creates test accounts or tells you what it needs. Test logins are saved in `.appsec-review/authz/actors.env`. Never commit this file: it belongs in `.gitignore`, and the tool warns you if it isn't there.
3. Publish the app, then: *"Check my live site https://... - it's mine."*
4. Keep passwords and API keys in `.env` or in your hosting settings, never in the code. If a key ever got into git, change the key itself. Deleting it from the code is not enough, because it stays in the git history.

## When a commit is blocked

- *"... has not been security-checked"*: there are changes nobody has reviewed yet. The AI usually runs the review on its own. If it doesn't, say *"run the security check"*.
- *"... left N Critical / N High finding(s) unresolved"*: serious problems are still open. Say *"fix them"*.
- *"cannot write .../checked"*: your tool doesn't let the AI write to the `.git` folder. Allow that command when the tool asks.
- To switch the block off for one session (not recommended), start your tool with `APPSEC_REVIEW_GATE=off` in front, e.g. `APPSEC_REVIEW_GATE=off claude` or `APPSEC_REVIEW_GATE=off codex`.

## What the codes mean

| Code | Plain meaning |
|---|---|
| AC | Access: who can see or change what |
| BL | Abusing how the app works: making yourself admin, changing prices, skipping steps |
| AUTH | Login, passwords, sessions, "remember me", two-factor login |
| INJ | Injection: text typed by an attacker runs as a database query or a command |
| XSS | An attacker's script runs in other users' browsers |
| CRY | Encryption, storing passwords, secret keys |
| CFG | Server and app settings: debug mode, security headers, CORS |
| SC | Third-party packages and the build pipeline |
| INT | Trusting data that can be forged: webhooks, prices sent by the browser |
| RF | Your server fetching or redirecting to an address the attacker chooses; forged requests (CSRF) |
| FILE | Uploads, downloads, file paths |
| LOG | Logs: important events missing, or secrets written into them |
| ERR | Error handling, limits, timeouts, money calculations |
| DES | Design problems, weakened security tests, hidden suppressions |
| AI | AI features in your app: prompt injection, tools the AI can call |
| AGT | Settings of AI coding tools: `.claude/`, `CLAUDE.md`, MCP servers |
| other (LAR, WP, NEXT...) | A rule for one framework (Laravel, WordPress, Next.js...) |

## Good to know

- It doesn't guarantee that your app is safe. It catches common, costly mistakes. If your app handles money, health data or many users, also pay for a professional security test.
- The AI review can miss things or raise false alarms. That's why it also runs fixed rules and tests you can repeat.
- Small, harmless changes skip the AI review. Bigger or risky changes use tokens like any other AI task.
- The rule scanner runs on your computer, offline.

## For developers

The standalone scanner, CI (GitHub, GitLab, pre-commit), noise control, benchmarks and a comparison with other tools are in [docs/advanced.md](docs/advanced.md). To contribute, see [CONTRIBUTING.md](CONTRIBUTING.md).

## License

Code: MIT. Checklists and documentation: CC BY-SA 4.0 (adapted from OWASP material). See [LICENSE](LICENSE) and [NOTICE](NOTICE). Not affiliated with or endorsed by the OWASP Foundation. OWASP® is a registered trademark of the OWASP Foundation, Inc.
