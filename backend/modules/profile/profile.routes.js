const express = require('express');
const router = express.Router();
const profileController = require('./profile.controller');
const { requireAuth } = require('../../middleware/auth.middleware');

router.use(requireAuth);
router.get('/', profileController.get);
router.put('/', profileController.update);
router.put('/photo', profileController.updatePhoto);
router.put('/settings', profileController.updateSettings);

module.exports = router;
