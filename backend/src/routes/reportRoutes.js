const express = require('express');
const reportController = require('../controllers/reportController');
const { requireAuth, requireRole } = require('../middleware/authMiddleware');

const router = express.Router();

router.use(requireAuth);

router.get('/global', requireRole('staf', 'admin'), reportController.getGlobalReport);
router.get('/sales', requireRole('staf', 'admin'), reportController.getSalesReport);
router.get('/availability', requireRole('staf', 'admin'), reportController.getAvailabilityReport);
router.get('/transactions', requireRole('staf', 'admin'), reportController.getTransactions);

module.exports = router;
