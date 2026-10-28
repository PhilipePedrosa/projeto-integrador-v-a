begin;
select plan(16);

select has_table('public', 'points_rules', 'points_rules exists');

select is(
  (select relrowsecurity from pg_class where oid = 'public.points_rules'::regclass),
  true,
  'row level security is enabled on points_rules (RNF09)'
);

insert into auth.users (id) values
  ('a1a1a1a1-1111-4111-8111-111111111111'),
  ('b2b2b2b2-2222-4222-8222-222222222222'),
  ('c3c3c3c3-3333-4333-8333-333333333333');

insert into users (id, identifier, role, active) values
  ('a1a1a1a1-1111-4111-8111-111111111111', 'ana', 2, true),
  ('b2b2b2b2-2222-4222-8222-222222222222', 'bruno', 3, true),
  ('c3c3c3c3-3333-4333-8333-333333333333', 'carla', 2, false);

create temporary table saved (id uuid) on commit drop;
grant all on saved to authenticated;

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

select lives_ok(
  $$insert into saved select save_fuel(null, 'Gasolina comum', 6.49, 1)$$,
  'the administrator registers a fuel with the price and the points per liter (RF24)'
);

select results_eq(
  $$select name, price_per_liter, points_per_liter from fuels$$,
  $$values ('Gasolina comum'::text, 6.49::numeric(12,2), 1.00::numeric(12,2))$$,
  'the new fuel goes to the totem'
);

reset role;

select results_eq(
  $$select points_per_liter, effective_from = now() from points_rules$$,
  $$values (1.00::numeric(12,2), true)$$,
  'the new fuel starts with a points rule from now on (RN27)'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

select save_fuel((select id from saved), 'Gasolina comum', 6.39, 1);

reset role;

select results_eq(
  $$select count(*)::int from points_rules$$,
  $$values (1)$$,
  'a new price keeps the points rule'
);

update points_rules set effective_from = '2026-10-01 10:00-03';

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

select save_fuel((select id from saved), 'Gasolina comum', 6.39, 2);

reset role;

select results_eq(
  $$select points_per_liter, effective_from from points_rules order by effective_from$$,
  $$values (1.00::numeric(12,2), '2026-10-01 10:00-03'::timestamptz),
    (2.00::numeric(12,2), now())$$,
  'new points per liter start a new rule and keep the previous one (HU17 criterion 2)'
);

set local role authenticated;

select throws_ok(
  $$select save_fuel(null, 'Gasolina comum', 6.59, 1)$$,
  '23505',
  null,
  'two fuels in use cannot share the name'
);

set local request.jwt.claims = '{"sub": "b2b2b2b2-2222-4222-8222-222222222222"}';

select throws_ok(
  $$select save_fuel(null, 'Diesel', 5.99, 1)$$,
  '42501',
  null,
  'an attendant cannot manage the fuels'
);

set local request.jwt.claims = '{"sub": "c3c3c3c3-3333-4333-8333-333333333333"}';

select throws_ok(
  $$select save_fuel(null, 'Diesel', 5.99, 1)$$,
  '42501',
  null,
  'an inactive administrator cannot manage the fuels'
);

set local request.jwt.claims = '{"sub": "b2b2b2b2-2222-4222-8222-222222222222"}';

update fuels set deleted_at = now();

select results_eq(
  $$select count(*)::int from fuels where deleted_at is null$$,
  $$values (1)$$,
  'an attendant cannot delete a fuel'
);

set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

select throws_ok(
  $$update fuels set price_per_liter = 1$$,
  '42501',
  null,
  'the price changes only through save_fuel, which keeps the points rules'
);

select lives_ok(
  $$update fuels set deleted_at = now()$$,
  'the administrator deletes a fuel (sd33)'
);

select results_eq(
  $$select count(*)::int from fuels where deleted_at is null$$,
  $$values (0)$$,
  'the deleted fuel leaves the totem'
);

select throws_ok(
  $$select save_fuel((select id from saved), 'Gasolina comum', 6.39, 2)$$,
  'P0002',
  null,
  'a deleted fuel cannot be changed'
);

reset role;
set local role anon;

select throws_ok(
  $$select save_fuel(null, 'Diesel', 5.99, 1)$$,
  '42501',
  null,
  'nobody signed out manages the fuels'
);

select * from finish();
rollback;
