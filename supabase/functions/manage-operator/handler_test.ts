import { assertEquals } from '@std/assert';
import { type Dependencies, handleOperatorRequest } from './handler.ts';

const validBody = { username: 'ana', name: 'Ana Lima', cpf: '52998224725', role: 2 };
const callerRoles: Record<string, number> = {
  'system-token': 1,
  'admin-token': 2,
  'attendant-token': 3,
  'customer-token': 4,
};

function fakeDependencies(overrides: Partial<Dependencies> = {}) {
  const calls: string[] = [];
  const dependencies: Dependencies = {
    callerRole: (token) => Promise.resolve(callerRoles[token] ?? null),
    activeAdminExists: () => Promise.resolve(false),
    usernameExists: () => Promise.resolve(false),
    operatorCpfExists: () => Promise.resolve(false),
    createAuthUser: (email, password) => {
      calls.push(`auth ${email} ${password}`);

      return Promise.resolve('new-operator');
    },
    createOperator: (id, operator) => {
      calls.push(`operator ${id} ${operator.username} ${operator.role}`);

      return Promise.resolve(true);
    },
    deleteAuthUser: (id) => {
      calls.push(`delete ${id}`);

      return Promise.resolve();
    },
    ...overrides,
  };

  return { dependencies, calls };
}

async function create(body: unknown, dependencies: Dependencies, token = 'system-token') {
  const response = await handleOperatorRequest(
    new Request('http://localhost/manage-operator/create', {
      method: 'POST',
      headers: { authorization: `Bearer ${token}` },
      body: JSON.stringify(body),
    }),
    dependencies,
  );

  return { status: response.status, body: await response.json() };
}

Deno.test(
  'creates the first administrator with the temporary password ' +
    '(HU04 criterion 4, RN11)',
  async () => {
    const { dependencies, calls } = fakeDependencies();

    const result = await create(validBody, dependencies);

    assertEquals(result, { status: 201, body: { temporary_password: '123123' } });
    assertEquals(calls, [
      'auth ana@operador.conecta.local 123123',
      'operator new-operator ana 2',
    ]);
  },
);

Deno.test('lets the system user create only administrators (RN08)', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await create({ ...validBody, role: 3 }, dependencies);

  assertEquals(result, { status: 403, body: { reason: 'not_allowed' } });
  assertEquals(calls, []);
});

Deno.test('refuses the system user once there is an active administrator (RN10)', async () => {
  const { dependencies } = fakeDependencies({ activeAdminExists: () => Promise.resolve(true) });

  const result = await create(validBody, dependencies);

  assertEquals(result, { status: 403, body: { reason: 'not_allowed' } });
});

Deno.test('refuses a request without a valid session', async () => {
  const { dependencies } = fakeDependencies();

  const result = await create(validBody, dependencies, 'unknown-token');

  assertEquals(result, { status: 401, body: { reason: 'unauthorized' } });
});

Deno.test('points the user name or the CPF that another operator has (RN05)', async () => {
  const takenName = fakeDependencies({ usernameExists: () => Promise.resolve(true) });
  const takenCpf = fakeDependencies({ operatorCpfExists: () => Promise.resolve(true) });

  assertEquals(await create(validBody, takenName.dependencies), {
    status: 409,
    body: { reason: 'duplicated_field', field: 'username' },
  });
  assertEquals(await create(validBody, takenCpf.dependencies), {
    status: 409,
    body: { reason: 'duplicated_field', field: 'cpf' },
  });
});

Deno.test('rejects invalid fields', async () => {
  const { dependencies } = fakeDependencies();
  const cases: [Record<string, unknown>, string][] = [
    [{ ...validBody, username: 'Ana Lima' }, 'username'],
    [{ ...validBody, username: '52998224725' }, 'username'],
    [{ ...validBody, name: ' ' }, 'name'],
    [{ ...validBody, cpf: '52998224724' }, 'cpf'],
    [{ ...validBody, role: 4 }, 'role'],
  ];

  for (const [body, field] of cases) {
    assertEquals(await create(body, dependencies), {
      status: 400,
      body: { reason: 'invalid_field', field },
    });
  }
});

Deno.test('removes the Auth user when the database refuses the operator', async () => {
  const { dependencies, calls } = fakeDependencies({
    createOperator: () => Promise.resolve(false),
  });

  const result = await create(validBody, dependencies);

  assertEquals(result, { status: 500, body: { reason: 'creation_failed' } });
  assertEquals(calls, ['auth ana@operador.conecta.local 123123', 'delete new-operator']);
});

Deno.test('answers 404 to other routes and 405 to other methods', async () => {
  const { dependencies } = fakeDependencies();

  const other = await handleOperatorRequest(
    new Request('http://localhost/manage-operator/other', { method: 'POST', body: '{}' }),
    dependencies,
  );
  const get = await handleOperatorRequest(
    new Request('http://localhost/manage-operator/create'),
    dependencies,
  );

  assertEquals(other.status, 404);
  assertEquals(get.status, 405);
});

Deno.test(
  'lets an active administrator create attendants and administrators (HU20 criterion 1, RF37)',
  async () => {
    const { dependencies, calls } = fakeDependencies({
      activeAdminExists: () => Promise.resolve(true),
    });

    const attendant = await create(
      { ...validBody, username: 'bruno', role: 3 },
      dependencies,
      'admin-token',
    );
    const administrator = await create(validBody, dependencies, 'admin-token');

    assertEquals(attendant, { status: 201, body: { temporary_password: '123123' } });
    assertEquals(administrator.status, 201);
    assertEquals(calls, [
      'auth bruno@operador.conecta.local 123123',
      'operator new-operator bruno 3',
      'auth ana@operador.conecta.local 123123',
      'operator new-operator ana 2',
    ]);
  },
);

Deno.test('refuses the operators to the attendants and to the customers', async () => {
  const { dependencies, calls } = fakeDependencies();

  for (const token of ['attendant-token', 'customer-token']) {
    const result = await create({ ...validBody, role: 3 }, dependencies, token);

    assertEquals(result, { status: 403, body: { reason: 'not_allowed' } });
  }
  assertEquals(calls, []);
});
