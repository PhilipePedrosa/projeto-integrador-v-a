import { assertEquals } from '@std/assert';
import { type Dependencies, handlePasswordChange } from './handler.ts';

function fakeDependencies(overrides: Partial<Dependencies> = {}) {
  const calls: string[] = [];
  const dependencies: Dependencies = {
    caller: (token) =>
      Promise.resolve(token === 'operator-token' ? { id: 'ana-1', temporaryPassword: true } : null),
    updatePassword: (id, password) => {
      calls.push(`password ${id} ${password}`);

      return Promise.resolve();
    },
    clearTemporaryPassword: (id) => {
      calls.push(`clear ${id}`);

      return Promise.resolve();
    },
    ...overrides,
  };

  return { dependencies, calls };
}

async function change(body: unknown, dependencies: Dependencies, token = 'operator-token') {
  const response = await handlePasswordChange(
    new Request('http://localhost/change-password', {
      method: 'POST',
      headers: { authorization: `Bearer ${token}` },
      body: JSON.stringify(body),
    }),
    dependencies,
  );

  return { status: response.status, body: response.status === 204 ? null : await response.json() };
}

Deno.test('changes the temporary password and ends the temporary state (RF07)', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await change({ new_password: '482915' }, dependencies);

  assertEquals(result, { status: 204, body: null });
  assertEquals(calls, ['password ana-1 482915', 'clear ana-1']);
});

Deno.test('refuses 123123 as the new password (HU05 criterion 2, RN13)', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await change({ new_password: '123123' }, dependencies);

  assertEquals(result, {
    status: 400,
    body: { reason: 'invalid_field', field: 'new_password' },
  });
  assertEquals(calls, []);
});

Deno.test('refuses a password that is not made of 6 digits (RN14)', async () => {
  const { dependencies } = fakeDependencies();

  for (const password of ['48291', '4829150', '48a915', 482915]) {
    assertEquals((await change({ new_password: password }, dependencies)).status, 400);
  }
});

Deno.test('changes only a password that is still temporary', async () => {
  const { dependencies, calls } = fakeDependencies({
    caller: () => Promise.resolve({ id: 'ana-1', temporaryPassword: false }),
  });

  const result = await change({ new_password: '482915' }, dependencies);

  assertEquals(result, { status: 403, body: { reason: 'not_temporary' } });
  assertEquals(calls, []);
});

Deno.test('refuses a request without a valid session', async () => {
  const { dependencies } = fakeDependencies();

  const result = await change({ new_password: '482915' }, dependencies, 'unknown');

  assertEquals(result, { status: 401, body: { reason: 'unauthorized' } });
});

Deno.test('accepts only POST', async () => {
  const { dependencies } = fakeDependencies();

  const response = await handlePasswordChange(
    new Request('http://localhost/change-password'),
    dependencies,
  );

  assertEquals(response.status, 405);
});
