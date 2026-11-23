import { assertEquals } from '@std/assert';
import { type Dependencies, handleHotPetroMode } from './handler.ts';

const key = 'shared-station-key';
const nonce = `1792720800000.${'A'.repeat(43)}`;
const signature = 'e3b1640071b6ec059545610b81d8fad18516ffed35057b06c35d4ab52bb9b9d4';
const issuedAt = new Date(1792720800000);

function fakeDependencies(now = new Date(issuedAt.getTime() + 5000)) {
  const calls: string[] = [];
  const dependencies: Dependencies = {
    stationKey: key,
    now: () => now,
    signInStation: () => {
      calls.push('station');

      return Promise.resolve({
        userId: 'station-1',
        accessToken: 'station-access',
        refreshToken: 'station-refresh',
      });
    },
  };

  return { dependencies, calls };
}

async function enter(body: unknown, dependencies: Dependencies, method = 'POST') {
  const response = await handleHotPetroMode(
    new Request('http://localhost/enter-hot-petro-mode', {
      method,
      body: method === 'POST' ? JSON.stringify(body) : undefined,
    }),
    dependencies,
  );

  return { status: response.status, body: await response.json() };
}

Deno.test('gives the session of the station on the station network (HU34, RN19)', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await enter({ proof: { nonce, signature } }, dependencies);

  assertEquals(result, {
    status: 200,
    body: {
      user_id: 'station-1',
      access_token: 'station-access',
      refresh_token: 'station-refresh',
    },
  });
  assertEquals(calls, ['station']);
});

Deno.test('refuses a proof made with another key', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await enter({ proof: { nonce, signature: '0'.repeat(64) } }, dependencies);

  assertEquals(result, { status: 403, body: { reason: 'outside_station_network' } });
  assertEquals(calls, []);
});

Deno.test('refuses a proof older than 60 seconds (RN19A)', async () => {
  const { dependencies, calls } = fakeDependencies(new Date(issuedAt.getTime() + 61_000));

  const result = await enter({ proof: { nonce, signature } }, dependencies);

  assertEquals(result, { status: 403, body: { reason: 'outside_station_network' } });
  assertEquals(calls, []);
});

Deno.test('refuses a request without the proof', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await enter({}, dependencies);

  assertEquals(result, { status: 403, body: { reason: 'outside_station_network' } });
  assertEquals(calls, []);
});

Deno.test('accepts only POST', async () => {
  const { dependencies, calls } = fakeDependencies();

  const result = await enter(null, dependencies, 'GET');

  assertEquals(result, { status: 405, body: { reason: 'method_not_allowed' } });
  assertEquals(calls, []);
});
