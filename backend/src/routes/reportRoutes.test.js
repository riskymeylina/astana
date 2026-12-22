const assert = require('node:assert/strict');
const test = require('node:test');

const reportRoutes = require('./reportRoutes');

function getRoleGuard(path) {
  const layer = reportRoutes.stack.find(
    (candidate) => candidate.route && candidate.route.path === path,
  );
  assert.ok(layer, `expected report route ${path}`);
  const guard = layer.route.stack.find(
    (routeLayer) => routeLayer.handle.name === 'roleGuard',
  );
  assert.ok(guard, `expected a role guard on ${path}`);
  return guard.handle;
}

test('staff and admins can access transaction summaries and reports', () => {
  for (const path of ['/global', '/sales', '/availability', '/transactions']) {
    const guard = getRoleGuard(path);
    for (const role of ['staf', 'admin']) {
      let nextCalled = false;
      const response = {
        statusCode: null,
        status(code) {
          this.statusCode = code;
          return this;
        },
        json() {},
      };

      guard({ user: { role } }, response, () => {
        nextCalled = true;
      });

      assert.equal(nextCalled, true, `${role} should access ${path}`);
    }
  }
});

test('buyers cannot access staff transaction reports', () => {
  const guard = getRoleGuard('/transactions');
  let nextCalled = false;
  const response = {
    statusCode: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json() {},
  };

  guard({ user: { role: 'pembeli' } }, response, () => {
    nextCalled = true;
  });

  assert.equal(nextCalled, false);
  assert.equal(response.statusCode, 403);
});
