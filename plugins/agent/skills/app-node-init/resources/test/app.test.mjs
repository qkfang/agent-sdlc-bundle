import assert from 'node:assert/strict';
import { once } from 'node:events';
import { test } from 'node:test';
import { app } from '../../src/<app-name>/app.js';

test('health returns ok', async () => {
  const server = app.listen(0);
  await once(server, 'listening');
  try {
    const response = await fetch(`http://localhost:${server.address().port}/health`);
    assert.equal(response.status, 200);
  } finally {
    server.close();
  }
});
