const test = require('node:test');
const assert = require('node:assert/strict');
const { validateVehiclePayload } = require('../modules/vehicles/vehicles.service');
const { signToken, verifyToken } = require('../utils/jwt.util');
const { saveBase64Image } = require('../utils/imageStorage');

test('validateVehiclePayload accepts valid Indonesian plates including optional suffix and 0', () => {
  assert.equal(validateVehiclePayload({ name: 'Scoopy', plate: 'BA 4321 KZ', year: 2021, odometer: 12000 }), null);
  assert.equal(validateVehiclePayload({ name: 'Vario', plate: 'B 0123', year: 2024, odometer: 0 }), null);
});

test('validateVehiclePayload rejects invalid year or negative odometer', () => {
  assert.ok(validateVehiclePayload({ name: 'Scoopy', plate: 'BA 4321 KZ', year: 1970, odometer: 100 }));
  assert.ok(validateVehiclePayload({ name: 'Scoopy', plate: 'BA 4321 KZ', year: 2021, odometer: -5 }));
});

test('jwt.util signs and verifies user payload', () => {
  const token = signToken({ id: 'u_test', email: 'test@odotrack.id', name: 'Tester' });
  const decoded = verifyToken(token);
  assert.equal(decoded.id, 'u_test');
  assert.equal(decoded.email, 'test@odotrack.id');
});

test('imageStorage preserves existing /uploads/ and http URLs without rewriting', () => {
  assert.equal(saveBase64Image('/uploads/avatar_1.jpg'), '/uploads/avatar_1.jpg');
  assert.equal(saveBase64Image('https://example.com/img.png'), 'https://example.com/img.png');
  assert.equal(saveBase64Image(''), null);
});
