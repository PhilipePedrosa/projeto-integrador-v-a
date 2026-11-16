begin;
select plan(7);

insert into auth.users (id) values
  ('a1000000-0000-4000-8000-000000000001'),
  ('a2000000-0000-4000-8000-000000000002');
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '52998224725', 2::smallint);
select create_operator('a2000000-0000-4000-8000-000000000002', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
insert into sales_imports (admin_id, file_name, period_start, period_end,
  eligible_count, uncredited_count, ignored_count)
values ('a1000000-0000-4000-8000-000000000001', 'semana-retrasada.csv',
  '2026-11-09 08:00-03', '2026-11-15 22:10-03', 10, 0, 0);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select is(
  previous_week_imported('2026-11-23 09:00-03'),
  false,
  'a week without sales imported is reported on Monday (criterion 1, RN51)'
);

select is(
  previous_week_imported('2026-11-16 09:00-03'),
  true,
  'the week whose sales were imported is not reported (criterion 2)'
);

reset role;
insert into sales_imports (admin_id, file_name, period_start, period_end,
  eligible_count, uncredited_count, ignored_count)
values ('a1000000-0000-4000-8000-000000000001', 'semana-passada.csv',
  '2026-11-15 18:00-03', '2026-11-16 07:30-03', 3, 0, 0);
set local role authenticated;

select is(
  previous_week_imported('2026-11-23 09:00-03'),
  true,
  'an import with sales of the previous week clears the warning (criterion 2)'
);

select is(
  previous_week_imported('2026-11-30 09:00-03'),
  false,
  'the week runs from Monday to Sunday in the time of Brasília'
);

select lives_ok(
  $$select previous_week_imported()$$,
  'the reference is the current moment by default'
);

select set_config('request.jwt.claims', '{"sub": "a2000000-0000-4000-8000-000000000002"}', true);

select throws_ok(
  $$select previous_week_imported()$$,
  '42501',
  'only an active administrator checks the imports',
  'an attendant does not check the imports'
);

reset role;
select is(
  has_function_privilege('anon', 'previous_week_imported(timestamptz)', 'execute'),
  false,
  'an anonymous request does not check the imports'
);

select * from finish();
rollback;
