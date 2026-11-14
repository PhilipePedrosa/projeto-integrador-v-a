const cnpjFormat = /^[0-9A-Z]{12}\d{2}$/;
const firstWeights = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
const secondWeights = [6, ...firstWeights];
const zero = 48;

function checkDigit(values: number[], weights: number[]): number {
  const sum = weights.reduce((total, weight, index) => total + values[index] * weight, 0);
  const remainder = sum % 11;

  return remainder < 2 ? 0 : 11 - remainder;
}

export function isValidCnpj(cnpj: string): boolean {
  if (!cnpjFormat.test(cnpj) || new Set(cnpj).size === 1) {
    return false;
  }

  const values = [...cnpj].map((character) => character.charCodeAt(0) - zero);

  return checkDigit(values, firstWeights) === values[12] &&
    checkDigit(values, secondWeights) === values[13];
}
