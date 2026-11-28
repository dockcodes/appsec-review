import request from 'supertest';
import { app, tokenFor, seed } from './helpers';
it('denies guest/other tenant and keeps role out of signup', async () => {
  const { invoiceA, ownerA, userB } = await seed();
  await request(app).get(`/api/invoices/${invoiceA.id}`).expect(401);
  await request(app).get(`/api/invoices/${invoiceA.id}`).set('Authorization', `Bearer ${tokenFor(userB)}`).expect(404);
  const res = await request(app).post('/api/register').send({ email: 'x@example.test', password: 'Secret-123!x', role: 'admin', tenantId: ownerA.tenantId });
  expect(res.body.user?.role ?? 'none').not.toBe('admin');
});
