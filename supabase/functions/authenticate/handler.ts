import { isValidProof, sha256Hex, type StationProof } from '../_shared/station_proof.ts';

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
  stationKey: string;
  newCredential(): string;
  isTrustedDevice(userId: string, credentialHash: string): Promise<boolean>;
  renewTrustedDevice(userId: string, credentialHash: string, expiresAt: Date): Promise<boolean>;
  trustDevice(userId: string, credentialHash: string, expiresAt: Date): Promise<void>;
  activeAdminExists(): Promise<boolean>;
  signInSystem(): Promise<{ userId: string; accessToken: string; refreshToken: string }>;
  endSession(accessToken: string): Promise<void>;
}

type Body = Record<string, unknown>;

const role = { system: 1, admin: 2, attendant: 3, customer: 4 };
const signInRoles = [role.admin, role.attendant, role.customer];
const validationInMilliseconds = 7 * 24 * 60 * 60 * 1000;

const isProof = (value: unknown) =>
  typeof value === 'object' && value !== null &&
  typeof (value as Body).nonce === 'string' && typeof (value as Body).signature === 'string';

const systemTimeZone = 'America/Sao_Paulo';

const rules: Record<string, (value: unknown, body: Body) => boolean> = {
  identifier: (value) => typeof value === 'string',
  password: (value, body) =>
    typeof value === 'string' && (body.identifier === '' ? /^\d{12}$/ : /^\d{6}$/).test(value),
  proof: (value) => value === undefined || isProof(value),
  credential: (value) => value === undefined || typeof value === 'string',
};

interface Attempt {
  identifier: string;
  password: string;
  proof?: StationProof;
  credential?: string;
}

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

  const field = Object.keys(rules).find((name) => !rules[name](body[name], body));

  if (field !== undefined) {
    return json(400, { reason: 'invalid_field', field });
  }

  const attempt = body as unknown as Attempt;
  const lockEnd = await dependencies.lockedUntil(attempt.identifier);

  if (lockEnd !== null && lockEnd > dependencies.now()) {
    return locked(lockEnd);
  }

  return attempt.identifier === ''
    ? checkSystemUser(attempt, dependencies)
    : checkCredentials(attempt, dependencies);
}

function systemPassword(now: Date): string {
  const parts = Object.fromEntries(
    new Intl.DateTimeFormat('en-GB', {
      timeZone: systemTimeZone,
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
      hour: '2-digit',
      minute: '2-digit',
      hourCycle: 'h23',
    }).formatToParts(now).map((part) => [part.type, part.value]),
  );

  return `${parts.day}${parts.month}${parts.year}${parts.hour}${parts.minute}`;
}

async function checkSystemUser(attempt: Attempt, dependencies: Dependencies): Promise<Response> {
  const now = dependencies.now();
  const allowed = attempt.password === systemPassword(now) &&
    attempt.proof !== undefined &&
    await isValidProof(attempt.proof, dependencies.stationKey, now) &&
    !await dependencies.activeAdminExists();

  if (!allowed) {
    const lockEnd = await dependencies.recordFailure(attempt.identifier);

    return lockEnd === null ? json(401, { reason: 'invalid_credentials' }) : locked(lockEnd);
  }

  const session = await dependencies.signInSystem();

  await dependencies.clearFailures(attempt.identifier);

  return json(200, {
    user_id: session.userId,
    role: role.system,
    temporary_password: false,
    access_token: session.accessToken,
    refresh_token: session.refreshToken,
    credential: null,
  });
}

async function checkCredentials(attempt: Attempt, dependencies: Dependencies): Promise<Response> {
  const account = await dependencies.findAccount(attempt.identifier);
  const session = account?.active ? await dependencies.signIn(account.id, attempt.password) : null;

  if (account === null || session === null) {
    const lockEnd = await dependencies.recordFailure(attempt.identifier);

    return lockEnd === null ? json(401, { reason: 'invalid_credentials' }) : locked(lockEnd);
  }

  const access = await checkAccess(account, attempt, dependencies);

  if (access.refusal !== undefined) {
    await dependencies.endSession(session.accessToken);

    return json(403, { reason: access.refusal });
  }

  await dependencies.clearFailures(attempt.identifier);

  return json(200, {
    user_id: account.id,
    role: account.role,
    temporary_password: account.temporaryPassword,
    access_token: session.accessToken,
    refresh_token: session.refreshToken,
    credential: access.credential ?? null,
  });
}

interface Access {
  refusal?: string;
  credential?: string;
}

async function checkAccess(
  account: Account,
  attempt: Attempt,
  dependencies: Dependencies,
): Promise<Access> {
  if (!signInRoles.includes(account.role)) {
    return { refusal: 'role_not_allowed' };
  }

  if (account.role === role.customer) {
    return {};
  }

  const onStationNetwork = attempt.proof !== undefined &&
    await isValidProof(attempt.proof, dependencies.stationKey, dependencies.now());

  if (account.role === role.attendant) {
    return onStationNetwork ? {} : { refusal: 'outside_station_network' };
  }

  return onStationNetwork
    ? await validateDevice(account, attempt, dependencies)
    : await checkValidatedDevice(account, attempt, dependencies);
}

async function validateDevice(
  account: Account,
  attempt: Attempt,
  dependencies: Dependencies,
): Promise<Access> {
  const expiresAt = new Date(dependencies.now().getTime() + validationInMilliseconds);

  if (
    attempt.credential !== undefined &&
    await dependencies.renewTrustedDevice(
      account.id,
      await sha256Hex(attempt.credential),
      expiresAt,
    )
  ) {
    return {};
  }

  const credential = dependencies.newCredential();

  await dependencies.trustDevice(account.id, await sha256Hex(credential), expiresAt);

  return { credential };
}

async function checkValidatedDevice(
  account: Account,
  attempt: Attempt,
  dependencies: Dependencies,
): Promise<Access> {
  const trusted = attempt.credential !== undefined &&
    await dependencies.isTrustedDevice(account.id, await sha256Hex(attempt.credential));

  return trusted ? {} : { refusal: 'outside_station_network' };
}
