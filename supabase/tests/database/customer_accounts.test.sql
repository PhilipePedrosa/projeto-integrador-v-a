begin;
select plan(20);

select has_table('public', 'users', 'users exists');
select has_table('public', 'profiles', 'profiles exists');
select has_table('public', 'wallets', 'wallets exists');
select has_table('public', 'terms_acceptances', 'terms_acceptances exists');
select has_table('public', 'marketing_consents', 'marketing_consents exists');

select is(
  (select bool_and(relrowsecurity) from pg_class
   where oid in ('public.users'::regclass, 'public.profiles'::regclass,
                 'public.wallets'::regclass, 'public.terms_acceptances'::regclass,
                 'public.marketing_consents'::regclass)),
  true,
  'row level security is enabled on every table (RNF09)'
);

insert into auth.users (id) values
  ('6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45'),
  ('0b9d4c1e-3a7f-4e2d-8c6b-5f4a3e2d1c0b');

select lives_ok(
  $$select create_customer(
    '6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45', '52998224725', 'Maria', 'Souza',
    '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
    'Setor Central', 'Goiânia', 'GO', '1.0', true)$$,
  'create_customer creates a customer'
);

select results_eq(
  $$select identifier, role, active, temporary_password from users
    where id = '6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45'$$,
  $$values ('52998224725'::text, 4::smallint, true, false)$$,
  'the user is an active customer identified by the CPF'
);

select results_eq(
  $$select person_type, name, last_name, phone, email, postal_code, street,
           district, city, state from profiles
    where user_id = '6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45'$$,
  $$values ('PF'::char(2), 'Maria'::text, 'Souza'::text, '62999998888'::text,
            'maria@example.com'::text, '74000000'::char(8), 'Avenida Goiás'::text,
            'Setor Central'::text, 'Goiânia'::text, 'GO'::char(2))$$,
  'the profile keeps the personal data of the customer'
);

select results_eq(
  $$select points from wallets where user_id = '6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45'$$,
  $$values (0::numeric(12,2))$$,
  'the wallet starts empty'
);

select results_eq(
  $$select version, accepted_at = now() from terms_acceptances
    where user_id = '6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45'$$,
  $$values ('1.0'::text, true)$$,
  'the terms acceptance keeps the version, the date and the time (RN53)'
);

select results_eq(
  $$select granted, changed_at = now() from marketing_consents
    where user_id = '6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45'$$,
  $$values (true, true)$$,
  'the marketing consent keeps the choice, the date and the time (RN55A)'
);

select throws_ok(
  $$select create_customer(
    '0b9d4c1e-3a7f-4e2d-8c6b-5f4a3e2d1c0b', '52998224725', 'João', 'Lima',
    '62988887777', 'joao@example.com', '74000000', 'Rua 1', 'Centro',
    'Goiânia', 'GO', '1.0', false)$$,
  '23505',
  null,
  'a second account with the same CPF is refused (RN05)'
);

select is(
  has_function_privilege('authenticated', 'create_customer(uuid, text, text, text, text, text, text, text, text, text, text, text, boolean)', 'execute'),
  false,
  'only the server can call create_customer'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45"}', true);

select is((select count(*) from users), 1::bigint, 'a customer sees only the own user');
select is((select count(*) from profiles), 1::bigint, 'a customer sees only the own profile');
select is((select count(*) from wallets), 1::bigint, 'a customer sees only the own wallet');
select is((select count(*) from terms_acceptances), 1::bigint, 'a customer sees only the own acceptances');
select is((select count(*) from marketing_consents), 1::bigint, 'a customer sees only the own consents');

select set_config('request.jwt.claims', '{"sub": "0b9d4c1e-3a7f-4e2d-8c6b-5f4a3e2d1c0b"}', true);
select is((select count(*) from users), 0::bigint, 'another person does not see the customer');

select * from finish();
rollback;
