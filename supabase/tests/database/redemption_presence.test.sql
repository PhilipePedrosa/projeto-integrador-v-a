begin;
select plan(12);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('c2000000-0000-4000-8000-000000000002'),
  ('c3000000-0000-4000-8000-000000000003'),
  ('c4000000-0000-4000-8000-000000000004');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria Clara',
  'da Silva Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_company_customer('c2000000-0000-4000-8000-000000000002', '11222333000181',
  'Transportes Cerrado Ltda.', 'Cerrado Log', 'Ativa', '62999998888', 'frota@example.com',
  '74000000', 'Avenida Goiás', 'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_company_customer('c3000000-0000-4000-8000-000000000003', '11444777000161',
  'Posto Exemplo Ltda.', null, 'Ativa', '62988887777', 'posto@example.com', '74000000',
  'Rua 1', 'Centro', 'Goiânia', 'GO', '1.0', false);
select create_operator('c4000000-0000-4000-8000-000000000004', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
update wallets set points = 248.50 where user_id = 'c1000000-0000-4000-8000-000000000001';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

create temporary table published on commit drop as select publish_presence() as presence;

select matches(
  (select presence ->> 'token' from published),
  '^[0-9a-f]{24}$',
  'the presence gets a temporary identifier of 24 hexadecimal digits (HU29 criterion 1, RN42)'
);

select results_eq(
  $$select presence ->> 'name', (presence ->> 'points')::numeric from published$$,
  $$values ('Maria S.'::text, 248.50::numeric)$$,
  'the customer sees the own abbreviated name and the points (T21, RN23)'
);

reset role;

select results_eq(
  $$select token, expires_at = now() + interval '10 minutes' from redemption_presences$$,
  $$select (presence ->> 'token')::char(24), true from published$$,
  'the server keeps the identifier for 10 minutes'
);

set local role authenticated;
select publish_presence();
reset role;

select results_eq(
  $$select count(*), bool_and(token <> (select presence ->> 'token' from published))
    from redemption_presences$$,
  $$values (1::bigint, true)$$,
  'a new presence replaces the previous identifier of the customer'
);

set local role authenticated;
select lives_ok($$select withdraw_presence()$$, 'the customer withdraws the presence');
reset role;

select is(
  (select count(*) from redemption_presences),
  0::bigint,
  'the identifier stops being valid once the customer leaves the screen (HU29 criterion 2)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c2000000-0000-4000-8000-000000000002"}', true);

select is(
  publish_presence() ->> 'name',
  'Cerrado Log',
  'a company appears by the trade name (RN23)'
);

select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select is(
  publish_presence() ->> 'name',
  'Posto Exemplo Ltda.',
  'a company without a trade name appears by the legal name (RN23)'
);

select set_config('request.jwt.claims', '{"sub": "c4000000-0000-4000-8000-000000000004"}', true);

select throws_ok(
  $$select publish_presence()$$,
  '42501',
  'only a customer becomes visible for the redemption',
  'an operator does not become visible for the redemption'
);

reset role;

select is(
  has_table_privilege('authenticated', 'redemption_presences', 'select'),
  false,
  'a user does not read the presences directly'
);

select is(
  has_function_privilege('anon', 'publish_presence()', 'execute'),
  false,
  'an anonymous request does not become visible'
);

select is(
  has_function_privilege('anon', 'withdraw_presence()', 'execute'),
  false,
  'an anonymous request does not withdraw a presence'
);

select * from finish();
rollback;
