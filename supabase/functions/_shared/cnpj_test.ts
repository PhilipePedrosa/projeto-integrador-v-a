import { assert, assertFalse } from '@std/assert';
import { isValidCnpj } from './cnpj.ts';

Deno.test('accepts a numeric CNPJ with correct check digits', () => {
  assert(isValidCnpj('11222333000181'));
});

Deno.test('accepts an alphanumeric CNPJ of the IN RFB 2.229/2024', () => {
  assert(isValidCnpj('12ABC34501DE35'));
});

Deno.test('rejects a CNPJ with a wrong check digit', () => {
  assertFalse(isValidCnpj('11222333000182'));
  assertFalse(isValidCnpj('12ABC34501DE36'));
});

Deno.test('rejects a CNPJ out of the normalized format', () => {
  assertFalse(isValidCnpj('00000000000000'));
  assertFalse(isValidCnpj('12abc34501de35'));
  assertFalse(isValidCnpj('12ABC34501DE3A'));
  assertFalse(isValidCnpj('12.ABC.345/01DE-35'));
  assertFalse(isValidCnpj('1122233300018'));
});
