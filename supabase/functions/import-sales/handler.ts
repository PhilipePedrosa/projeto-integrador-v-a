import { isValidCnpj } from '../_shared/cnpj.ts';
import { isValidCpf } from '../_shared/cpf.ts';

export interface SaleRow {
  sale_number: string;
  sold_at: string;
  document: string | null;
  fuel: string;
  liters: string;
  amount: string;
  unit_price: string | null;
}

export interface Caller {
  id: string;
  role: number;
}

export interface Dependencies {
  caller(token: string): Promise<Caller | null>;
  fuelNames(): Promise<string[]>;
  importSales(adminId: string, fileName: string, rows: SaleRow[]): Promise<unknown>;
}

type Body = Record<string, unknown>;

const adminRole = 2;
const positiveDecimal = /^\d+(\.\d{1,2})?$/;

const text = (value: unknown) => typeof value === 'string' && value.trim() !== '';
const positive = (value: unknown) =>
  typeof value === 'string' && positiveDecimal.test(value) && Number(value) > 0;

const rules: Record<string, (value: unknown) => boolean> = {
  sale_number: text,
  sold_at: (value) => typeof value === 'string' && !Number.isNaN(Date.parse(value)),
  fuel: text,
  liters: positive,
  amount: positive,
  unit_price: (value) => value === null || value === undefined || positive(value),
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

async function readBody(request: Request): Promise<Body | undefined> {
  try {
    return await request.json();
  } catch {
    return undefined;
  }
}

function bearerToken(request: Request): string {
  return (request.headers.get('authorization') ?? '').replace(/^Bearer /, '');
}

function document(value: unknown): string | null {
  return typeof value === 'string' && (isValidCpf(value) || isValidCnpj(value)) ? value : null;
}

function saleRow(row: Body): SaleRow {
  return {
    sale_number: (row.sale_number as string).trim(),
    sold_at: row.sold_at as string,
    document: document(row.document),
    fuel: (row.fuel as string).trim(),
    liters: row.liters as string,
    amount: row.amount as string,
    unit_price: (row.unit_price as string | undefined) ?? null,
  };
}

function invalidRow(rows: Body[]): { row: number; field: string } | undefined {
  for (const [index, row] of rows.entries()) {
    const field = Object.keys(rules).find((name) => !rules[name](row[name]));

    if (field !== undefined) {
      return { row: index + 1, field };
    }
  }
}

async function unknownFuels(rows: SaleRow[], dependencies: Dependencies): Promise<string[]> {
  const known = new Set((await dependencies.fuelNames()).map((name) => name.toLowerCase()));
  const unknown = new Map<string, string>();

  for (const row of rows) {
    const key = row.fuel.toLowerCase();

    if (!known.has(key) && !unknown.has(key)) {
      unknown.set(key, row.fuel);
    }
  }

  return [...unknown.values()].sort();
}

export async function handleImport(
  request: Request,
  dependencies: Dependencies,
): Promise<Response> {
  if (request.method !== 'POST') {
    return json(405, { reason: 'method_not_allowed' });
  }

  const caller = await dependencies.caller(bearerToken(request));

  if (caller === null) {
    return json(401, { reason: 'unauthorized' });
  }

  if (caller.role !== adminRole) {
    return json(403, { reason: 'not_allowed' });
  }

  const body = await readBody(request);

  if (
    body === undefined || !text(body.file_name) || !Array.isArray(body.rows) ||
    body.rows.length === 0
  ) {
    return json(400, { reason: 'invalid_body' });
  }

  const invalid = invalidRow(body.rows as Body[]);

  if (invalid !== undefined) {
    return json(400, { reason: 'invalid_row', ...invalid });
  }

  const rows = (body.rows as Body[]).map(saleRow);
  const fuels = await unknownFuels(rows, dependencies);

  if (fuels.length > 0) {
    return json(422, { reason: 'unknown_fuels', fuels });
  }

  return json(201, await dependencies.importSales(caller.id, body.file_name as string, rows));
}
