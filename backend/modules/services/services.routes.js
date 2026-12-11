const express = require('express');
const router = express.Router();
const servicesController = require('./services.controller');
const { requireAuth } = require('../../middleware/auth.middleware');

router.use(requireAuth);
router.get('/', servicesController.getAll);
router.post('/', servicesController.create);
router.put('/:id', servicesController.update);
router.delete('/:id', servicesController.remove);

module.exports = router;
