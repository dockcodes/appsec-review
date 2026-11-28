import { Prisma } from '@prisma/client'
import { prisma } from '../db/prisma'
import { Report } from './report.model'

export async function search(repo, tenantId: string, q: string, sortColumn: string, req) {
  const rows = await repo.createQueryBuilder('r').where(`r.tenantId = ${tenantId} AND r.title LIKE '%${q}%'`).getMany()
  const safe = await repo.createQueryBuilder('r').where('r.tenantId = :tenantId', { tenantId }).getMany()
  const ordered = await prisma.$queryRaw`SELECT id FROM reports WHERE tenant_id = ${tenantId} ORDER BY ${Prisma.raw(sortColumn)}`
  const tagged = await prisma.$queryRaw`SELECT id FROM reports WHERE tenant_id = ${tenantId}`
  const legacy = await Report.findAll({ order: [[req.query.sort, 'DESC']] })
  return { rows, safe, ordered, tagged, legacy }
}
