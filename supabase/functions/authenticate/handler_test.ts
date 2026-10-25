import { assertEquals } from '@std/assert';
import { type Account, type Dependencies, handleSignIn } from './handler.ts';

const now = new Date('2026-10-21T22:00:00Z');
const customer: Account = { id: 'user-1', role: 4, active: true, temporaryPassword: false };
const admin: Account = { id: 'admin-1', role: 2, active: true, temporaryPassword: false };
const attendant: Account = { id: 'attendant-1', role: 3, active: true, temporaryPassword: false };
const stationKey = 'shared-station-key';
const sevenDaysLater = new Date('2026-10-28T22:00:00Z');

function fakeDependencies(overrides: Partial<Dependencies> = {}) {
  const calls: string[] = [];
  const dependencies: Dependencies = {
    lockedUntil: () => Promise.resolve(null),
    findAccount: () => Promise.resolve(customer),
    signIn: (_id, password) =>
      Promise.resolve(
        password === '482915' ? { accessToken: 'access', refreshToken: 'refresh' } : null,
      ),
    recordFailure: (identifier) => {
      calls.push(`failure ${identifier}`);

      return Promise.resolve(null);
    },
    clearFailures: (identifier) => {
      calls.push(`clear ${identifier}`);

      return Promise.resolve();
    },
    now: () => now,
    stationKey,
    newCredential: () => 'new-credential',
    isTrustedDevice: (userId, hash) => {
      calls.push(`check ${userId} ${hash}`);

      return Promise.resolve(false);
    },
    renewTrustedDevice: (userId, hash, expiresAt) => {
      calls.push(`renew ${userId} ${hash} ${expiresAt.toISOString()}`);

      return Promise.resolve(false);
    },
    trustDevice: (userId, hash, expiresAt) => {
      calls.push(`trust ${userId} ${hash} ${expiresAt.toISOString()}`);

      return Promise.resolve();
    },
    activeAdminExists: () => Promise.resolve(false),
    signInSystem: () =>
      Promise.resolve({
        userId: 'system-1',
        accessToken: 'system-access',
        refreshToken: 'system-refresh',
      }),
    endSession: (accessToken) => {
      calls.push(`end ${accessToken}`);

      return Promise.resolve();
    },
    ...overrides,
  };

  return { dependencies, calls };
}

function request(body: unknown, method = 'POST') {
  return new Request('http://localhost/authenticate', {
    method,
    body: method === 'POST' ? JSON.stringify(body) : undefined,
  });
}

async function signIn(body: unknown, dependencies: Dependencies) {
  const response = await handleSignIn(request(body), dependencies);

  return { status: response.status, body: await response.json() };
}

const credentials = { identifier: '52998224725', password: '482915' };

Deno.test('signs in with the right credentials and clears the wrong attempts', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await signIn(credentials, dependencies);

  assertEquals(result, {
    status: 200,
    body: {
      user_id: 'user-1',
      role: 4,
      temporary_password: false,
      access_token: 'access',
      refresh_token: 'refresh',
      credential: null,
    },
  });
  assertEquals(calls, ['clear 52998224725']);
});

Deno.test('rejects a password that is not made of 6 digits (RN14)', async () => {
  const { dependencies } = fakeDependencies();

  for (const password of ['48291', '4829150', '48a915']) {
    const result = await signIn({ ...credentials, password }, dependencies);

    assertEquals(result, { status: 400, body: { reason: 'invalid_field', field: 'password' } });
  }
});

Deno.test('rejects an identifier that is not a text', async () => {
  const { dependencies } = fakeDependencies();

  const result = await signIn({ identifier: 7, password: '482915' }, dependencies);

  assertEquals(result, { status: 400, body: { reason: 'invalid_field', field: 'identifier' } });
});

Deno.test('counts a wrong password and answers 401', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await signIn({ ...credentials, password: '111111' }, dependencies);

  assertEquals(result, { status: 401, body: { reason: 'invalid_credentials' } });
  assertEquals(calls, ['failure 52998224725']);
});

Deno.test('counts an unknown identifier as a wrong attempt', async () => {
  const { dependencies, calls } = fakeDependencies({ findAccount: () => Promise.resolve(null) });

  const result = await signIn(credentials, dependencies);

  assertEquals(result.status, 401);
  assertEquals(calls, ['failure 52998224725']);
});

Deno.test('counts an inactive user as a wrong attempt', async () => {
  const { dependencies, calls } = fakeDependencies({
    findAccount: () => Promise.resolve({ ...customer, active: false }),
  });

  const result = await signIn(credentials, dependencies);

  assertEquals(result.status, 401);
  assertEquals(calls, ['failure 52998224725']);
});

Deno.test('answers 423 with the end of the lock on the 5th wrong attempt (RN17)', async () => {
  const lockEnd = new Date('2026-10-21T22:15:00Z');
  const { dependencies } = fakeDependencies({ recordFailure: () => Promise.resolve(lockEnd) });

  const result = await signIn({ ...credentials, password: '111111' }, dependencies);

  assertEquals(result, {
    status: 423,
    body: { reason: 'locked', locked_until: '2026-10-21T22:15:00.000Z' },
  });
});

Deno.test('refuses any attempt while the sign-in is locked, without counting it', async () => {
  const lockEnd = new Date('2026-10-21T22:10:00Z');
  const { dependencies, calls } = fakeDependencies({
    lockedUntil: () => Promise.resolve(lockEnd),
  });

  const result = await signIn(credentials, dependencies);

  assertEquals(result, {
    status: 423,
    body: { reason: 'locked', locked_until: '2026-10-21T22:10:00.000Z' },
  });
  assertEquals(calls, []);
});

Deno.test('accepts the attempt once the lock has expired', async () => {
  const { dependencies } = fakeDependencies({
    lockedUntil: () => Promise.resolve(new Date('2026-10-21T21:59:00Z')),
  });

  const result = await signIn(credentials, dependencies);

  assertEquals(result.status, 200);
});

Deno.test('accepts only POST', async () => {
  const { dependencies } = fakeDependencies();

  const response = await handleSignIn(request(null, 'GET'), dependencies);

  assertEquals(response.status, 405);
});

function hex(bytes: ArrayBuffer) {
  return Array.from(new Uint8Array(bytes), (byte) => byte.toString(16).padStart(2, '0')).join('');
}

async function proof(issuedAt = now, key = stationKey) {
  const nonce = `${issuedAt.getTime()}.${'B'.repeat(43)}`;
  const cryptoKey = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(key),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign('HMAC', cryptoKey, new TextEncoder().encode(nonce));

  return { nonce, signature: hex(signature) };
}

async function sha256(text: string) {
  return hex(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text)));
}

const operatorCredentials = { identifier: 'ana', password: '482915' };

Deno.test('signs in the attendant on the station network (HU03 criterion 1)', async () => {
  const { dependencies } = fakeDependencies({ findAccount: () => Promise.resolve(attendant) });

  const result = await signIn({ ...operatorCredentials, proof: await proof() }, dependencies);

  assertEquals(result.status, 200);
  assertEquals(result.body.role, 3);
  assertEquals(result.body.credential, null);
});

Deno.test(
  'refuses the attendant outside the station network and ends the session ' +
    '(HU03 criterion 2, RN19A)',
  async () => {
    const { dependencies, calls } = fakeDependencies({
      findAccount: () => Promise.resolve(attendant),
    });

    const withoutProof = await signIn(operatorCredentials, dependencies);
    const withOldProof = await signIn(
      { ...operatorCredentials, proof: await proof(new Date('2026-10-21T21:58:00Z')) },
      dependencies,
    );
    const withForgedProof = await signIn(
      { ...operatorCredentials, proof: await proof(now, 'other-key') },
      dependencies,
    );

    for (const result of [withoutProof, withOldProof, withForgedProof]) {
      assertEquals(result, { status: 403, body: { reason: 'outside_station_network' } });
    }
    assertEquals(calls, ['end access', 'end access', 'end access']);
  },
);

Deno.test(
  'validates the device of an administrator on the station network for 7 days ' +
    '(RN19B)',
  async () => {
    const { dependencies, calls } = fakeDependencies({ findAccount: () => Promise.resolve(admin) });

    const result = await signIn({ ...operatorCredentials, proof: await proof() }, dependencies);

    assertEquals(result.status, 200);
    assertEquals(result.body.credential, 'new-credential');
    assertEquals(calls, [
      `trust admin-1 ${await sha256('new-credential')} ${sevenDaysLater.toISOString()}`,
      'clear ana',
    ]);
  },
);

Deno.test('renews the validation of a device the administrator already has', async () => {
  const { dependencies, calls } = fakeDependencies({
    findAccount: () => Promise.resolve(admin),
    renewTrustedDevice: (userId, hash, expiresAt) => {
      calls.push(`renew ${userId} ${hash} ${expiresAt.toISOString()}`);

      return Promise.resolve(true);
    },
  });

  const result = await signIn(
    { ...operatorCredentials, proof: await proof(), credential: 'device-credential' },
    dependencies,
  );

  assertEquals(result.status, 200);
  assertEquals(result.body.credential, null);
  assertEquals(calls, [
    `renew admin-1 ${await sha256('device-credential')} ${sevenDaysLater.toISOString()}`,
    'clear ana',
  ]);
});

Deno.test(
  'accepts the administrator outside the network with a validated device ' +
    '(HU03 criterion 3)',
  async () => {
    const { dependencies, calls } = fakeDependencies({
      findAccount: () => Promise.resolve(admin),
      isTrustedDevice: (userId, hash) => {
        calls.push(`check ${userId} ${hash}`);

        return Promise.resolve(true);
      },
    });

    const result = await signIn(
      { ...operatorCredentials, credential: 'device-credential' },
      dependencies,
    );

    assertEquals(result.status, 200);
    assertEquals(result.body.credential, null);
    assertEquals(calls, [`check admin-1 ${await sha256('device-credential')}`, 'clear ana']);
  },
);

Deno.test(
  'refuses the administrator outside the network when the validation expired or ' +
    'is missing (HU03 criterion 4)',
  async () => {
    const { dependencies, calls } = fakeDependencies({ findAccount: () => Promise.resolve(admin) });

    const expired = await signIn(
      { ...operatorCredentials, credential: 'device-credential' },
      dependencies,
    );
    const missing = await signIn(operatorCredentials, dependencies);

    assertEquals(expired, { status: 403, body: { reason: 'outside_station_network' } });
    assertEquals(missing, { status: 403, body: { reason: 'outside_station_network' } });
    assertEquals(calls, [
      `check admin-1 ${await sha256('device-credential')}`,
      'end access',
      'end access',
    ]);
  },
);

Deno.test('refuses an inactive operator as wrong credentials (HU03 criterion 5, RN06)', async () => {
  const { dependencies, calls } = fakeDependencies({
    findAccount: () => Promise.resolve({ ...attendant, active: false }),
  });

  const result = await signIn({ ...operatorCredentials, proof: await proof() }, dependencies);

  assertEquals(result, { status: 401, body: { reason: 'invalid_credentials' } });
  assertEquals(calls, ['failure ana']);
});

Deno.test('refuses the roles that do not sign in with a user name and a password', async () => {
  for (const role of [1, 5]) {
    const { dependencies, calls } = fakeDependencies({
      findAccount: () => Promise.resolve({ ...admin, role }),
    });

    const result = await signIn({ ...operatorCredentials, proof: await proof() }, dependencies);

    assertEquals(result, { status: 403, body: { reason: 'role_not_allowed' } });
    assertEquals(calls, ['end access']);
  }
});

Deno.test('rejects a proof or a credential with the wrong shape', async () => {
  const { dependencies } = fakeDependencies();

  const badProof = await signIn({ ...operatorCredentials, proof: 'proof' }, dependencies);
  const badCredential = await signIn({ ...operatorCredentials, credential: 7 }, dependencies);

  assertEquals(badProof, { status: 400, body: { reason: 'invalid_field', field: 'proof' } });
  assertEquals(badCredential, {
    status: 400,
    body: { reason: 'invalid_field', field: 'credential' },
  });
});

const systemPassword = '211020261900';

Deno.test(
  'signs in the system user with the date and the minute of Brasília on the ' +
    'station network while there is no active administrator (HU04 criterion 1, RN09)',
  async () => {
    const { dependencies, calls } = fakeDependencies();

    const result = await signIn(
      { identifier: '', password: systemPassword, proof: await proof() },
      dependencies,
    );

    assertEquals(result, {
      status: 200,
      body: {
        user_id: 'system-1',
        role: 1,
        temporary_password: false,
        access_token: 'system-access',
        refresh_token: 'system-refresh',
        credential: null,
      },
    });
    assertEquals(calls, ['clear ']);
  },
);

Deno.test('refuses the password of the previous minute (HU04 criterion 2)', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await signIn(
    { identifier: '', password: '211020261859', proof: await proof() },
    dependencies,
  );

  assertEquals(result, { status: 401, body: { reason: 'invalid_credentials' } });
  assertEquals(calls, ['failure ']);
});

Deno.test(
  'refuses the system user while there is an active administrator ' +
    '(HU04 criterion 3, RN10)',
  async () => {
    const { dependencies, calls } = fakeDependencies({
      activeAdminExists: () => Promise.resolve(true),
    });

    const result = await signIn(
      { identifier: '', password: systemPassword, proof: await proof() },
      dependencies,
    );

    assertEquals(result, { status: 401, body: { reason: 'invalid_credentials' } });
    assertEquals(calls, ['failure ']);
  },
);

Deno.test('refuses the system user outside the station network (RN19A)', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await signIn({ identifier: '', password: systemPassword }, dependencies);

  assertEquals(result, { status: 401, body: { reason: 'invalid_credentials' } });
  assertEquals(calls, ['failure ']);
});

Deno.test('takes 12 digits only with the blank user name and 6 digits otherwise (RN16)', async () => {
  const { dependencies } = fakeDependencies();

  const blankWithSix = await signIn({ identifier: '', password: '482915' }, dependencies);
  const nameWithTwelve = await signIn(
    { identifier: 'ana', password: systemPassword },
    dependencies,
  );

  for (const result of [blankWithSix, nameWithTwelve]) {
    assertEquals(result, { status: 400, body: { reason: 'invalid_field', field: 'password' } });
  }
});
