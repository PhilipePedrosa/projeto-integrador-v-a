export interface Account {
  id: string;
  role: number;
  active: boolean;
  temporaryPassword: boolean;
}

export interface Dependencies {
  lockedUntil(identifier: string): Promise<Date | null>;
  findAccount(identifier: string): Promise<Account | null>;
  signIn(
    userId: string,
    password: string,
  ): Promise<{ accessToken: string; refreshToken: string } | null>;
  recordFailure(identifier: string): Promise<Date | null>;
  clearFailures(identifier: string): Promise<void>;
  now(): Date;
}

type Body = Record<string, unknown>;

const rules: Record<string, (value: unknown) => boolean> = {
  identifier: (value) => typeof value === 'string' && value.trim() !== '',
  password: (value) => typeof value === 'string' && /^\d{6}$/.test(value),
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

function locked(lockEnd: Date): Response {
  return json(423, { reason: 'locked', locked_until: lockEnd.toISOString() });
}

async function readBody(request: Request): Promise<Body | undefined> {
  try {
    return await request.json();
  } catch {
    return undefined;
  }
}

export async function handleSignIn(
  request: Request,
  dependencies: Dependencies,
): Promise<Response> {
  if (request.method !== 'POST') {
    return json(405, { reason: 'method_not_allowed' });
  }

  const body = await readBody(request);

  if (body === undefined || body === null) {
    return json(400, { reason: 'invalid_body' });
  }

  const field = Object.keys(rules).find((name) => !rules[name](body[name]));

  if (field !== undefined) {
    return json(400, { reason: 'invalid_field', field });
  }

  const identifier = body.identifier as string;
  const lockEnd = await dependencies.lockedUntil(identifier);

  if (lockEnd !== null && lockEnd > dependencies.now()) {
    return locked(lockEnd);
  }

  return checkCredentials(identifier, body.password as string, dependencies);
}

async function checkCredentials(
  identifier: string,
  password: string,
  dependencies: Dependencies,
): Promise<Response> {
  const account = await dependencies.findAccount(identifier);
  const session = account?.active ? await dependencies.signIn(account.id, password) : null;

  if (account === null || session === null) {
    const lockEnd = await dependencies.recordFailure(identifier);

    return lockEnd === null ? json(401, { reason: 'invalid_credentials' }) : locked(lockEnd);
  }

  await dependencies.clearFailures(identifier);

  return json(200, {
    user_id: account.id,
    role: account.role,
    temporary_password: account.temporaryPassword,
    access_token: session.accessToken,
    refresh_token: session.refreshToken,
  });
}
