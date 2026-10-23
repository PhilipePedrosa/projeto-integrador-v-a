import { assertEquals } from '@std/assert';
import { type Account, type Dependencies, handleSignIn } from './handler.ts';

const now = new Date('2026-10-21T22:00:00Z');
const customer: Account = { id: 'user-1', role: 4, active: true, temporaryPassword: false };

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

Deno.test('rejects a body without the identifier', async () => {
  const { dependencies } = fakeDependencies();

  const result = await signIn({ password: '482915' }, dependencies);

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
