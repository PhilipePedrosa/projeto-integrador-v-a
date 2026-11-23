import { isValidProof, type StationProof } from '../_shared/station_proof.ts';

export interface StationSession {
  userId: string;
  accessToken: string;
  refreshToken: string;
}

export interface Dependencies {
  stationKey: string;
  now(): Date;
  signInStation(): Promise<StationSession>;
}

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

async function readProof(request: Request): Promise<StationProof | undefined> {
  try {
    const proof = (await request.json())?.proof;

    return typeof proof?.nonce === 'string' && typeof proof?.signature === 'string'
      ? proof
      : undefined;
  } catch {
    return undefined;
  }
}

export async function handleHotPetroMode(
  request: Request,
  dependencies: Dependencies,
): Promise<Response> {
  if (request.method !== 'POST') {
    return json(405, { reason: 'method_not_allowed' });
  }

  const proof = await readProof(request);

  if (
    proof === undefined ||
    !await isValidProof(proof, dependencies.stationKey, dependencies.now())
  ) {
    return json(403, { reason: 'outside_station_network' });
  }

  const session = await dependencies.signInStation();

  return json(200, {
    user_id: session.userId,
    access_token: session.accessToken,
    refresh_token: session.refreshToken,
  });
}
