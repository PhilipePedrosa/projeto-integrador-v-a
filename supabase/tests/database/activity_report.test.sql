begin;
select plan(4);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('a1000000-0000-4000-8000-000000000001'),
  ('a2000000-0000-4000-8000-000000000002');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '11144477735', 2::smallint);
select create_operator('a2000000-0000-4000-8000-000000000002', 'joao.frentista', 'João Pereira',
  '39053344705', 3::smallint);
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1);
insert into products (id, name, image_path, price, points_cost) values
  ('b1000000-0000-4000-8000-000000000001', 'Lavagem simples', 'lavagem.png', 40, 80);
insert into sales_imports (id, admin_id, file_name, period_start, period_end,
  eligible_count, uncredited_count, ignored_count)
values ('e1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001',
  'vendas.csv', '2026-11-01', '2026-11-30', 2, 1, 0);
insert into refuelings (sale_number, sales_import_id, sold_at, document, fuel_id, liters,
  amount, unit_price, user_id, points, credited_at)
values
  ('3001', 'e1000000-0000-4000-8000-000000000001', '2026-11-03 08:15-03', '52998224725',
    'f1000000-0000-4000-8000-000000000001', 38.2, 240.28, 6.29,
    'c1000000-0000-4000-8000-000000000001', 38.2, '2026-11-09 09:00-03'),
  ('3002', 'e1000000-0000-4000-8000-000000000001', '2026-11-04 10:00-03', '87748248800',
    'f1000000-0000-4000-8000-000000000001', 20, 125.80, 6.29, null, null, null),
  ('3003', 'e1000000-0000-4000-8000-000000000001', '2026-10-31 23:50-03', '52998224725',
    'f1000000-0000-4000-8000-000000000001', 10, 62.90, 6.29,
    'c1000000-0000-4000-8000-000000000001', 10, '2026-11-02 09:00-03');
insert into redemptions (id, customer_id, operator_id, status, total_points, completed_at) values
  ('d1000000-0000-4000-8000-000000000001', 'c1000000-0000-4000-8000-000000000001',
    'a2000000-0000-4000-8000-000000000002', 2, 160, '2026-11-20 14:32-03'),
  ('d2000000-0000-4000-8000-000000000002', null,
    'a1000000-0000-4000-8000-000000000001', 2, 20, '2026-11-21 09:10-03'),
  ('d3000000-0000-4000-8000-000000000003', 'c1000000-0000-4000-8000-000000000001',
    'a1000000-0000-4000-8000-000000000001', 4, 80, null);
insert into redemption_items (redemption_id, product_id, description, quantity, points) values
  ('d1000000-0000-4000-8000-000000000001', 'b1000000-0000-4000-8000-000000000001',
    'Lavagem simples', 2, 80),
  ('d2000000-0000-4000-8000-000000000002', 'b1000000-0000-4000-8000-000000000001',
    'Café expresso', 1, 20);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select results_eq(
  $$select kind, customer, operator, items, fuel, liters, points
      from activity_report('2026-11-01', '2026-11-30')$$,
  $$values
    ('Abastecimento'::text, 'Maria Souza'::text, null::text, null::text,
      'Gasolina comum'::text, 38.20::numeric, 38.20::numeric),
    ('Resgate', 'Maria Souza', 'João Pereira', '2× Lavagem simples', null, null, 160),
    ('Resgate', 'Cliente excluído', 'Ana Lima', 'Café expresso', null, null, 20)$$,
  'each line has the type, the customer and, as the case, the operator and the items '
    || 'or the fuel and the liters (HU36 criterion 2)'
);
select results_eq(
  $$select occurred_at from activity_report('2026-11-01', '2026-11-30') limit 1$$,
  $$values ('2026-11-03 08:15-03'::timestamptz)$$,
  'each line has the date and the hour of the movement'
);

select set_config('request.jwt.claims', '{"sub": "a2000000-0000-4000-8000-000000000002"}', true);

select throws_ok(
  $$select * from activity_report('2026-11-01', '2026-11-30')$$,
  '42501',
  'only an active administrator manages the operators',
  'an attendant does not generate the report'
);

select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select throws_ok(
  $$select * from activity_report('2026-11-30', '2026-11-01')$$,
  '22023',
  'the period ends before it starts',
  'a period that ends before it starts is refused'
);

select * from finish();
rollback;
