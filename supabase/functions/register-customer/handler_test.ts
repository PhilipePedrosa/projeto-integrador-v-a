import { assertEquals } from '@std/assert';
import { type Dependencies, handleRegistration } from './handler.ts';

const validBody = {
  cpf: '52998224725',
  name: 'Maria',
  last_name: 'Souza',
  phone: '62999998888',
  email: 'maria@example.com',
  postal_code: '74000000',
  street: 'Avenida Goiás',
  district: 'Setor Central',
  city: 'Goiânia',
  state: 'GO',
  password: '482915',
  terms_version: '1.0',
  marketing_consent: false,
};

function fakeDependencies(overrides: Partial<Dependencies> = {}) {
  const calls: string[] = [];
  const dependencies: Dependencies = {
    customerExists: () => Promise.resolve(false),
    createAuthUser: () => Promise.resolve({ id: 'new-user' }),
    createCustomer: () => Promise.resolve({ ok: true }),
    deleteAuthUser: (id) => {
      calls.push(`delete ${id}`);

      return Promise.resolve();
    },
    signIn: () => Promise.resolve({ accessToken: 'access', refreshToken: 'refresh' }),
    ...overrides,
  };

  return { dependencies, calls };
}

function post(body: unknown) {
  return new Request('http://localhost/register-customer', {
    method: 'POST',
    body: JSON.stringify(body),
  });
}

Deno.test('creates the customer and returns the session', async () => {
  let created: unknown;
  const { dependencies } = fakeDependencies({
    createCustomer: (id, data) => {
      created = { id, ...data };

      return Promise.resolve({ ok: true });
    },
  });

  const response = await handleRegistration(post(validBody), dependencies);

  assertEquals(response.status, 201);
  assertEquals(await response.json(), {
    user_id: 'new-user',
    access_token: 'access',
    refresh_token: 'refresh',
  });
  assertEquals(created, {
    id: 'new-user',
    cpf: '52998224725',
    name: 'Maria',
    lastName: 'Souza',
    phone: '62999998888',
    email: 'maria@example.com',
    postalCode: '74000000',
    street: 'Avenida Goiás',
    district: 'Setor Central',
    city: 'Goiânia',
    state: 'GO',
    termsVersion: '1.0',
    marketingConsent: false,
  });
});

Deno.test('refuses a registration without the terms (RN53)', async () => {
  const { dependencies } = fakeDependencies();

  const response = await handleRegistration(
    post({ ...validBody, terms_version: '' }),
    dependencies,
  );

  assertEquals(response.status, 400);
  assertEquals(await response.json(), { reason: 'invalid_field', field: 'terms_version' });
});

Deno.test('refuses invalid data before touching the database', async () => {
  const invalid: Record<string, unknown> = {
    cpf: '52998224724',
    name: ' ',
    email: 'maria',
    postal_code: '7400',
    state: 'Goiás',
    password: '12345',
    marketing_consent: 'no',
  };

  for (const [field, value] of Object.entries(invalid)) {
    const response = await handleRegistration(
      post({ ...validBody, [field]: value }),
      fakeDependencies({ customerExists: () => Promise.reject(new Error('called')) })
        .dependencies,
    );

    assertEquals(response.status, 400, field);
    assertEquals((await response.json()).field, field);
  }
});

Deno.test('reports a CPF that already has an account (RN05)', async () => {
  const { dependencies } = fakeDependencies({
    customerExists: () => Promise.resolve(true),
  });

  const response = await handleRegistration(post(validBody), dependencies);

  assertEquals(response.status, 409);
  assertEquals(await response.json(), { reason: 'cpf_in_use' });
});

Deno.test('reports an e-mail already used by another account', async () => {
  const { dependencies } = fakeDependencies({
    createAuthUser: () => Promise.resolve('email_in_use'),
  });

  const response = await handleRegistration(post(validBody), dependencies);

  assertEquals(response.status, 409);
  assertEquals(await response.json(), { reason: 'email_in_use' });
});

Deno.test('removes the login when the records cannot be created', async () => {
  const duplicated = fakeDependencies({
    createCustomer: () => Promise.resolve({ ok: false, duplicated: true }),
  });
  const failed = fakeDependencies({
    createCustomer: () => Promise.resolve({ ok: false, duplicated: false }),
  });

  const duplicatedResponse = await handleRegistration(post(validBody), duplicated.dependencies);
  const failedResponse = await handleRegistration(post(validBody), failed.dependencies);

  assertEquals(duplicatedResponse.status, 409);
  assertEquals(failedResponse.status, 500);
  assertEquals(duplicated.calls, ['delete new-user']);
  assertEquals(failed.calls, ['delete new-user']);
});

Deno.test('accepts only POST requests with a JSON body', async () => {
  const { dependencies } = fakeDependencies();

  const get = await handleRegistration(
    new Request('http://localhost/register-customer'),
    dependencies,
  );
  const malformed = await handleRegistration(
    new Request('http://localhost/register-customer', { method: 'POST', body: '{' }),
    dependencies,
  );

  assertEquals(get.status, 405);
  assertEquals(malformed.status, 400);
});
