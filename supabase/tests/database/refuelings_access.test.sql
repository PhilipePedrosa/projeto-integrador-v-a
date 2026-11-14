begin;
select plan(3);

insert into auth.users (id) values
  ('e1000000-0000-4000-8000-000000000001'),
  ('e2000000-0000-4000-8000-000000000002'),
  ('e3000000-0000-4000-8000-000000000003');
insert into users (id, identifier, role) values
  ('e3000000-0000-4000-8000-000000000003', 'gestor', 2);
select create_customer('e1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('e2000000-0000-4000-8000-000000000002', '11144477735', 'João',
  'Lima', '62977776666', 'joao@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
update users set created_at = '2026-10-01 00:00-03' where role = 4;
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);
insert into points_rules (fuel_id, points_per_liter, effective_from) values
  ('f1000000-0000-4000-8000-000000000001', 1, '2026-09-01 00:00-03');
select import_sales('e3000000-0000-4000-8000-000000000003', 'vendas.csv', '[
  {"sale_number": "1001", "sold_at": "2026-10-06T12:20:00-03:00", "document": "52998224725",
   "fuel": "Gasolina comum", "liters": "38.20", "amount": "240.28", "unit_price": null},
  {"sale_number": "1002", "sold_at": "2026-09-28T08:00:00-03:00", "document": "52998224725",
   "fuel": "Gasolina comum", "liters": "10", "amount": "62.90", "unit_price": null},
  {"sale_number": "1003", "sold_at": "2026-10-07T08:00:00-03:00", "document": "11144477735",
   "fuel": "Gasolina comum", "liters": "10", "amount": "62.90", "unit_price": null}
]'::jsonb);
select run_weekly_distribution();

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "e1000000-0000-4000-8000-000000000001"}', true);

select results_eq(
  $$select sale_number, points from refuelings$$,
  $$values ('1001'::text, 38.20::numeric(12,2))$$,
  'a customer reads only the own credited refuelings (RF18)'
);

select throws_ok(
  $$update refuelings set points = 1000$$,
  '42501',
  null,
  'a customer cannot change a refueling'
);

select set_config('request.jwt.claims', '{"sub": "e3000000-0000-4000-8000-000000000003"}', true);

select is((select count(*) from refuelings), 0::bigint, 'the refuelings are not read by the app outside the wallet');

select * from finish();
rollback;
