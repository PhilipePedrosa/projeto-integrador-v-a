export interface StationProof {
  nonce: string;
  signature: string;
}

const noncePattern = /^(\d{13})\.[A-Za-z0-9_-]{43}$/;
const maximumAgeInMilliseconds = 60_000;
const encoder = new TextEncoder();

function toHex(bytes: ArrayBuffer): string {
  return Array.from(new Uint8Array(bytes), (byte) => byte.toString(16).padStart(2, '0')).join('');
}

function sameText(received: string, expected: string): boolean {
  let difference = received.length ^ expected.length;

  for (let index = 0; index < Math.min(received.length, expected.length); index++) {
    difference |= received.charCodeAt(index) ^ expected.charCodeAt(index);
  }

  return difference === 0;
}

async function sign(nonce: string, key: string): Promise<string> {
  const cryptoKey = await crypto.subtle.importKey(
    'raw',
    encoder.encode(key),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );

  return toHex(await crypto.subtle.sign('HMAC', cryptoKey, encoder.encode(nonce)));
}

export async function sha256Hex(text: string): Promise<string> {
  return toHex(await crypto.subtle.digest('SHA-256', encoder.encode(text)));
}

export async function isValidProof(proof: StationProof, key: string, now: Date): Promise<boolean> {
  const issuedAt = noncePattern.exec(proof.nonce)?.[1];

  if (key === '' || issuedAt === undefined) {
    return false;
  }

  const age = now.getTime() - Number(issuedAt);

  if (Math.abs(age) > maximumAgeInMilliseconds) {
    return false;
  }

  return sameText(proof.signature, await sign(proof.nonce, key));
}
