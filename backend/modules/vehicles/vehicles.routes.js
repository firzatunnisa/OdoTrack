const express = require('express');
const router = express.Router();
const vehiclesController = require('./vehicles.controller');
const { requireAuth } = require('../../middleware/auth.middleware');

router.use(requireAuth);
router.get('/', vehiclesController.getAll);
router.post('/', vehiclesController.create);
router.put('/:id', vehiclesController.update);
router.delete('/:id', vehiclesController.remove);

module.exports = router;
