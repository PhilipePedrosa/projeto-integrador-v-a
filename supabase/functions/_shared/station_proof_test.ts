import { assert, assertEquals, assertFalse } from '@std/assert';
import { isValidProof, sha256Hex } from './station_proof.ts';

const key = 'shared-station-key';
const nonce = `1792720800000.${'A'.repeat(43)}`;
const signature = 'e3b1640071b6ec059545610b81d8fad18516ffed35057b06c35d4ab52bb9b9d4';
const issuedAt = new Date(1792720800000);

function secondsLater(seconds: number) {
  return new Date(issuedAt.getTime() + seconds * 1000);
}

Deno.test('accepts the HMAC-SHA256 signature of the station server (RN19)', async () => {
  assert(await isValidProof({ nonce, signature }, key, secondsLater(5)));
});

Deno.test('refuses a signature made with another key', async () => {
  assertFalse(await isValidProof({ nonce, signature }, 'other-key', secondsLater(5)));
});

Deno.test('refuses a proof older than 60 seconds (RN19A)', async () => {
  assert(await isValidProof({ nonce, signature }, key, secondsLater(60)));
  assertFalse(await isValidProof({ nonce, signature }, key, secondsLater(61)));
});

Deno.test('refuses a proof from more than 60 seconds in the future', async () => {
  assertFalse(await isValidProof({ nonce, signature }, key, secondsLater(-61)));
});

Deno.test('refuses a nonce out of the format and a missing key', async () => {
  assertFalse(await isValidProof({ nonce: 'abc', signature }, key, secondsLater(5)));
  assertFalse(await isValidProof({ nonce, signature }, '', secondsLater(5)));
});

Deno.test('writes the SHA-256 of a text in lowercase hexadecimal', async () => {
  assertEquals(
    await sha256Hex('device-credential'),
    '2ac03d36456383f21e36e74d68313d043a18bc349c101593d82a5f476cb6323f',
  );
});
