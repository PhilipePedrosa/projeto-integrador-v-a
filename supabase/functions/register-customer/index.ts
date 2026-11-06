import { createClient } from '@supabase/supabase-js';
import {
  type CompanyData,
  type CustomerData,
  type Dependencies,
  handleRegistration,
  type IndividualData,
} from './handler.ts';

const url = Deno.env.get('SUPABASE_URL')!;
const admin = createClient(url, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);
const anon = createClient(url, Deno.env.get('SUPABASE_ANON_KEY')!);

const uniqueViolation = '23505';

function accountParameters(customer: CustomerData) {
  return {
    p_phone: customer.phone,
    p_email: customer.email,
    p_postal_code: customer.postalCode,
    p_street: customer.street,
    p_district: customer.district,
    p_city: customer.city,
    p_state: customer.state,
    p_terms_version: customer.termsVersion,
    p_marketing_consent: customer.marketingConsent,
  };
}

function individualParameters(id: string, customer: IndividualData) {
  return {
    p_user_id: id,
    p_identifier: customer.cpf,
    p_name: customer.name,
    p_last_name: customer.lastName,
    ...accountParameters(customer),
  };
}

function companyParameters(id: string, customer: CompanyData) {
  return {
    p_user_id: id,
    p_identifier: customer.cnpj,
    p_legal_name: customer.legalName,
    p_trade_name: customer.tradeName,
    p_registration_status: customer.registrationStatus,
    ...accountParameters(customer),
  };
}

const dependencies: Dependencies = {
  async customerExists(identifier: string) {
    const { data, error } = await admin.from('users').select('id').eq('identifier', identifier)
      .maybeSingle();

    if (error) throw error;

    return data !== null;
  },

  async createAuthUser(email: string, password: string) {
    const { data, error } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
    });

    if (error?.code === 'email_exists') return 'email_in_use';
    if (error) throw error;

    return { id: data.user.id };
  },

  async createCustomer(id: string, customer: CustomerData) {
    const { error } = 'cnpj' in customer
      ? await admin.rpc('create_company_customer', companyParameters(id, customer))
      : await admin.rpc('create_customer', individualParameters(id, customer));

    return error ? { ok: false, duplicated: error.code === uniqueViolation } : { ok: true };
  },

  async deleteAuthUser(id: string) {
    await admin.auth.admin.deleteUser(id);
  },

  async signIn(email: string, password: string) {
    const { data, error } = await anon.auth.signInWithPassword({ email, password });

    if (error) throw error;

    return {
      accessToken: data.session.access_token,
      refreshToken: data.session.refresh_token,
    };
  },
};

Deno.serve((request) => handleRegistration(request, dependencies));
