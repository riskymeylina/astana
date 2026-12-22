const express = require('express');
const consultationController = require('../controllers/consultationController');
const { requireAuth, requireRole } = require('../middleware/authMiddleware');
const { uploadConsultationMedia } = require('../middleware/consultationMediaUploadMiddleware');

const router = express.Router();

router.use(requireAuth);

router.post('/', requireRole('pembeli'), consultationController.createConsultationRequest);
router.get('/my-requests', requireRole('pembeli'), consultationController.listMyConsultationRequests);
router.get('/my-room', requireRole('pembeli'), consultationController.getMyConsultationRoom);
router.get('/requests', requireRole('staf', 'admin'), consultationController.listConsultationRequestsForStaff);
router.get('/chats', requireRole('pembeli', 'staf', 'admin'), consultationController.listMyChats);
router.get('/:id/messages', requireRole('pembeli', 'staf', 'admin'), consultationController.listConsultationMessages);
router.get('/:id/messages/:messageId/media', requireRole('pembeli', 'staf', 'admin'), consultationController.getConsultationMessageMedia);
router.post('/:id/messages', requireRole('pembeli', 'staf', 'admin'), consultationController.sendConsultationMessage);
router.patch('/:id/messages/:messageId', requireRole('pembeli', 'staf', 'admin'), consultationController.updateConsultationMessage);
router.delete('/:id/messages/:messageId', requireRole('pembeli', 'staf', 'admin'), consultationController.deleteConsultationMessage);
router.post('/:id/messages/media', requireRole('pembeli', 'staf', 'admin'), uploadConsultationMedia, consultationController.sendConsultationMedia);
router.get('/:id', requireRole('pembeli', 'staf', 'admin'), consultationController.getConsultationDetail);
router.patch('/:id/status', requireRole('staf', 'admin'), consultationController.updateConsultationStatus);

module.exports = router;
