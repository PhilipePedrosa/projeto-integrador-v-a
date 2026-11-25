begin;
select plan(14);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('c2000000-0000-4000-8000-000000000002'),
  ('c3000000-0000-4000-8000-000000000003'),
  ('c4000000-0000-4000-8000-000000000004');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('c2000000-0000-4000-8000-000000000002', '87748248800', 'Ricardo',
  'Alves', '62977776666', 'ricardo@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
select create_operator('c3000000-0000-4000-8000-000000000003', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('c4000000-0000-4000-8000-000000000004', 'rafael.dias', 'Rafael Dias',
  '39053344705', 3::smallint);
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
  ('a2000000-0000-4000-8000-000000000002', 'Café expresso', 'cafe.png', 8, 20, null),
  ('a3000000-0000-4000-8000-000000000003', 'Boné antigo', 'bone.png', 30, 50, now());
insert into redemption_presences (token, customer_id, expires_at, items, operator_id,
  acknowledged_at) values
  ('aaaaaaaaaaaaaaaaaaaaaaaa', 'c1000000-0000-4000-8000-000000000001', now() + interval '5 minutes',
    '[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1},
      {"product_id": "a2000000-0000-4000-8000-000000000002", "quantity": 2},
      {"discount_id": "d1000000-0000-4000-8000-000000000001"}]', 'c4000000-0000-4000-8000-000000000004', now()),
  ('cccccccccccccccccccccccc', 'c2000000-0000-4000-8000-000000000002', now() + interval '5 minutes',
    '[{"product_id": "a3000000-0000-4000-8000-000000000003", "quantity": 1}]', 'c4000000-0000-4000-8000-000000000004', now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c4000000-0000-4000-8000-000000000004"}', true);

create temporary table requested on commit drop as
select request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa') as id;

select results_eq(
  $$select customer_id, operator_id, status, total_points from redemptions
    where id = (select id from requested)$$,
  $$values ('c1000000-0000-4000-8000-000000000001'::uuid,
    'c4000000-0000-4000-8000-000000000004'::uuid, 1::smallint, 120.00::numeric(12,2))$$,
  'the server records the pending redemption in the name of the operator who confirmed '
    || 'it (HU31 criterion 1, HU33 criterion 2)'
);

select results_eq(
  $$select description, quantity, points from redemption_items
    where redemption_id = (select id from requested) order by description$$,
  $$values
    ('Café expresso'::text, 2, 20.00::numeric(12,2)),
    ('Desconto de R$ 20,00, gasolina comum', 1, 0.00),
    ('Lavagem simples', 1, 80.00)$$,
  'the redemption gets the items of the order that the customer published, with the description, '
    || 'the quantity and the points of each unit (HU37 criterion 6, RF26)'
);

select is(
  (select number from redemptions where id = (select id from requested)) > 0,
  true,
  'the redemption gets a number for the receipt (RF31)'
);

select throws_ok(
  $$select request_redemption('bbbbbbbbbbbbbbbbbbbbbbbb')$$,
  'P0002',
  'the customer is no longer in the screen of the redemption',
  'a customer who left the screen does not receive the redemption'
);

select throws_ok(
  $$select request_redemption('cccccccccccccccccccccccc')$$,
  '22023',
  'an item of the redemption is not available',
  'a product deleted after the order is not redeemed'
);

select hasnt_function(
  'public', 'request_redemption', array['text', 'jsonb'],
  'the device of the operator does not send the items of the redemption (HU37 criterion 6, RN38)'
);

select function_returns(
  'public', 'request_redemption', array['text'], 'uuid',
  'the operator sends only the identifier of the customer in the screen of the redemption'
);

select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select results_eq(
  $$select count(*) from redemptions join redemption_items
      on redemption_items.redemption_id = redemptions.id$$,
  $$values (3::bigint)$$,
  'the customer reads the own redemption with the items (sd22)'
);

select throws_ok(
  $$select request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  '42501',
  'only an active operator requests a redemption',
  'a customer does not request a redemption'
);

select set_config('request.jwt.claims', '{"sub": "c2000000-0000-4000-8000-000000000002"}', true);

select is(
  (select count(*) from redemptions),
  0::bigint,
  'another customer does not read the redemption'
);

select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select lives_ok(
  $$select cancel_redemption((select id from requested))$$,
  'an operator cancels the pending redemption (HU31 criterion 3)'
);

select results_eq(
  $$select status, reason from redemptions where id = (select id from requested)$$,
  $$values (5::smallint, 'cancelled'::text)$$,
  'the cancelled redemption keeps the reason that both devices show (RF32)'
);

select throws_ok(
  $$select cancel_redemption((select id from requested))$$,
  '22023',
  'only a pending redemption is cancelled',
  'a redemption that is not pending is not cancelled'
);

reset role;

select ok(
  exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'redemptions'
  ),
  'the changes of the redemptions reach both devices by the Realtime (RNF21)'
);

select * from finish();
rollback;
