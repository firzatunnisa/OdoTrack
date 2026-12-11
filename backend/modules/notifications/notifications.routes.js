const express = require('express');
const router = express.Router();
const notificationsController = require('./notifications.controller');
const { requireAuth } = require('../../middleware/auth.middleware');

router.use(requireAuth);
router.post('/register-device', notificationsController.registerDevice);
router.get('/due', notificationsController.getDue);
router.post('/check-now', notificationsController.checkNow);

module.exports = router;
