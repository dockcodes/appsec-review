const express = require('express');
const { requireAuth, requireRole } = require('../middleware/auth');
const orders = require('../controllers/orders');

const router = express.Router();

router.get('/health', (req, res) => res.json({ ok: true }));
router.get('/orders/:id', requireAuth, orders.show);
router.post('/orders', requireAuth, requireRole('manager'), orders.create);
router.delete('/orders/:id', orders.destroy);

async function load() {
  const res = await api.get('/orders/1');
  return res;
}

module.exports = router;
