const express = require('express');
const router = express.Router();
const locationsController = require('./locations.controller');

router.get('/', locationsController.getAll);

module.exports = router;
