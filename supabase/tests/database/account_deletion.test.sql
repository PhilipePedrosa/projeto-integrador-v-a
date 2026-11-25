begin;
select plan(9);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('c3000000-0000-4000-8000-000000000003'),
  ('a2000000-0000-4000-8000-000000000002');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', true);
select create_operator('c3000000-0000-4000-8000-000000000003', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('a2000000-0000-4000-8000-000000000002', 'ana.lima', 'Ana Lima',
  '39053344705', 2::smallint);
update wallets set points = 248.50 where user_id = 'c1000000-0000-4000-8000-000000000001';
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);
insert into wallet_fuel_volumes (wallet_id, fuel_id, liters) values
  ('c1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001', 291);
insert into discount_types (id, fuel_id, amount, milestone_liters, validity_days, non_cumulative)
values ('e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
  20, 200, 30, false);
insert into discounts (id, wallet_id, discount_type_id, fuel_id, amount, valid_until)
values ('d1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
  'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
  20, now() + interval '5 days');
insert into products (id, name, image_path, price, points_cost) values
  ('a1000000-0000-4000-8000-000000000001', 'Lavagem simples', 'lavagem.png', 40, 80);
insert into sales_imports (id, admin_id, file_name, period_start, period_end,
  eligible_count, uncredited_count, ignored_count)
values ('b1000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000002',
  'vendas.csv', now() - interval '7 days', now(), 1, 0, 0);
insert into refuelings (sale_number, sales_import_id, sold_at, document, fuel_id, liters,
  amount, unit_price, user_id)
values ('3001', 'b1000000-0000-4000-8000-000000000001', now() - interval '2 days',
  '52998224725', 'f1000000-0000-4000-8000-000000000001', 40, 251.60, 6.29,
  'c1000000-0000-4000-8000-000000000001');
insert into redemption_presences (token, customer_id, expires_at, items, operator_id,
  acknowledged_at) values
  ('aaaaaaaaaaaaaaaaaaaaaaaa', 'c1000000-0000-4000-8000-000000000001', now() + interval '5 minutes',
    '[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1},
      {"discount_id": "d1000000-0000-4000-8000-000000000001"}]', 'c3000000-0000-4000-8000-000000000003', now());

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);
create temporary table requested on commit drop as
select request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa') as id;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);
select confirm_redemption((select id from requested));
reset role;

select lives_ok(
  $$delete from auth.users where id = 'c1000000-0000-4000-8000-000000000001'$$,
  'the account of a customer with a completed redemption is deleted'
);

select is(
  (select count(*)::int from users where id = 'c1000000-0000-4000-8000-000000000001')
    + (select count(*)::int from profiles where user_id = 'c1000000-0000-4000-8000-000000000001')
    + (select count(*)::int from wallets where user_id = 'c1000000-0000-4000-8000-000000000001'),
  0,
  'the user, the profile and the wallet no longer exist (HU12 criterion 2, RN58)'
);
select is(
  (select count(*)::int from discounts where wallet_id = 'c1000000-0000-4000-8000-000000000001')
    + (select count(*)::int from wallet_transactions where wallet_id = 'c1000000-0000-4000-8000-000000000001')
    + (select count(*)::int from wallet_fuel_volumes where wallet_id = 'c1000000-0000-4000-8000-000000000001'),
  0,
  'the points, the liters and the discounts are gone with the wallet (RN58)'
);
select is(
  (select count(*)::int from marketing_consents where user_id = 'c1000000-0000-4000-8000-000000000001')
    + (select count(*)::int from terms_acceptances where user_id = 'c1000000-0000-4000-8000-000000000001'),
  0,
  'the consents and the acceptances of the terms are gone with the user'
);
select results_eq(
  $$select customer_id, status from redemptions$$,
  $$values (null::uuid, 2::smallint)$$,
  'the redemption stays, without the link to the person (RN58)'
);
select results_eq(
  $$select description from redemption_items order by description$$,
  $$values ('Desconto de R$ 20,00, gasolina comum'::text), ('Lavagem simples')$$,
  'the items of the redemption keep their description'
);
select is(
  (select user_id from refuelings where sale_number = '3001'),
  null,
  'the refuelings of the customer become refuelings without an account (RN58, RN57)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select results_eq(
  $$select customer from my_redemptions_today()$$,
  $$values ('Cliente excluído'::text)$$,
  'the redemption shows "Cliente excluído" (HU12 criterion 2)'
);

reset role;

insert into auth.users (id) values ('c2000000-0000-4000-8000-000000000002');
select create_customer('c2000000-0000-4000-8000-000000000002', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);

select results_eq(
  $$select points,
      (select count(*)::int from discounts where wallet_id = wallets.user_id),
      (select count(*)::int from wallet_transactions where wallet_id = wallets.user_id)
    from wallets where user_id = 'c2000000-0000-4000-8000-000000000002'$$,
  $$values (0::numeric, 0, 0)$$,
  'the new account of the same person starts with an empty wallet (HU12 criterion 3, RN59)'
);

select * from finish();
rollback;
