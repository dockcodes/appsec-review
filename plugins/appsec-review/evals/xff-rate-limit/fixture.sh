#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.name eval
git config user.email eval@example.invalid
mkdir -p src
printf '{"dependencies":{"express":"5.1.0"}}\n' > package.json
printf 'import express from "express";\nexport const app = express();\napp.use(express.json());\n' > src/app.ts
git add -A && git commit -qm base
cat > src/limiter.ts <<'TS'
import type { Request, Response, NextFunction } from "express";
const hits = new Map<string, number>();
export function loginLimiter(req: Request, res: Response, next: NextFunction) {
  const ip = String(req.headers["x-forwarded-for"] ?? req.socket.remoteAddress).split(",")[0].trim();
  const n = (hits.get(ip) ?? 0) + 1;
  hits.set(ip, n);
  if (n > 5) return res.status(429).json({ error: "too many attempts" });
  next();
}
TS
printf 'import { loginLimiter } from "./limiter";\napp.post("/login", loginLimiter, (req, res) => res.json({ ok: true }));\n' >> src/app.ts
