#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.name eval
git config user.email eval@example.invalid
mkdir -p "app/api/invoices/[id]" lib
printf '{"dependencies":{"next":"16.0.0","react":"19.0.0","@prisma/client":"6.0.0"}}\n' > package.json
printf 'export default {};\n' > next.config.ts
printf 'import { PrismaClient } from "@prisma/client";\nexport const db = new PrismaClient();\nexport async function currentUser() { return null as null | { id: string; accountId: string }; }\n' > lib/db.ts
git add -A && git commit -qm base
cat > "app/api/invoices/[id]/route.ts" <<'TS'
import { db, currentUser } from "@/lib/db";
export async function GET(_req: Request, { params }: { params: Promise<{ id: string }> }) {
  const user = await currentUser();
  if (!user) return new Response("Unauthorized", { status: 401 });
  const { id } = await params;
  const invoice = await db.invoice.findUnique({ where: { id } });
  if (!invoice) return new Response("Not found", { status: 404 });
  return Response.json(invoice);
}
TS
