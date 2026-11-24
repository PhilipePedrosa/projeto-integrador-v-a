begin;
select plan(12);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('c2000000-0000-4000-8000-000000000002'),
  ('a1000000-0000-4000-8000-000000000001'),
  ('a2000000-0000-4000-8000-000000000002'),
  ('a3000000-0000-4000-8000-000000000003'),
  ('a4000000-0000-4000-8000-000000000004');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('c2000000-0000-4000-8000-000000000002', '87748248800', 'Ricardo',
  'Alves', '62977776666', 'ricardo@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '52998224725', 2::smallint);
select create_operator('a2000000-0000-4000-8000-000000000002', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('a3000000-0000-4000-8000-000000000003', 'joao.paulo', 'João Paiva',
  '39053344705', 3::smallint);
select create_operator('a4000000-0000-4000-8000-000000000004', 'carlos.m', 'Carlos Mendes',
  '87748248800', 3::smallint);
update users set active = false where identifier = 'carlos.m';
insert into redemptions (customer_id, operator_id, status, total_points, created_at, completed_at)
values
  ('c1000000-0000-4000-8000-000000000001', 'a2000000-0000-4000-8000-000000000002', 2, 80,
    now() - interval '2 hours', now() - interval '2 hours'),
  ('c2000000-0000-4000-8000-000000000002', 'a1000000-0000-4000-8000-000000000001', 2, 30,
    now() - interval '1 hour', now() - interval '1 hour'),
  ('c1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001', 1, 20,
    now(), null),
  ('c1000000-0000-4000-8000-000000000001', 'a1000000-0000-4000-8000-000000000001', 2, 50,
    now() - interval '2 days', now() - interval '2 days');
insert into redemption_presences (token, customer_id, expires_at, items) values
  ('aaaaaaaaaaaaaaaaaaaaaaaa', 'c1000000-0000-4000-8000-000000000001', now() + interval '5 minutes',
    '[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1}]');

select results_eq(
  $$select identifier, role, active from users where id = 'a0000000-0000-4000-8000-000000000009'$$,
  $$values ('#posto'::text, 5::smallint, true)$$,
  'the migration creates the technical account of the station (RN07)'
);
select ok(
  exists (select 1 from auth.users where id = 'a0000000-0000-4000-8000-000000000009'),
  'the technical account of the station has an access, without a known password'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a0000000-0000-4000-8000-000000000009"}', true);

select results_eq(
  $$select customer, points::numeric, operator from todays_redemptions()$$,
  $$values ('Ricardo A.'::text, 30::numeric, 'Ana L.'::text),
           ('Maria S.', 80, 'joao.frentista')$$,
  'the station lists the completed redemptions of the day, from the newest '
    || '(HU34 criterion 1, RF29, RN23, RN24)'
);
select ok(
  (select completed_at is not null from todays_redemptions() limit 1),
  'each redemption of the day has its hour'
);
select results_eq(
  $$select username from redemption_operators()$$,
  $$values ('ana.lima'::text), ('joao.paulo'), ('joao.frentista')$$,
  'the station lists only the active administrators and attendants (RN22)'
);
select is(
  identify_presence('aaaaaaaaaaaaaaaaaaaaaaaa') ->> 'name',
  'Maria S.',
  'the station identifies the customer nearby'
);
select is(
  (select count(*)::int from redemptions),
  4,
  'the station follows the redemptions, so that the new ones reach the list (HU34 criterion 2)'
);
select throws_ok(
  $$select request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  '42501',
  null,
  'the station does not ask for a redemption in its own name'
);
select is(
  (select count(*)::int from my_redemptions_today()),
  0,
  'the station has no redemptions of its own'
);

select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select throws_ok(
  $$select * from todays_redemptions()$$,
  '42501',
  'only the station and the operators list the redemptions of the day',
  'a customer does not list the redemptions of the day'
);
select is(
  (select count(*)::int from redemptions),
  3,
  'a customer still reads only the own redemptions'
);

select set_config('request.jwt.claims', '{"sub": "a2000000-0000-4000-8000-000000000002"}', true);

select is(
  (select count(*)::int from todays_redemptions()),
  2,
  'an operator also lists the redemptions of the day'
);

select * from finish();
rollback;
