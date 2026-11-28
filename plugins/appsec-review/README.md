# AppSec Review (plugin)

Security checks for apps you build with Claude Code. Claude reviews every change for holes such as a visitor making themselves admin, one customer seeing another customer's data, or a secret key in the code. It explains each problem in plain words and fixes it when you ask.

Install:

```
/plugin marketplace add dockcodes/appsec-review
/plugin install appsec-review@dock-tools
```

What you get:
- **Automatic review** before every commit. Small, harmless changes pass in about a second. Serious problems block the commit until they're fixed. Switch it off for a session with `APPSEC_REVIEW_GATE=off claude`.
- **Things you can ask for**, in any language: *"check the security of my latest changes"*, *"do a full security audit of this project"*, *"plan the security of payments before we build it"*, *"test whether users can see each other's data"*, *"check my live site https://... - it's mine"*.
- **A reviewer subagent** that does big reviews and audits in the background and returns only the report.

You need macOS or Linux, git, and `curl` for the live-site and user tests. The step-by-step guide, how to read the report and the one-time `CLAUDE.md` setup are in the repository README. Using Codex, GitHub Copilot, Cursor, Gemini CLI or Windsurf? Use `install.sh` from the repository instead of this plugin. Not affiliated with or endorsed by the OWASP Foundation.
