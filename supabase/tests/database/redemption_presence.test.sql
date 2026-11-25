begin;
select plan(16);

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
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);
insert into discount_types (id, fuel_id, amount, milestone_liters, validity_days, non_cumulative)
values ('e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
  20, 200, 30, false);
insert into discounts (id, wallet_id, discount_type_id, fuel_id, amount, valid_until)
values
  ('d1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, now() + interval '5 days'),
  ('d2000000-0000-4000-8000-000000000002', 'c2000000-0000-4000-8000-000000000002',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, now() + interval '5 days');
insert into products (id, name, image_path, price, points_cost, deleted_at) values
  ('a1000000-0000-4000-8000-000000000001', 'Lavagem simples', 'lavagem.png', 40, 80, null),
  ('a3000000-0000-4000-8000-000000000003', 'Boné antigo', 'bone.png', 30, 50, now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

create temporary table published on commit drop as
select publish_presence('[
  {"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 2},
  {"discount_id": "d1000000-0000-4000-8000-000000000001"}
]'::jsonb) as presence;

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

select results_eq(
  $$select items from redemption_presences$$,
  $$values ('[
    {"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 2},
    {"discount_id": "d1000000-0000-4000-8000-000000000001"}
  ]'::jsonb)$$,
  'the presence keeps the order that the customer built in the store (HU37 criterion 4)'
);

set local role authenticated;

select throws_ok(
  $$select publish_presence('[]')$$,
  '22023',
  'the order has no item',
  'the customer becomes visible only with an order'
);

select throws_ok(
  $$select publish_presence('[{"product_id": "a3000000-0000-4000-8000-000000000003", "quantity": 1}]')$$,
  '22023',
  'an item of the order is not available',
  'a deleted product does not enter the order'
);

select throws_ok(
  $$select publish_presence('[{"discount_id": "d2000000-0000-4000-8000-000000000002"}]')$$,
  '22023',
  'an item of the order is not available',
  'the discount of another customer does not enter the order (RN32)'
);

reset role;

set local role authenticated;
select publish_presence('[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1}]');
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
  publish_presence('[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1}]') ->> 'name',
  'Cerrado Log',
  'a company appears by the trade name (RN23)'
);

select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select is(
  publish_presence('[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1}]') ->> 'name',
  'Posto Exemplo Ltda.',
  'a company without a trade name appears by the legal name (RN23)'
);

select set_config('request.jwt.claims', '{"sub": "c4000000-0000-4000-8000-000000000004"}', true);

select throws_ok(
  $$select publish_presence('[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1}]')$$,
  '42501',
  'only a customer becomes visible for the redemption',
  'an operator does not become visible for the redemption'
);

reset role;

select is(
  has_table_privilege('authenticated', 'redemption_presences', 'insert, update, delete'),
  false,
  'a user only changes the presences through the functions of the redemption (HU38)'
);

select is(
  has_function_privilege('anon', 'publish_presence(jsonb)', 'execute'),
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
