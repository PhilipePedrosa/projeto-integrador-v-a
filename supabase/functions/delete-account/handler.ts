export interface Caller {
  id: string;
  role: number;
}

export interface Dependencies {
  caller(token: string): Promise<Caller | null>;
  deleteUser(id: string): Promise<void>;
}

const customerRole = 4;

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

export async function handleAccountDeletion(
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

  if (caller.role !== customerRole) {
    return json(403, { reason: 'not_a_customer' });
  }

  await dependencies.deleteUser(caller.id);

  return new Response(null, { status: 204 });
}
