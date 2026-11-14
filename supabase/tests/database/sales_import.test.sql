begin;
select plan(14);

select has_table('public', 'sales_imports', 'sales_imports exists, for each imported spreadsheet');
select has_table('public', 'refuelings', 'refuelings exists, for each imported sale (RN46)');

select is(
  (select bool_and(relrowsecurity) from pg_class
   where oid in ('public.sales_imports'::regclass, 'public.refuelings'::regclass)),
  true,
  'row level security is enabled on the sales tables (RNF09)'
);

insert into auth.users (id) values
  ('a1000000-0000-4000-8000-000000000001'),
  ('a2000000-0000-4000-8000-000000000002'),
  ('a3000000-0000-4000-8000-000000000003'),
  ('a4000000-0000-4000-8000-000000000004');
insert into users (id, identifier, role) values
  ('a1000000-0000-4000-8000-000000000001', 'gestor', 2);
select create_customer('a2000000-0000-4000-8000-000000000002', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_company_customer('a3000000-0000-4000-8000-000000000003', '12ABC34501DE35',
  'Transportes Cerrado Ltda.', null, 'Ativa', '62988887777', 'frota@example.com',
  '74000000', 'Rua 1', 'Centro', 'Goiânia', 'GO', '1.0', false);
select create_customer('a4000000-0000-4000-8000-000000000004', '11144477735', 'João',
  'Lima', '62977776666', 'joao@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
update users set created_at = '2026-10-01 00:00-03' where role = 4;
update users set active = false where id = 'a4000000-0000-4000-8000-000000000004';
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);

select lives_ok(
  $$select import_sales('a1000000-0000-4000-8000-000000000001', 'vendas-outubro.xlsx', '[
    {"sale_number": "1001", "sold_at": "2026-10-06T12:20:00-03:00", "document": "52998224725",
     "fuel": "gasolina comum", "liters": "38.20", "amount": "240.28", "unit_price": "6.29"},
    {"sale_number": "1002", "sold_at": "2026-09-28T08:00:00-03:00", "document": "52998224725",
     "fuel": "Gasolina comum", "liters": "10", "amount": "62.90", "unit_price": null},
    {"sale_number": "1003", "sold_at": "2026-10-07T10:00:00-03:00", "document": "12ABC34501DE35",
     "fuel": "Gasolina comum", "liters": "50", "amount": "314.50", "unit_price": null},
    {"sale_number": "1004", "sold_at": "2026-10-08T10:00:00-03:00", "document": "11144477735",
     "fuel": "Gasolina comum", "liters": "20", "amount": "125.80", "unit_price": null},
    {"sale_number": "1005", "sold_at": "2026-10-09T10:00:00-03:00", "document": "39053344705",
     "fuel": "Gasolina comum", "liters": "30", "amount": "188.70", "unit_price": null},
    {"sale_number": "1006", "sold_at": "2026-10-11T22:00:00-03:00", "document": null,
     "fuel": "Gasolina comum", "liters": "15", "amount": "94.35", "unit_price": null}
  ]'::jsonb)$$,
  'import_sales registers the spreadsheet'
);

select results_eq(
  $$select file_name, period_start, period_end, eligible_count, uncredited_count, ignored_count,
           admin_id
    from sales_imports$$,
  $$values ('vendas-outubro.xlsx'::text, '2026-09-28 08:00-03'::timestamptz,
            '2026-10-11 22:00-03'::timestamptz, 2, 3, 1,
            'a1000000-0000-4000-8000-000000000001'::uuid)$$,
  'the summary keeps the period and the counts (criterion 1, RF44)'
);

select results_eq(
  $$select sale_number, document, user_id, unit_price, points, credited_at
    from refuelings order by sale_number$$,
  $$values
    ('1001'::text, '52998224725'::varchar(14), 'a2000000-0000-4000-8000-000000000002'::uuid,
     6.29::numeric(12,2), null::numeric(12,2), null::timestamptz),
    ('1002', '52998224725', 'a2000000-0000-4000-8000-000000000002'::uuid, 6.29, null, null),
    ('1003', '12ABC34501DE35', 'a3000000-0000-4000-8000-000000000003'::uuid, 6.29, null, null),
    ('1004', '11144477735', 'a4000000-0000-4000-8000-000000000004'::uuid, 6.29, null, null),
    ('1005', '39053344705', null::uuid, 6.29, null, null)$$,
  'every sale with a document is registered and linked to its account (RN46, RN52)'
);

select is(
  (select fuel_id from refuelings where sale_number = '1001'),
  'f1000000-0000-4000-8000-000000000001'::uuid,
  'the fuel is found by its name, in any case'
);

select lives_ok(
  $$select import_sales('a1000000-0000-4000-8000-000000000001', 'vendas-novas.csv', '[
    {"sale_number": "1001", "sold_at": "2026-10-06T12:20:00-03:00", "document": "52998224725",
     "fuel": "Gasolina comum", "liters": "99", "amount": "622.71", "unit_price": null},
    {"sale_number": "2001", "sold_at": "2026-10-12T09:00:00-03:00", "document": "52998224725",
     "fuel": "Gasolina comum", "liters": "12.5", "amount": "80", "unit_price": null}
  ]'::jsonb)$$,
  'a second spreadsheet is imported'
);

select results_eq(
  $$select eligible_count, uncredited_count, ignored_count from sales_imports
    where file_name = 'vendas-novas.csv'$$,
  $$values (1, 0, 1)$$,
  'a sale already registered is ignored (criterion 2, RN47)'
);

select results_eq(
  $$select liters, unit_price from refuelings where sale_number in ('1001', '2001')
    order by sale_number$$,
  $$values (38.20::numeric(12,2), 6.29::numeric(12,2)), (12.50, 6.40)$$,
  'the first registration stays and the price is the amount divided by the liters (criterion 4)'
);

select throws_ok(
  $$select import_sales('a1000000-0000-4000-8000-000000000001', 'vazia.csv', '[]'::jsonb)$$,
  '22023',
  'the spreadsheet has no sale',
  'an empty spreadsheet is refused'
);

select is(
  has_function_privilege('authenticated', 'import_sales(uuid, text, jsonb)', 'execute'),
  false,
  'only the server can call import_sales'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select is((select count(*) from sales_imports), 2::bigint, 'an administrator reads the imports');

select set_config('request.jwt.claims', '{"sub": "a2000000-0000-4000-8000-000000000002"}', true);

select is((select count(*) from sales_imports), 0::bigint, 'a customer does not read the imports');

select * from finish();
rollback;
