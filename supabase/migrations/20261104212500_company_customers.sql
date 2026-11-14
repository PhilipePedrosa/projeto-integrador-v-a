create function public.start_customer_records(
  p_user_id uuid,
  p_terms_version text,
  p_marketing_consent boolean
) returns void
language sql
set search_path = public
as $$
  insert into wallets (user_id) values (p_user_id);
  insert into terms_acceptances (user_id, version) values (p_user_id, p_terms_version);
  insert into marketing_consents (user_id, granted) values (p_user_id, p_marketing_consent);
$$;

revoke execute on function public.start_customer_records(uuid, text, boolean)
  from public, anon, authenticated;

create or replace function public.create_customer(
  p_user_id uuid,
  p_identifier text,
  p_name text,
  p_last_name text,
  p_phone text,
  p_email text,
  p_postal_code text,
  p_street text,
  p_district text,
  p_city text,
  p_state text,
  p_terms_version text,
  p_marketing_consent boolean
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into users (id, identifier, role)
  values (p_user_id, p_identifier, 4);

  insert into profiles (
    user_id, person_type, name, last_name, phone, email,
    postal_code, street, district, city, state
  )
  values (
    p_user_id, 'PF', p_name, p_last_name, p_phone, p_email,
    p_postal_code, p_street, p_district, p_city, p_state
  );

  perform start_customer_records(p_user_id, p_terms_version, p_marketing_consent);
end;
$$;

create function public.create_company_customer(
  p_user_id uuid,
  p_identifier text,
  p_legal_name text,
  p_trade_name text,
  p_registration_status text,
  p_phone text,
  p_email text,
  p_postal_code text,
  p_street text,
  p_district text,
  p_city text,
  p_state text,
  p_terms_version text,
  p_marketing_consent boolean
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into users (id, identifier, role)
  values (p_user_id, p_identifier, 4);

  insert into profiles (
    user_id, person_type, legal_name, trade_name, registration_status, phone,
    email, postal_code, street, district, city, state
  )
  values (
    p_user_id, 'PJ', p_legal_name, p_trade_name, p_registration_status, p_phone,
    p_email, p_postal_code, p_street, p_district, p_city, p_state
  );

  perform start_customer_records(p_user_id, p_terms_version, p_marketing_consent);
end;
$$;

revoke execute on function public.create_company_customer(
  uuid, text, text, text, text, text, text, text, text, text, text, text, text, boolean
) from public, anon, authenticated;
grant execute on function public.create_company_customer(
  uuid, text, text, text, text, text, text, text, text, text, text, text, text, boolean
) to service_role;
