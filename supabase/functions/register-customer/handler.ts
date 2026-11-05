import { isValidCnpj } from '../_shared/cnpj.ts';
import { isValidCpf } from '../_shared/cpf.ts';

interface AccountData {
  phone: string;
  email: string;
  postalCode: string;
  street: string;
  district: string;
  city: string;
  state: string;
  termsVersion: string;
  marketingConsent: boolean;
}

export interface IndividualData extends AccountData {
  cpf: string;
  name: string;
  lastName: string;
}

export interface CompanyData extends AccountData {
  cnpj: string;
  legalName: string;
  tradeName: string | null;
  registrationStatus: string;
}

export type CustomerData = IndividualData | CompanyData;

export interface Dependencies {
  customerExists(identifier: string): Promise<boolean>;
  createAuthUser(email: string, password: string): Promise<{ id: string } | 'email_in_use'>;
  createCustomer(
    id: string,
    data: CustomerData,
  ): Promise<{ ok: true } | { ok: false; duplicated: boolean }>;
  deleteAuthUser(id: string): Promise<void>;
  signIn(email: string, password: string): Promise<{ accessToken: string; refreshToken: string }>;
}

type Body = Record<string, unknown>;

const text = (value: unknown) => typeof value === 'string' && value.trim() !== '';

type Rules = Record<string, (value: unknown) => boolean>;

const individualRules: Rules = {
  cpf: (value) => typeof value === 'string' && isValidCpf(value),
  name: text,
  last_name: text,
};

const companyRules: Rules = {
  cnpj: (value) => typeof value === 'string' && isValidCnpj(value),
  legal_name: text,
  trade_name: (value) => value === null || typeof value === 'string',
  registration_status: text,
};

const accountRules: Rules = {
  phone: (value) => typeof value === 'string' && /^\d{10,11}$/.test(value),
  email: (value) => typeof value === 'string' && /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(value),
  postal_code: (value) => typeof value === 'string' && /^\d{8}$/.test(value),
  street: text,
  district: text,
  city: text,
  state: (value) => typeof value === 'string' && /^[A-Z]{2}$/.test(value),
  password: (value) => typeof value === 'string' && /^\d{6}$/.test(value),
  terms_version: text,
  marketing_consent: (value) => typeof value === 'boolean',
};

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'content-type': 'application/json' },
  });
}

const isCompany = (body: Body) => body.cnpj !== undefined;

function invalidField(body: Body): string | undefined {
  const rules = { ...(isCompany(body) ? companyRules : individualRules), ...accountRules };

  return Object.keys(rules).find((field) => !rules[field](body[field]));
}

function customerData(body: Body): CustomerData {
  return isCompany(body)
    ? {
      cnpj: body.cnpj as string,
      legalName: (body.legal_name as string).trim(),
      tradeName: body.trade_name as string | null,
      registrationStatus: body.registration_status as string,
      ...accountData(body),
    }
    : {
      cpf: body.cpf as string,
      name: (body.name as string).trim(),
      lastName: (body.last_name as string).trim(),
      ...accountData(body),
    };
}

function accountData(body: Body): AccountData {
  return {
    phone: body.phone as string,
    email: body.email as string,
    postalCode: body.postal_code as string,
    street: body.street as string,
    district: body.district as string,
    city: body.city as string,
    state: body.state as string,
    termsVersion: body.terms_version as string,
    marketingConsent: body.marketing_consent as boolean,
  };
}

function identifier(data: CustomerData): string {
  return 'cnpj' in data ? data.cnpj : data.cpf;
}

function documentInUse(data: CustomerData): string {
  return 'cnpj' in data ? 'cnpj_in_use' : 'cpf_in_use';
}

async function readBody(request: Request): Promise<Body | undefined> {
  try {
    return await request.json();
  } catch {
    return undefined;
  }
}

export async function handleRegistration(
  request: Request,
  dependencies: Dependencies,
): Promise<Response> {
  if (request.method !== 'POST') {
    return json(405, { reason: 'method_not_allowed' });
  }

  const body = await readBody(request);

  if (body === undefined) {
    return json(400, { reason: 'invalid_body' });
  }

  const field = invalidField(body);

  if (field !== undefined) {
    return json(400, { reason: 'invalid_field', field });
  }

  const data = customerData(body);

  if (await dependencies.customerExists(identifier(data))) {
    return json(409, { reason: documentInUse(data) });
  }

  return createAccount(data, body.password as string, dependencies);
}

async function createAccount(
  data: CustomerData,
  password: string,
  dependencies: Dependencies,
): Promise<Response> {
  const authUser = await dependencies.createAuthUser(data.email, password);

  if (authUser === 'email_in_use') {
    return json(409, { reason: 'email_in_use' });
  }

  const created = await dependencies.createCustomer(authUser.id, data);

  if (!created.ok) {
    await dependencies.deleteAuthUser(authUser.id);

    return created.duplicated
      ? json(409, { reason: documentInUse(data) })
      : json(500, { reason: 'registration_failed' });
  }

  const session = await dependencies.signIn(data.email, password);

  return json(201, {
    user_id: authUser.id,
    access_token: session.accessToken,
    refresh_token: session.refreshToken,
  });
}
