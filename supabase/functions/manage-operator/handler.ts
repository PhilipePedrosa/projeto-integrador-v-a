import { isValidCpf } from '../_shared/cpf.ts';

export interface Operator {
  username: string;
  name: string;
  cpf: string;
  role: number;
}

export interface Dependencies {
  callerRole(token: string): Promise<number | null>;
  activeAdminExists(): Promise<boolean>;
  usernameExists(username: string): Promise<boolean>;
  operatorCpfExists(cpf: string): Promise<boolean>;
  createAuthUser(email: string, password: string): Promise<string>;
  createOperator(id: string, operator: Operator): Promise<boolean>;
  deleteAuthUser(id: string): Promise<void>;
}

type Body = Record<string, unknown>;

const temporaryPassword = '123123';
const systemRole = 1;
const adminRole = 2;
const operatorRoles = [2, 3];

const rules: Record<string, (value: unknown) => boolean> = {
  username: (value) => typeof value === 'string' && /^[a-z][a-z0-9._-]{2,29}$/.test(value),
  name: (value) => typeof value === 'string' && value.trim() !== '',
  cpf: (value) => typeof value === 'string' && isValidCpf(value),
  role: (value) => typeof value === 'number' && operatorRoles.includes(value),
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

export async function handleOperatorRequest(
  request: Request,
  dependencies: Dependencies,
): Promise<Response> {
  if (!new URL(request.url).pathname.endsWith('/create')) {
    return json(404, { reason: 'not_found' });
  }

  if (request.method !== 'POST') {
    return json(405, { reason: 'method_not_allowed' });
  }

  const callerRole = await dependencies.callerRole(bearerToken(request));

  if (callerRole === null) {
    return json(401, { reason: 'unauthorized' });
  }

  const body = await readBody(request);

  if (body === undefined || body === null) {
    return json(400, { reason: 'invalid_body' });
  }

  const field = Object.keys(rules).find((name) => !rules[name](body[name]));

  if (field !== undefined) {
    return json(400, { reason: 'invalid_field', field });
  }

  const operator: Operator = {
    username: body.username as string,
    name: (body.name as string).trim(),
    cpf: body.cpf as string,
    role: body.role as number,
  };

  if (!await mayCreate(callerRole, operator, dependencies)) {
    return json(403, { reason: 'not_allowed' });
  }

  return createOperator(operator, dependencies);
}

async function mayCreate(
  callerRole: number,
  operator: Operator,
  dependencies: Dependencies,
): Promise<boolean> {
  if (callerRole === adminRole) {
    return true;
  }

  return callerRole === systemRole && operator.role === adminRole &&
    !await dependencies.activeAdminExists();
}

async function duplicatedField(
  operator: Operator,
  dependencies: Dependencies,
): Promise<string | undefined> {
  if (await dependencies.usernameExists(operator.username)) {
    return 'username';
  }

  return await dependencies.operatorCpfExists(operator.cpf) ? 'cpf' : undefined;
}

async function createOperator(operator: Operator, dependencies: Dependencies): Promise<Response> {
  const duplicated = await duplicatedField(operator, dependencies);

  if (duplicated !== undefined) {
    return json(409, { reason: 'duplicated_field', field: duplicated });
  }

  const id = await dependencies.createAuthUser(
    `${operator.username}@operador.conecta.local`,
    temporaryPassword,
  );

  if (!await dependencies.createOperator(id, operator)) {
    await dependencies.deleteAuthUser(id);

    return json(500, { reason: 'creation_failed' });
  }

  return json(201, { temporary_password: temporaryPassword });
}
