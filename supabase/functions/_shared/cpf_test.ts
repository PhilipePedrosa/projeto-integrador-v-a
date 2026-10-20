import { assert, assertFalse } from '@std/assert';
import { isValidCpf } from './cpf.ts';

Deno.test('accepts a CPF with correct check digits', () => {
  assert(isValidCpf('52998224725'));
});

Deno.test('rejects a CPF with a wrong check digit', () => {
  assertFalse(isValidCpf('52998224724'));
});

Deno.test('rejects a CPF with all digits equal or without 11 digits', () => {
  assertFalse(isValidCpf('11111111111'));
  assertFalse(isValidCpf('529982247'));
  assertFalse(isValidCpf('529.982.247-25'));
});
