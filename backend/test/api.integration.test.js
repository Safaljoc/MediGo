// Destructive only to a dedicated test database. Run separately after starting API
// against an empty test database; never use real provider/request data.
import test from 'node:test';
import assert from 'node:assert/strict';
const enabled = process.env.MEDIGO_TEST_API === 'yes';
const base = process.env.TEST_API_URL || 'http://localhost:8080';
async function call(path, body, token, method = 'POST') {
  const r = await fetch(base + path, {
    method,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
    },
    ...(body ? { body: JSON.stringify(body) } : {}),
  });
  return { status: r.status, data: await r.json() };
}
test(
  'requester cannot accept and cannot create two active requests',
  { skip: !enabled },
  async () => {
    const suffix = crypto.randomUUID();
    const account = await call('/auth/register', {
      name: 'Integration requester',
      email: `test-${suffix}@example.com`,
      phone: '9800000000',
      password: 'TestPassword123!',
      role: 'requester',
    });
    assert.equal(account.status, 201);
    const t = account.data.token;
    try {
      const first = await call('/requests', { coordinates: [85.32, 27.71] }, t);
      assert.equal(first.status, 201);
      const duplicate = await call(
        '/requests',
        { coordinates: [85.32, 27.71] },
        t,
      );
      assert.equal(duplicate.status, 409);
      const forbidden = await call(`/requests/${first.data._id}/accept`, {}, t);
      assert.equal(forbidden.status, 403);
      const cancel = await call(
        `/requests/${first.data._id}/status`,
        { status: 'cancelled' },
        t,
      );
      assert.equal(cancel.status, 200);
    } finally {
      await call('/me', null, t, 'DELETE');
    }
  },
);

test(
  'only one driver accepts and only the assignee can share location',
  {
    skip: !enabled || !process.env.TEST_MONGODB_URI,
  },
  async () => {
    const { default: mongoose } = await import('mongoose');
    const { User, Request } = await import('../src/models.js');
    await mongoose.connect(process.env.TEST_MONGODB_URI);
    const accounts = [];
    const coordinates = [85.32, 27.71];

    async function register(role) {
      const email = `test-${crypto.randomUUID()}@example.com`;
      const result = await call('/auth/register', {
        name: `Integration ${role}`,
        email,
        phone: '9800000000',
        password: 'TestPassword123!',
        role,
      });
      assert.equal(result.status, 201);
      accounts.push(result.data.user.id);
      if (role === 'driver') {
        await User.updateOne({ email }, { $set: { approved: true } });
        const updated = await call(
          '/driver',
          {
            coordinates,
            available: true,
          },
          result.data.token,
          'PUT',
        );
        assert.equal(updated.status, 200);
      }
      return result.data.token;
    }

    try {
      const requester = await register('requester');
      const drivers = [await register('driver'), await register('driver')];
      const incident = await call('/requests', { coordinates }, requester);
      assert.equal(incident.status, 201);
      const visible = await call('/requests', null, requester, 'GET');
      assert.equal(visible.status, 200);
      assert.ok(visible.data.some((row) => row._id === incident.data._id));
      const nearby = await call('/offers?details=1', null, drivers[0], 'GET');
      assert.equal(nearby.status, 200);
      assert.ok(
        nearby.data.offers.some((offer) => offer._id === incident.data._id),
      );

      await User.updateOne(
        { _id: accounts[1] },
        { $set: { locationAt: new Date(0) } },
      );
      const stale = await call('/offers?details=1', null, drivers[0], 'GET');
      assert.deepEqual(stale.data.offers, []);
      assert.match(stale.data.message, /out of date/);
      assert.equal(
        (
          await call(
            '/driver',
            { coordinates, available: true },
            drivers[0],
            'PUT',
          )
        ).status,
        200,
      );

      const path = `/requests/${incident.data._id}`;
      const acceptances = await Promise.all(
        drivers.map((token) => call(`${path}/accept`, {}, token)),
      );
      assert.deepEqual(
        acceptances.map((result) => result.status).sort(),
        [200, 409],
      );

      const winner = acceptances.findIndex((result) => result.status === 200);
      const moved = [85.33, 27.72];
      const denied = await call(
        `${path}/location`,
        { coordinates: moved },
        drivers[1 - winner],
      );
      assert.equal(denied.status, 403);
      const shared = await call(
        `${path}/location`,
        { coordinates: moved },
        drivers[winner],
      );
      assert.equal(shared.status, 200);
      const tracked = await call('/requests', null, requester, 'GET');
      assert.equal(tracked.status, 200);
      assert.deepEqual(tracked.data[0].driverLocation.coordinates, moved);
      assert.ok(tracked.data[0].driverLocationAt);

      for (const status of ['arrived', 'transporting', 'completed']) {
        const updated = await call(
          `${path}/status`,
          { status },
          drivers[winner],
        );
        assert.equal(updated.status, 200);
      }
      const late = await call(
        `${path}/location`,
        { coordinates },
        drivers[winner],
      );
      assert.equal(late.status, 403);
    } finally {
      try {
        await Request.deleteMany({ requester: { $in: accounts } });
        await User.deleteMany({ _id: { $in: accounts } });
      } finally {
        await mongoose.disconnect();
      }
    }
  },
);

test(
  'registration reports input errors and approved providers can read database clients',
  {
    skip: !enabled || !process.env.TEST_MONGODB_URI,
  },
  async () => {
    const { default: mongoose } = await import('mongoose');
    const { Client, User } = await import('../src/models.js');
    await mongoose.connect(process.env.TEST_MONGODB_URI);
    const suffix = crypto.randomUUID();
    const providerEmail = `provider-${suffix}@example.com`;
    const requesterEmail = `requester-${suffix}@example.com`;
    let clientId;

    try {
      const provider = {
        name: 'Demo provider',
        email: providerEmail,
        phone: '9800000000',
        password: 'TestPassword123!',
        role: 'driver',
      };
      const invalid = await call('/auth/register', {
        ...provider,
        password: 'short',
      });
      assert.equal(invalid.status, 400);
      assert.equal(invalid.data.details[0].field, 'password');

      const registration = await call('/auth/register', provider);
      assert.equal(registration.status, 201);
      const token = registration.data.token;
      const duplicate = await call('/auth/register', provider);
      assert.equal(duplicate.status, 409);
      assert.match(duplicate.data.error, /email is already registered/);

      assert.equal(
        (await call('/clients', null, undefined, 'GET')).status,
        401,
      );
      assert.equal((await call('/clients', null, token, 'GET')).status, 403);
      const requester = await call('/auth/register', {
        ...provider,
        email: requesterEmail,
        role: 'requester',
      });
      assert.equal(requester.status, 201);
      assert.equal(
        (await call('/clients', null, requester.data.token, 'GET')).status,
        403,
      );

      await User.updateOne(
        { email: providerEmail },
        { $set: { approved: true } },
      );
      const row = await Client.collection.insertOne({
        name: 'Demo client',
        reference: suffix,
        privateNote: 'Never returned by the API',
      });
      clientId = row.insertedId;
      const listed = await call('/clients', null, token, 'GET');
      assert.equal(listed.status, 200);
      const client = listed.data.find((item) => item.reference === suffix);
      assert.deepEqual(client, {
        _id: String(clientId),
        name: 'Demo client',
        reference: suffix,
      });

      await Client.updateOne(
        { _id: clientId },
        { $set: { name: 'Updated demo client' } },
      );
      const refreshed = await call('/clients', null, token, 'GET');
      assert.equal(
        refreshed.data.find((item) => item.reference === suffix).name,
        'Updated demo client',
      );
    } finally {
      try {
        if (clientId) await Client.deleteOne({ _id: clientId });
        await User.deleteMany({
          email: { $in: [providerEmail, requesterEmail] },
        });
      } finally {
        await mongoose.disconnect();
      }
    }
  },
);
