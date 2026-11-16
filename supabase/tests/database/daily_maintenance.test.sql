begin;
select plan(10);

insert into auth.users (id) values
  ('a1000000-0000-4000-8000-000000000001'),
  ('a2000000-0000-4000-8000-000000000002');
insert into users (id, identifier, role) values
  ('a2000000-0000-4000-8000-000000000002', 'gestor', 2);
select create_customer('a1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);
insert into discount_types (id, fuel_id, amount, milestone_liters, validity_days, non_cumulative)
values ('e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
  20, 200, 30, false);
insert into discounts (id, wallet_id, discount_type_id, fuel_id, amount, earned_at,
  valid_until, used_at)
values
  ('d1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, now() - interval '31 days', now() - interval '1 day', null),
  ('d2000000-0000-4000-8000-000000000002', 'a1000000-0000-4000-8000-000000000001',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, now() - interval '40 days', now() - interval '10 days', now() - interval '12 days'),
  ('d3000000-0000-4000-8000-000000000003', 'a1000000-0000-4000-8000-000000000001',
    'e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001',
    20, now(), now() + interval '30 days', null);
insert into sales_imports (id, admin_id, file_name, period_start, period_end,
  eligible_count, uncredited_count, ignored_count)
values ('b1000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000002',
  'vendas.csv', now() - interval '6 years', now(), 0, 3, 0);
insert into refuelings (sale_number, sales_import_id, sold_at, document, fuel_id, liters,
  amount, unit_price, user_id)
values
  ('2001', 'b1000000-0000-4000-8000-000000000001', now() - interval '5 years 1 day',
    '11144477735', 'f1000000-0000-4000-8000-000000000001', 10, 62.90, 6.29, null),
  ('2002', 'b1000000-0000-4000-8000-000000000001', now() - interval '4 years',
    '11144477735', 'f1000000-0000-4000-8000-000000000001', 10, 62.90, 6.29, null),
  ('2003', 'b1000000-0000-4000-8000-000000000001', now() - interval '5 years 1 day',
    '52998224725', 'f1000000-0000-4000-8000-000000000001', 10, 62.90, 6.29,
    'a1000000-0000-4000-8000-000000000001');

select lives_ok($$select expire_discounts()$$, 'the expiration runs');

select results_eq(
  $$select id, expired_at = now() from discounts where expired_at is not null$$,
  $$values ('d1000000-0000-4000-8000-000000000001'::uuid, true)$$,
  'only the discount that expired without use is marked as expired (criterion 1, RN31)'
);

select results_eq(
  $$select type, description, discount_id, occurred_at = now() - interval '1 day'
    from wallet_transactions where wallet_id = 'a1000000-0000-4000-8000-000000000001'$$,
  $$values (3::smallint, 'R$ 20,00 de Gasolina comum'::text,
    'd1000000-0000-4000-8000-000000000001'::uuid, true)$$,
  'the expired discount enters the history at the moment it expired (criterion 1, RN37)'
);

select expire_discounts();

select results_eq(
  $$select count(*) from wallet_transactions where type = 3$$,
  $$values (1::bigint)$$,
  'a discount already expired does not expire again'
);

select lives_ok($$select purge_unlinked_refuelings()$$, 'the purge runs');

select results_eq(
  $$select sale_number from refuelings order by sale_number$$,
  $$values ('2002'::text), ('2003')$$,
  'only the refuelings without an account sold more than 5 years ago are deleted '
    || '(criterion 2, RN57)'
);

select results_eq(
  $$select schedule, command from cron.job where jobname = 'daily-maintenance'$$,
  $$values ('0 3 * * *'::text,
    'select public.expire_discounts(); select public.purge_unlinked_refuelings()'::text)$$,
  'the maintenance runs every day at 0h of Brasília'
);

select is(
  has_function_privilege('authenticated', 'expire_discounts()', 'execute'),
  false,
  'a user does not expire the discounts'
);

select is(
  has_function_privilege('authenticated', 'purge_unlinked_refuelings()', 'execute'),
  false,
  'a user does not purge the refuelings'
);

select is(
  has_function_privilege('anon', 'purge_unlinked_refuelings()', 'execute'),
  false,
  'an anonymous request does not purge the refuelings'
);

select * from finish();
rollback;
