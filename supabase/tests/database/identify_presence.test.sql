begin;
select plan(6);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('c2000000-0000-4000-8000-000000000002'),
  ('c3000000-0000-4000-8000-000000000003');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('c2000000-0000-4000-8000-000000000002', '87748248800', 'Ricardo',
  'Alves', '62977776666', 'ricardo@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
select create_operator('c3000000-0000-4000-8000-000000000003', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);
insert into discount_types (id, fuel_id, amount, milestone_liters, validity_days, non_cumulative)
values ('e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
  20, 200, 30, false);
insert into discounts (id, wallet_id, discount_type_id, fuel_id, amount, valid_until, used_at)
values
  ('d1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, '2026-11-15 23:59-03', null),
  ('d2000000-0000-4000-8000-000000000002', 'c1000000-0000-4000-8000-000000000001',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, now() - interval '1 day', null),
  ('d3000000-0000-4000-8000-000000000003', 'c1000000-0000-4000-8000-000000000001',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, now() + interval '9 days', now() - interval '1 day');
update discounts set valid_until = now() + interval '5 days'
  where id = 'd1000000-0000-4000-8000-000000000001';
insert into redemption_presences (token, customer_id, expires_at) values
  ('aaaaaaaaaaaaaaaaaaaaaaaa', 'c1000000-0000-4000-8000-000000000001', now() + interval '5 minutes'),
  ('bbbbbbbbbbbbbbbbbbbbbbbb', 'c2000000-0000-4000-8000-000000000002', now() - interval '1 minute');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select is(
  identify_presence('aaaaaaaaaaaaaaaaaaaaaaaa') ->> 'name',
  'Maria S.',
  'the operator sees the customer in the screen of the redemption by the abbreviated name '
    || '(HU30 criterion 1, RN23)'
);

select results_eq(
  $$select (item ->> 'id')::uuid, (item ->> 'amount')::numeric, item ->> 'fuel'
    from jsonb_array_elements(identify_presence('aaaaaaaaaaaaaaaaaaaaaaaa') -> 'discounts') item$$,
  $$values ('d1000000-0000-4000-8000-000000000001'::uuid, 20::numeric, 'Gasolina comum'::text)$$,
  'only the discounts not used and not expired come with the customer (T30)'
);

select is(
  identify_presence('bbbbbbbbbbbbbbbbbbbbbbbb'),
  null,
  'an expired identifier no longer identifies the customer'
);

select is(
  identify_presence('cccccccccccccccccccccccc'),
  null,
  'an unknown identifier identifies nobody'
);

select set_config('request.jwt.claims', '{"sub": "c2000000-0000-4000-8000-000000000002"}', true);

select throws_ok(
  $$select identify_presence('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  '42501',
  'only an active operator identifies a customer',
  'a customer does not identify another customer'
);

reset role;

select is(
  has_function_privilege('anon', 'identify_presence(text)', 'execute'),
  false,
  'an anonymous request does not identify a customer'
);

select * from finish();
rollback;
