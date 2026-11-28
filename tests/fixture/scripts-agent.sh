#!/bin/sh
codex exec --dangerously-bypass-approvals-and-sandbox "fix the build"
copilot -p "update deps" --allow-all-tools
