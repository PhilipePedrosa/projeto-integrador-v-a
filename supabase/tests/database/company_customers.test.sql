begin;
select plan(9);

insert into auth.users (id) values
  ('7a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'),
  ('8b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e'),
  ('9c4d5e6f-7a8b-4c9d-0e1f-2a3b4c5d6e7f');

select lives_ok(
  $$select create_company_customer(
    '7a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', '12ABC34501DE35',
    'Transportes Cerrado Ltda.', 'Cerrado Log', 'Ativa', '62999998888',
    'frota@example.com', '74000000', 'Avenida Goiás', 'Setor Central',
    'Goiânia', 'GO', '1.0', true)$$,
  'create_company_customer creates a company customer'
);

select results_eq(
  $$select identifier, role, active from users
    where id = '7a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'$$,
  $$values ('12ABC34501DE35'::text, 4::smallint, true)$$,
  'the user is an active customer identified by the CNPJ (RN02)'
);

select results_eq(
  $$select person_type, name, last_name, legal_name, trade_name,
           registration_status, phone, email, postal_code, street, district,
           city, state from profiles
    where user_id = '7a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'$$,
  $$values ('PJ'::char(2), null::text, null::text,
            'Transportes Cerrado Ltda.'::text, 'Cerrado Log'::text, 'Ativa'::text,
            '62999998888'::text, 'frota@example.com'::text, '74000000'::char(8),
            'Avenida Goiás'::text, 'Setor Central'::text, 'Goiânia'::text,
            'GO'::char(2))$$,
  'the profile keeps the data of the company (RF11)'
);

select results_eq(
  $$select points from wallets where user_id = '7a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'$$,
  $$values (0::numeric(12,2))$$,
  'the wallet of the company starts empty'
);

select results_eq(
  $$select (select version from terms_acceptances
            where user_id = '7a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'),
           (select granted from marketing_consents
            where user_id = '7a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d')$$,
  $$values ('1.0'::text, true)$$,
  'the company keeps the terms acceptance and the marketing consent (RN53, RN55A)'
);

select lives_ok(
  $$select create_company_customer(
    '8b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e', '11222333000181',
    'Posto Exemplo Ltda.', null, 'Ativa', '62988887777', 'posto@example.com',
    '74000000', 'Rua 1', 'Centro', 'Goiânia', 'GO', '1.0', false)$$,
  'a company without a trade name is accepted'
);

select throws_ok(
  $$select create_company_customer(
    '9c4d5e6f-7a8b-4c9d-0e1f-2a3b4c5d6e7f', '12ABC34501DE35',
    'Outra Ltda.', null, 'Ativa', '62977776666', 'outra@example.com',
    '74000000', 'Rua 2', 'Centro', 'Goiânia', 'GO', '1.0', false)$$,
  '23505',
  null,
  'a second account with the same CNPJ is refused (RN05)'
);

select is(
  has_function_privilege('authenticated', 'create_company_customer(uuid, text, text, text, text, text, text, text, text, text, text, text, text, boolean)', 'execute'),
  false,
  'only the server can call create_company_customer'
);

select is(
  has_function_privilege('anon', 'create_company_customer(uuid, text, text, text, text, text, text, text, text, text, text, text, text, boolean)', 'execute'),
  false,
  'an anonymous request cannot call create_company_customer'
);

select * from finish();
rollback;
