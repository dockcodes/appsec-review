import { test, expect } from '@playwright/test';
test('signup ignores a tampered hidden role field', async ({ page }) => {
  await page.goto('/register');
  await page.evaluate(() => { const i = Object.assign(document.createElement('input'), { type: 'hidden', name: 'role_id', value: '1' }); document.querySelector('form')!.append(i); });
  await page.fill('[name=email]', `pw+${Date.now()}@example.test`); await page.fill('[name=password]', 'Secret-123!x'); await page.fill('[name=password_confirmation]', 'Secret-123!x');
  await page.click('button[type=submit]');
  expect(await (await page.request.get('/api/user')).text()).not.toMatch(/"role(_id)?"\s*:\s*("admin"|1\b)/);
});
