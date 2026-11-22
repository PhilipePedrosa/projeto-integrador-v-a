import { assertEquals } from '@std/assert';
import { type Dependencies, handleAccountDeletion } from './handler.ts';

const callers: Record<string, { id: string; role: number }> = {
  'customer-token': { id: 'maria-1', role: 4 },
  'attendant-token': { id: 'joao-1', role: 3 },
};

function fakeDependencies() {
  const deleted: string[] = [];
  const dependencies: Dependencies = {
    caller: (token) => Promise.resolve(callers[token] ?? null),
    deleteUser: (id) => {
      deleted.push(id);

      return Promise.resolve();
    },
  };

  return { dependencies, deleted };
}

async function remove(dependencies: Dependencies, token = 'customer-token', method = 'POST') {
  const response = await handleAccountDeletion(
    new Request('http://localhost/delete-account', {
      method,
      headers: { authorization: `Bearer ${token}` },
    }),
    dependencies,
  );

  return { status: response.status, body: response.status === 204 ? null : await response.json() };
}

Deno.test('deletes the account of the customer who asks (HU12 criterion 2, RN58)', async () => {
  const { dependencies, deleted } = fakeDependencies();

  const result = await remove(dependencies);

  assertEquals(result, { status: 204, body: null });
  assertEquals(deleted, ['maria-1']);
});

Deno.test('refuses the deletion of an operator account (RN65)', async () => {
  const { dependencies, deleted } = fakeDependencies();

  const result = await remove(dependencies, 'attendant-token');

  assertEquals(result, { status: 403, body: { reason: 'not_a_customer' } });
  assertEquals(deleted, []);
});

Deno.test('refuses a request without a valid session', async () => {
  const { dependencies, deleted } = fakeDependencies();

  const result = await remove(dependencies, 'expired-token');

  assertEquals(result, { status: 401, body: { reason: 'unauthorized' } });
  assertEquals(deleted, []);
});

Deno.test('accepts only POST', async () => {
  const { dependencies, deleted } = fakeDependencies();

  const result = await remove(dependencies, 'customer-token', 'GET');

  assertEquals(result, { status: 405, body: { reason: 'method_not_allowed' } });
  assertEquals(deleted, []);
});
