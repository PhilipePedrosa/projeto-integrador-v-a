const cpfFormat = /^\d{11}$/;

function checkDigit(digits: number[], position: number): number {
  let sum = 0;

  for (let index = 0; index < position; index++) {
    sum += digits[index] * (position + 1 - index);
  }

  const remainder = (sum * 10) % 11;

  return remainder === 10 ? 0 : remainder;
}

export function isValidCpf(cpf: string): boolean {
  if (!cpfFormat.test(cpf) || new Set(cpf).size === 1) {
    return false;
  }

  const digits = [...cpf].map(Number);

  return checkDigit(digits, 9) === digits[9] && checkDigit(digits, 10) === digits[10];
}
