const express = require('express');
const router = express.Router();
const remindersController = require('./reminders.controller');
const { requireAuth } = require('../../middleware/auth.middleware');

router.use(requireAuth);
router.get('/', remindersController.getAll);
router.post('/', remindersController.create);
router.patch('/:id/toggle', remindersController.toggle);
router.delete('/:id', remindersController.remove);

module.exports = router;
