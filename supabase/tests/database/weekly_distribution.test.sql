begin;
select plan(12);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('c2000000-0000-4000-8000-000000000002'),
  ('c3000000-0000-4000-8000-000000000003');
insert into users (id, identifier, role) values
  ('c3000000-0000-4000-8000-000000000003', 'gestor', 2);
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('c2000000-0000-4000-8000-000000000002', '11144477735', 'João',
  'Lima', '62977776666', 'joao@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
update users set created_at = '2026-10-01 00:00-03' where role = 4;
update users set active = false where id = 'c2000000-0000-4000-8000-000000000002';
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 2);
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f2000000-0000-4000-8000-000000000002', 'Etanol', 4.39, 3);
insert into points_rules (fuel_id, points_per_liter, effective_from) values
  ('f1000000-0000-4000-8000-000000000001', 1, '2026-09-01 00:00-03'),
  ('f1000000-0000-4000-8000-000000000001', 2, '2026-10-10 00:00-03'),
  ('f2000000-0000-4000-8000-000000000002', 3, '2026-11-01 00:00-03');

select import_sales('c3000000-0000-4000-8000-000000000003', 'vendas.csv', '[
  {"sale_number": "1001", "sold_at": "2026-10-06T12:20:00-03:00", "document": "52998224725",
   "fuel": "Gasolina comum", "liters": "38.20", "amount": "240.28", "unit_price": null},
  {"sale_number": "1002", "sold_at": "2026-09-28T08:00:00-03:00", "document": "52998224725",
   "fuel": "Gasolina comum", "liters": "10", "amount": "62.90", "unit_price": null},
  {"sale_number": "1003", "sold_at": "2026-10-12T09:00:00-03:00", "document": "52998224725",
   "fuel": "Gasolina comum", "liters": "1050.50", "amount": "6607.65", "unit_price": null},
  {"sale_number": "1004", "sold_at": "2026-10-08T10:00:00-03:00", "document": "11144477735",
   "fuel": "Gasolina comum", "liters": "20", "amount": "125.80", "unit_price": null},
  {"sale_number": "1005", "sold_at": "2026-10-09T10:00:00-03:00", "document": "39053344705",
   "fuel": "Gasolina comum", "liters": "30", "amount": "188.70", "unit_price": null},
  {"sale_number": "1006", "sold_at": "2026-10-10T10:00:00-03:00", "document": "52998224725",
   "fuel": "Etanol", "liters": "10", "amount": "43.90", "unit_price": null}
]'::jsonb);

select lives_ok($$select run_weekly_distribution()$$, 'the weekly distribution runs');

select results_eq(
  $$select sale_number, points, credited_at = now() from refuelings
    where credited_at is not null and fuel_id = 'f1000000-0000-4000-8000-000000000001'
    order by sale_number$$,
  $$values ('1001'::text, 38.20::numeric(12,2), true), ('1003', 2101.00, true)$$,
  'each eligible sale is credited with the rule of its own date (criteria 1 and 2, RN27)'
);

select results_eq(
  $$select points from refuelings where sale_number = '1006'$$,
  $$values (30.00::numeric(12,2))$$,
  'a sale older than the first rule of its fuel uses that first rule'
);

select results_eq(
  $$select count(*) from refuelings where credited_at is null$$,
  $$values (3::bigint)$$,
  'the sales before the account, of an inactive account or without account stay uncredited (RN48)'
);

select results_eq(
  $$select points from wallets where user_id = 'c1000000-0000-4000-8000-000000000001'$$,
  $$values (2169.20::numeric(12,2))$$,
  'the points are added to the wallet'
);

select results_eq(
  $$select fuel_id, liters from wallet_fuel_volumes
    where wallet_id = 'c1000000-0000-4000-8000-000000000001' order by liters desc$$,
  $$values ('f1000000-0000-4000-8000-000000000001'::uuid, 1088.70::numeric(12,2)),
           ('f2000000-0000-4000-8000-000000000002', 10.00)$$,
  'the liters are added to the fuel of the wallet (RN28)'
);

select results_eq(
  $$select type, points, liters, description, occurred_at, refueling_sale_number
    from wallet_transactions where refueling_sale_number <> '1006' order by occurred_at$$,
  $$values
    (1::smallint, 38.20::numeric(12,2), 38.20::numeric(12,2), 'Gasolina comum, 38,20 L'::text,
     '2026-10-06 12:20-03'::timestamptz, '1001'::text),
    (1::smallint, 2101.00, 1050.50, 'Gasolina comum, 1.050,50 L', '2026-10-12 09:00-03', '1003')$$,
  'each credit enters the history at the date and the hour of the sale (RN37)'
);

select lives_ok($$select run_weekly_distribution()$$, 'the distribution runs again');

select results_eq(
  $$select (select points from wallets where user_id = 'c1000000-0000-4000-8000-000000000001'),
           (select count(*) from wallet_transactions)$$,
  $$values (2169.20::numeric(12,2), 3::bigint)$$,
  'a credited sale is not credited again (criterion 3)'
);

select results_eq(
  $$select schedule, command from cron.job where jobname = 'weekly-distribution'$$,
  $$values ('0 12 * * 1'::text, 'select public.run_weekly_distribution()'::text)$$,
  'the distribution runs every Monday at 9h of Brasília (RN50)'
);

select is(
  has_function_privilege('authenticated', 'run_weekly_distribution()', 'execute'),
  false,
  'a user cannot run the distribution'
);

select is(
  has_function_privilege('anon', 'run_weekly_distribution()', 'execute'),
  false,
  'an anonymous request cannot run the distribution'
);

select * from finish();
rollback;
