begin;
select plan(17);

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
update wallets set points = 248.50 where user_id = 'c1000000-0000-4000-8000-000000000001';
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);
insert into discount_types (id, fuel_id, amount, milestone_liters, validity_days, non_cumulative)
values ('e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
  20, 200, 30, false);
insert into discounts (id, wallet_id, discount_type_id, fuel_id, amount, valid_until)
values ('d1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
  'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
  20, now() + interval '5 days');
insert into products (id, name, image_path, price, points_cost) values
  ('a1000000-0000-4000-8000-000000000001', 'Lavagem simples', 'lavagem.png', 40, 80),
  ('a2000000-0000-4000-8000-000000000002', 'Café expresso', 'cafe.png', 8, 20);
insert into redemption_presences (token, customer_id, expires_at, items, operator_id,
  acknowledged_at) values
  ('aaaaaaaaaaaaaaaaaaaaaaaa', 'c1000000-0000-4000-8000-000000000001', now() + interval '5 minutes',
    '[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1},
      {"discount_id": "d1000000-0000-4000-8000-000000000001"}]', 'c3000000-0000-4000-8000-000000000003', now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);
create temporary table requested (name text, id uuid) on commit drop;
insert into requested values ('first', request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa'));
reset role;
update redemption_presences
set items = '[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 3}]';
set local role authenticated;
insert into requested values ('second', request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa'));
reset role;
update redemption_presences
set items = '[{"product_id": "a2000000-0000-4000-8000-000000000002", "quantity": 1}]';
set local role authenticated;
insert into requested values ('third', request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa'));

select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select results_eq(
  $$select operator, total::numeric, balance::numeric, jsonb_array_length(items)
    from (select redemption_request((select id from requested where name = 'first')) request) r,
      jsonb_to_record(request) as x(operator text, total text, balance text, items jsonb)$$,
  $$values ('João P.'::text, 80::numeric, 248.50::numeric, 2)$$,
  'the customer sees who asked, the items, the total and the balance (T22)'
);

create temporary table confirmed on commit drop as
select confirm_redemption((select id from requested where name = 'first')) as receipt;

select results_eq(
  $$select receipt ->> 'status', receipt ->> 'customer', receipt ->> 'operator',
      (receipt ->> 'total')::numeric, jsonb_array_length(receipt -> 'items'),
      (receipt ->> 'number')::bigint > 0
    from confirmed$$,
  $$values ('completed'::text, 'Maria S.'::text, 'João P.'::text, 80::numeric, 2, true)$$,
  'the confirmed redemption gives the receipt with the number, the customer, the '
    || 'operator, the items and the total (HU32 criterion 1, RF31)'
);

reset role;

select results_eq(
  $$select points from wallets where user_id = 'c1000000-0000-4000-8000-000000000001'$$,
  $$values (168.50::numeric(12,2))$$,
  'the points are debited (HU32 criterion 1)'
);

select isnt(
  (select used_at from discounts where id = 'd1000000-0000-4000-8000-000000000001'),
  null,
  'the discount is used (HU32 criterion 1)'
);

select results_eq(
  $$select type, points, description, redemption_id from wallet_transactions
    where wallet_id = 'c1000000-0000-4000-8000-000000000001'$$,
  $$select 4::smallint, -80.00::numeric(12,2),
    'Lavagem simples, Desconto de R$ 20,00, gasolina comum'::text,
    (select id from requested where name = 'first')$$,
  'the redemption enters the history of the customer (RN37, RN39)'
);

select results_eq(
  $$select status, completed_at is not null from redemptions
    where id = (select id from requested where name = 'first')$$,
  $$values (2::smallint, true)$$,
  'the redemption is completed'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select is(
  confirm_redemption((select id from requested where name = 'second')) ->> 'reason',
  'insufficient_points',
  'without enough points the redemption is not completed (HU32 criterion 2, RN41)'
);

reset role;

select results_eq(
  $$select (select points from wallets where user_id = 'c1000000-0000-4000-8000-000000000001'),
      (select status from redemptions where id = (select id from requested where name = 'second'))$$,
  $$values (168.50::numeric(12,2), 3::smallint)$$,
  'nothing is debited, and the redemption keeps the reason (HU32 criterion 2)'
);

update discounts set used_at = null, valid_until = now() - interval '1 minute'
  where id = 'd1000000-0000-4000-8000-000000000001';
insert into redemptions (id, customer_id, operator_id, total_points) values
  ('b1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
    'c3000000-0000-4000-8000-000000000003', 0);
insert into redemption_items (redemption_id, discount_id, description, quantity, points) values
  ('b1000000-0000-4000-8000-000000000001', 'd1000000-0000-4000-8000-000000000001',
    'Desconto de R$ 20,00, gasolina comum', 1, 0);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select is(
  confirm_redemption('b1000000-0000-4000-8000-000000000001') ->> 'reason',
  'expired_discount',
  'an expired discount stops the redemption (HU32 criterion 2, RN41)'
);

select lives_ok(
  $$select refuse_redemption((select id from requested where name = 'third'))$$,
  'the customer refuses the redemption'
);

reset role;

select results_eq(
  $$select status, reason from redemptions where id = (select id from requested where name = 'third')$$,
  $$values (4::smallint, 'refused'::text)$$,
  'the refusal reaches the server with the reason (HU32 criterion 3)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c2000000-0000-4000-8000-000000000002"}', true);

select throws_ok(
  $$select confirm_redemption((select id from requested where name = 'first'))$$,
  'P0002',
  'the redemption is not waiting for this customer',
  'another customer does not confirm the redemption'
);

select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select results_eq(
  $$select redemption_receipt((select id from requested where name = 'first')) ->> 'number'$$,
  $$select (select confirmed.receipt ->> 'number' from confirmed)$$,
  'the operator reads the same receipt (HU32 criterion 1)'
);

select results_eq(
  $$select customer, total, items from my_redemptions_today()$$,
  $$values ('Maria S.'::text, 80.00::numeric(12,2),
    'Lavagem simples, Desconto de R$ 20,00, gasolina comum'::text)$$,
  'the operator sees the own redemptions of the day (T26, RN39)'
);

reset role;

select throws_ok(
  $$update wallets set points = -1 where user_id = 'c1000000-0000-4000-8000-000000000001'$$,
  '23514',
  null,
  'the balance never becomes negative (HU32 criterion 4, RN35)'
);

select ok(
  position('for update' in pg_get_functiondef('confirm_redemption(uuid)'::regprocedure)) > 0,
  'the confirmation locks the wallet until the end, so two confirmations at the same '
    || 'time run one after the other (HU32 criterion 4)'
);

select is(
  has_function_privilege('anon', 'confirm_redemption(uuid)', 'execute'),
  false,
  'an anonymous request does not confirm a redemption'
);

select * from finish();
rollback;
