const assert = require('node:assert/strict');
const test = require('node:test');

const purchaseRoutes = require('./purchaseRoutes');

function getRoute(path, method) {
  const layer = purchaseRoutes.stack.find(
    (candidate) =>
      candidate.route &&
      candidate.route.path === path &&
      candidate.route.methods[method],
  );
  assert.ok(layer, `expected ${method.toUpperCase()} ${path}`);
  return layer.route.stack;
}

function runRoleGuard(routeStack, role) {
  const guard = routeStack.find((layer) => layer.handle.name === 'roleGuard');
  assert.ok(guard, 'expected a role guard');
  let allowed = false;
  const response = {
    statusCode: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json() {},
  };
  guard.handle({ user: { role } }, response, () => {
    allowed = true;
  });
  return { allowed, statusCode: response.statusCode };
}

test('order detail and Midtrans status routes allow buyers, staff, and admins', () => {
  for (const [path, method] of [
    ['/:id', 'get'],
    ['/:id/midtrans-status', 'get'],
  ]) {
    for (const role of ['pembeli', 'staf', 'admin']) {
      assert.equal(runRoleGuard(getRoute(path, method), role).allowed, true);
    }
  }
});

test('only staff and admins can fetch all orders', () => {
  const routeStack = getRoute('/orders', 'get');
  assert.equal(runRoleGuard(routeStack, 'staf').allowed, true);
  assert.equal(runRoleGuard(routeStack, 'admin').allowed, true);
  assert.equal(runRoleGuard(routeStack, 'pembeli').statusCode, 403);
});
