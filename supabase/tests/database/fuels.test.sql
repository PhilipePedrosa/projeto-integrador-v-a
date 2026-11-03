begin;
select plan(11);

select has_table('public', 'fuels', 'fuels exists');

select is(
  (select relrowsecurity from pg_class where oid = 'public.fuels'::regclass),
  true,
  'row level security is enabled on fuels (RNF09)'
);

select col_type_is(
  'public', 'fuels', 'price_per_liter', 'numeric(12,2)',
  'the price per liter has two decimal places (RNF07)'
);

select col_type_is(
  'public', 'fuels', 'points_per_liter', 'numeric(12,2)',
  'the points per liter have two decimal places (RNF07)'
);

select lives_ok(
  $$insert into fuels (id, name, price_per_liter, points_per_liter, updated_at) values
    ('1f0e2d3c-4b5a-4968-8776-655443322110', 'Gasolina comum', 6.49, 1, '2026-10-01 10:00-03'),
    ('2a1b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', 'Etanol', 4.59, 1.5, '2026-10-01 10:00-03')$$,
  'a fuel has a name, a price per liter and points per liter'
);

select throws_ok(
  $$insert into fuels (name, price_per_liter, points_per_liter)
    values ('Gasolina comum', 6.59, 1)$$,
  '23505',
  null,
  'two fuels in use cannot share the name'
);

update fuels set deleted_at = now() where name = 'Etanol';

select lives_ok(
  $$insert into fuels (name, price_per_liter, points_per_liter) values ('Etanol', 4.69, 1)$$,
  'the name of a deleted fuel can be used again'
);

select throws_ok(
  $$insert into fuels (name, price_per_liter, points_per_liter) values ('Diesel', 0, 1)$$,
  '23514',
  null,
  'the price per liter is positive'
);

update fuels set price_per_liter = 6.39 where name = 'Gasolina comum';

select results_eq(
  $$select updated_at = now() from fuels where name = 'Gasolina comum'$$,
  $$values (true)$$,
  'each change renews the update time, which the app uses to synchronize (sd16)'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d"}';

select results_eq(
  $$select name from fuels order by name, deleted_at nulls first$$,
  $$values ('Etanol'::text), ('Etanol'), ('Gasolina comum')$$,
  'every signed-in user reads the fuels, the deleted ones included for the synchronization'
);

select throws_ok(
  $$insert into fuels (name, price_per_liter, points_per_liter) values ('Diesel', 5.99, 1)$$,
  '42501',
  null,
  'the app does not write the fuels directly'
);

select * from finish();
rollback;
