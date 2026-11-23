begin;
select plan(4);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('a1000000-0000-4000-8000-000000000001'),
  ('a2000000-0000-4000-8000-000000000002'),
  ('a3000000-0000-4000-8000-000000000003'),
  ('a4000000-0000-4000-8000-000000000004');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '52998224725', 2::smallint);
select create_operator('a2000000-0000-4000-8000-000000000002', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('a3000000-0000-4000-8000-000000000003', 'carlos.m', 'Carlos Mendes',
  '39053344705', 3::smallint);
select create_operator('a4000000-0000-4000-8000-000000000004', 'bruna.s', 'Bruna Silva',
  '87748248800', 3::smallint);
update users set active = false
  where identifier in ('carlos.m', 'bruna.s');
insert into redemptions (customer_id, operator_id, status, total_points, completed_at) values
  ('c1000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000002', 2, 80,
    '2026-11-03 13:00-03'),
  ('c1000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000002', 2, 30,
    '2026-11-30 23:30-03'),
  ('c1000000-0000-4000-8000-000000000001', 'a3000000-0000-4000-8000-000000000003', 2, 20,
    '2026-11-10 10:00-03'),
  ('c1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001', 2, 20,
    '2026-12-01 00:10-03'),
  ('c1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001', 4, 20,
    null);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select results_eq(
  $$select name, username, redemptions from redemptions_by_operator('2026-11-01', '2026-11-30')$$,
  $$values ('João Pereira'::text, 'joao.frentista'::text, 2),
           ('Carlos Mendes', 'carlos.m', 1),
           ('Ana Lima', 'ana.lima', 0)$$,
  'each operator appears with the completed redemptions of the period, in the day of '
    || 'Brasília, and the inactive ones only when they redeemed (HU35 criterion 1)'
);
select results_eq(
  $$select redemptions from redemptions_by_operator('2026-12-01', '2026-12-01')
      where username = 'ana.lima'$$,
  $$values (1)$$,
  'the last day of the period counts until the end of the day'
);

select set_config('request.jwt.claims', '{"sub": "a2000000-0000-4000-8000-000000000002"}', true);

select throws_ok(
  $$select * from redemptions_by_operator('2026-11-01', '2026-11-30')$$,
  '42501',
  'only an active administrator manages the operators',
  'an attendant does not see the redemptions of the team'
);

select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select throws_ok(
  $$select * from redemptions_by_operator('2026-11-30', '2026-11-01')$$,
  '22023',
  'the period ends before it starts',
  'a period that ends before it starts is refused'
);

select * from finish();
rollback;
