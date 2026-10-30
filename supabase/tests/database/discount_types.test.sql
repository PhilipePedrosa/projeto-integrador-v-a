begin;
select plan(13);

select has_table('public', 'discount_types', 'discount_types exists');
select has_table('public', 'discounts', 'discounts exists, for the earned discounts');

select is(
  (select bool_and(relrowsecurity) from pg_class
   where oid in ('public.discount_types'::regclass, 'public.discounts'::regclass)),
  true,
  'row level security is enabled on discount_types and discounts (RNF09)'
);

insert into auth.users (id) values
  ('a1a1a1a1-1111-4111-8111-111111111111'),
  ('b2b2b2b2-2222-4222-8222-222222222222'),
  ('e5e5e5e5-5555-4555-8555-555555555555');

insert into users (id, identifier, role) values
  ('a1a1a1a1-1111-4111-8111-111111111111', 'ana', 2),
  ('b2b2b2b2-2222-4222-8222-222222222222', 'bruno', 3),
  ('e5e5e5e5-5555-4555-8555-555555555555', '52998224725', 1);

insert into wallets (user_id) values ('e5e5e5e5-5555-4555-8555-555555555555');

insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('1f0e2d3c-4b5a-4968-8776-655443322110', 'Gasolina comum', 6.49, 1);

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

select lives_ok(
  $$insert into discount_types
    (id, fuel_id, amount, milestone_liters, validity_days, non_cumulative) values
    ('7d7d7d7d-7777-4777-8777-777777777777', '1f0e2d3c-4b5a-4968-8776-655443322110',
     20, 200, 30, false)$$,
  'the administrator registers R$ 20 every 200 L of regular gasoline, valid for 30 days (RF22)'
);

select throws_ok(
  $$insert into discount_types (fuel_id, amount, milestone_liters, validity_days, non_cumulative)
    values ('1f0e2d3c-4b5a-4968-8776-655443322110', 20, 0, 30, false)$$,
  '23514',
  null,
  'the milestone has positive liters'
);

select throws_ok(
  $$insert into discount_types (fuel_id, amount, milestone_liters, validity_days, non_cumulative)
    values ('1f0e2d3c-4b5a-4968-8776-655443322110', 20, 200, 0, false)$$,
  '23514',
  null,
  'the discount is valid for at least one day'
);

reset role;

insert into discounts (wallet_id, discount_type_id, fuel_id, amount, earned_at, valid_until)
values ('e5e5e5e5-5555-4555-8555-555555555555', '7d7d7d7d-7777-4777-8777-777777777777',
  '1f0e2d3c-4b5a-4968-8776-655443322110', 20, '2026-10-20 10:00-03', '2026-11-19 10:00-03');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

update discount_types set amount = 25, validity_days = 15, non_cumulative = true;

select results_eq(
  $$select amount, validity_days, non_cumulative, updated_at = now() from discount_types$$,
  $$values (25.00::numeric(12,2), 15::smallint, true, true)$$,
  'the administrator changes the type of discount'
);

update discount_types set deleted_at = now();

select throws_ok(
  $$delete from discount_types$$,
  '42501',
  null,
  'a type of discount is never removed, only marked as deleted'
);

set local request.jwt.claims = '{"sub": "e5e5e5e5-5555-4555-8555-555555555555"}';

select results_eq(
  $$select amount, valid_until from discounts$$,
  $$values (20.00::numeric(12,2), '2026-11-19 10:00-03'::timestamptz)$$,
  'the earned discount keeps the original amount and validity (HU19 criterion 2, RN33)'
);

select results_eq(
  $$select count(*)::int from discount_types where deleted_at is not null$$,
  $$values (1)$$,
  'every signed-in user reads the types of discount, the deleted ones included for the synchronization'
);

set local request.jwt.claims = '{"sub": "b2b2b2b2-2222-4222-8222-222222222222"}';

select is_empty(
  $$select * from discounts$$,
  'a user reads only the own earned discounts'
);

select throws_ok(
  $$insert into discount_types (fuel_id, amount, milestone_liters, validity_days, non_cumulative)
    values ('1f0e2d3c-4b5a-4968-8776-655443322110', 50, 500, 30, false)$$,
  '42501',
  null,
  'an attendant cannot register a type of discount'
);

update discount_types set deleted_at = null;

reset role;

select results_eq(
  $$select count(*)::int from discount_types where deleted_at is null$$,
  $$values (0)$$,
  'an attendant cannot change a type of discount'
);

select * from finish();
rollback;
