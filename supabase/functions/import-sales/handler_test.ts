import { assertEquals } from '@std/assert';
import { type Dependencies, handleImport, type SaleRow } from './handler.ts';

const adminId = 'a1000000-0000-4000-8000-000000000001';

const sale = {
  sale_number: '1001',
  sold_at: '2026-10-06T12:20:00-03:00',
  document: '52998224725',
  fuel: 'Gasolina comum',
  liters: '38.20',
  amount: '240.28',
  unit_price: null,
};

const summary = {
  id: 'import-1',
  file_name: 'vendas-outubro.xlsx',
  period_start: '2026-10-06T15:20:00+00:00',
  period_end: '2026-10-06T15:20:00+00:00',
  eligible_count: 1,
  uncredited_count: 0,
  ignored_count: 0,
  imported_at: '2026-11-14T22:00:00+00:00',
};

function fakeDependencies(overrides: Partial<Dependencies> = {}) {
  const imports: { adminId: string; fileName: string; rows: SaleRow[] }[] = [];
  const dependencies: Dependencies = {
    caller: () => Promise.resolve({ id: adminId, role: 2 }),
    fuelNames: () => Promise.resolve(['Gasolina comum', 'Etanol']),
    importSales: (adminId, fileName, rows) => {
      imports.push({ adminId, fileName, rows });

      return Promise.resolve(summary);
    },
    ...overrides,
  };

  return { dependencies, imports };
}

function post(body: unknown) {
  return new Request('http://localhost/import-sales', {
    method: 'POST',
    headers: { authorization: 'Bearer token' },
    body: JSON.stringify(body),
  });
}

const validBody = { file_name: 'vendas-outubro.xlsx', rows: [sale] };

Deno.test('imports the sales of the spreadsheet and returns the summary (RF44)', async () => {
  const { dependencies, imports } = fakeDependencies();

  const response = await handleImport(post(validBody), dependencies);

  assertEquals(response.status, 201);
  assertEquals(await response.json(), summary);
  assertEquals(imports, [{ adminId, fileName: 'vendas-outubro.xlsx', rows: [sale] }]);
});

Deno.test('treats a document that is not a valid CPF or CNPJ as missing (RN47)', async () => {
  const { dependencies, imports } = fakeDependencies();

  await handleImport(
    post({
      ...validBody,
      rows: [
        { ...sale, document: '52998224724' },
        { ...sale, sale_number: '1002', document: '12ABC34501DE35' },
        { ...sale, sale_number: '1003', document: '' },
      ],
    }),
    dependencies,
  );

  assertEquals(imports[0].rows.map((row) => row.document), [null, '12ABC34501DE35', null]);
});

Deno.test('refuses the spreadsheet with a fuel that is not registered', async () => {
  const { dependencies, imports } = fakeDependencies();

  const response = await handleImport(
    post({
      ...validBody,
      rows: [
        sale,
        { ...sale, sale_number: '1002', fuel: 'Diesel S10' },
        { ...sale, sale_number: '1003', fuel: 'GNV' },
        { ...sale, sale_number: '1004', fuel: 'diesel s10' },
        { ...sale, sale_number: '1005', fuel: ' etanol ' },
      ],
    }),
    dependencies,
  );

  assertEquals(response.status, 422);
  assertEquals(await response.json(), { reason: 'unknown_fuels', fuels: ['Diesel S10', 'GNV'] });
  assertEquals(imports, []);
});

Deno.test('refuses an invalid row and tells its number', async () => {
  const invalid: Record<string, unknown> = {
    sale_number: ' ',
    sold_at: 'ontem',
    fuel: '',
    liters: '0',
    amount: '-5',
    unit_price: 'seis',
  };

  for (const [field, value] of Object.entries(invalid)) {
    const response = await handleImport(
      post({ ...validBody, rows: [sale, { ...sale, [field]: value }] }),
      fakeDependencies({ importSales: () => Promise.reject(new Error('called')) }).dependencies,
    );

    assertEquals(response.status, 400, field);
    assertEquals(await response.json(), { reason: 'invalid_row', row: 2, field });
  }
});

Deno.test('refuses a body without the file name or the rows', async () => {
  for (const body of [{ rows: [sale] }, { file_name: 'a.csv', rows: [] }, { file_name: 'a.csv' }]) {
    const response = await handleImport(post(body), fakeDependencies().dependencies);

    assertEquals(response.status, 400);
    assertEquals((await response.json()).reason, 'invalid_body');
  }
});

Deno.test('lets only an active administrator import the sales', async () => {
  const stranger = await handleImport(
    post(validBody),
    fakeDependencies({ caller: () => Promise.resolve(null) }).dependencies,
  );
  const attendant = await handleImport(
    post(validBody),
    fakeDependencies({ caller: () => Promise.resolve({ id: 'b', role: 3 }) }).dependencies,
  );

  assertEquals(stranger.status, 401);
  assertEquals(attendant.status, 403);
});

Deno.test('accepts only POST requests with a JSON body', async () => {
  const { dependencies } = fakeDependencies();

  const get = await handleImport(new Request('http://localhost/import-sales'), dependencies);
  const malformed = await handleImport(
    new Request('http://localhost/import-sales', {
      method: 'POST',
      headers: { authorization: 'Bearer token' },
      body: '{',
    }),
    dependencies,
  );

  assertEquals(get.status, 405);
  assertEquals(malformed.status, 400);
});
