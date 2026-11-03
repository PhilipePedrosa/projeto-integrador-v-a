export interface Caller {
  id: string;
  temporaryPassword: boolean;
}

export interface Dependencies {
  caller(token: string): Promise<Caller | null>;
  updatePassword(id: string, password: string): Promise<void>;
  clearTemporaryPassword(id: string): Promise<void>;
}

const temporaryPassword = '123123';

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

async function readNewPassword(request: Request): Promise<unknown> {
  try {
    return (await request.json())?.new_password;
  } catch {
    return undefined;
  }
}

function isValidNewPassword(value: unknown): value is string {
  return typeof value === 'string' && /^\d{6}$/.test(value) && value !== temporaryPassword;
}

export async function handlePasswordChange(
  request: Request,
  dependencies: Dependencies,
): Promise<Response> {
  if (request.method !== 'POST') {
    return json(405, { reason: 'method_not_allowed' });
  }

  const token = (request.headers.get('authorization') ?? '').replace(/^Bearer /, '');
  const caller = await dependencies.caller(token);

  if (caller === null) {
    return json(401, { reason: 'unauthorized' });
  }

  const newPassword = await readNewPassword(request);

  if (!isValidNewPassword(newPassword)) {
    return json(400, { reason: 'invalid_field', field: 'new_password' });
  }

  if (!caller.temporaryPassword) {
    return json(403, { reason: 'not_temporary' });
  }

  await dependencies.updatePassword(caller.id, newPassword);
  await dependencies.clearTemporaryPassword(caller.id);

  return new Response(null, { status: 204 });
}
