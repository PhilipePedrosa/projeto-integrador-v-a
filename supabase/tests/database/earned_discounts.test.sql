begin;
select plan(11);

select has_table('public', 'discount_milestones', 'discount_milestones exists, for the milestones already processed');

insert into auth.users (id) values
  ('d1000000-0000-4000-8000-000000000001'),
  ('d2000000-0000-4000-8000-000000000002');
select create_customer('d1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('d2000000-0000-4000-8000-000000000002', '11144477735', 'João',
  'Lima', '62977776666', 'joao@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
insert into fuels (id, name, price_per_liter, points_per_liter) values
  ('f1000000-0000-4000-8000-000000000001', 'Gasolina comum', 6.29, 1),
  ('f2000000-0000-4000-8000-000000000002', 'Etanol', 4.39, 1);
insert into discount_types (id, fuel_id, amount, milestone_liters, validity_days, non_cumulative)
values
  ('e1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001', 20, 200, 30, false),
  ('e2000000-0000-4000-8000-000000000002', 'f1000000-0000-4000-8000-000000000001', 50, 500, 60, false),
  ('e3000000-0000-4000-8000-000000000003', 'f2000000-0000-4000-8000-000000000002', 10, 100, 15, true);
insert into wallet_fuel_volumes (wallet_id, fuel_id, liters) values
  ('d1000000-0000-4000-8000-000000000001', 'f1000000-0000-4000-8000-000000000001', 500),
  ('d2000000-0000-4000-8000-000000000002', 'f2000000-0000-4000-8000-000000000002', 250);

select lives_ok($$select grant_earned_discounts()$$, 'the discounts are granted');

select results_eq(
  $$select amount, count(*) from discounts
    where wallet_id = 'd1000000-0000-4000-8000-000000000001' group by amount order by amount$$,
  $$values (20.00::numeric(12,2), 2::bigint), (50.00, 1)$$,
  'a customer with 500 L earns two discounts of R$ 20 and one of R$ 50 (criterion 1, RN30)'
);

select results_eq(
  $$select bool_and(earned_at = now()),
           bool_and(valid_until = now() + interval '30 days') filter (where amount = 20),
           bool_and(valid_until = now() + interval '60 days') filter (where amount = 50)
    from discounts where wallet_id = 'd1000000-0000-4000-8000-000000000001'$$,
  $$values (true, true, true)$$,
  'the validity counts from the moment of the conquest (criterion 3, RN31)'
);

select results_eq(
  $$select type, description, occurred_at = now(), discount_id is not null
    from wallet_transactions where wallet_id = 'd1000000-0000-4000-8000-000000000001'
    order by description$$,
  $$values
    (2::smallint, 'R$ 20,00 aos 200,00 L de Gasolina comum'::text, true, true),
    (2::smallint, 'R$ 20,00 aos 400,00 L de Gasolina comum', true, true),
    (2::smallint, 'R$ 50,00 aos 500,00 L de Gasolina comum', true, true)$$,
  'each conquest enters the history with its milestone (RN37)'
);

select results_eq(
  $$select count(*) from discounts where wallet_id = 'd2000000-0000-4000-8000-000000000002'$$,
  $$values (1::bigint)$$,
  'a type that does not accumulate grants one discount even after two milestones (RN30A)'
);

update wallet_fuel_volumes set liters = 350
  where wallet_id = 'd2000000-0000-4000-8000-000000000002';
select grant_earned_discounts();

select results_eq(
  $$select count(*) from discounts where wallet_id = 'd2000000-0000-4000-8000-000000000002'$$,
  $$values (1::bigint)$$,
  'a new milestone is discarded while the customer keeps the valid discount (criterion 2)'
);

update discounts set used_at = now()
  where wallet_id = 'd2000000-0000-4000-8000-000000000002';
update wallet_fuel_volumes set liters = 420
  where wallet_id = 'd2000000-0000-4000-8000-000000000002';
select grant_earned_discounts();

select results_eq(
  $$select count(*) from discounts where wallet_id = 'd2000000-0000-4000-8000-000000000002'$$,
  $$values (2::bigint)$$,
  'after the use, the next milestone grants a new discount'
);

select results_eq(
  $$select count(*) from discounts$$,
  $$values (5::bigint)$$,
  'the milestones already processed are not granted again'
);

update wallet_fuel_volumes set liters = 600
  where wallet_id = 'd1000000-0000-4000-8000-000000000001';
select run_weekly_distribution();

select results_eq(
  $$select count(*) from discounts where wallet_id = 'd1000000-0000-4000-8000-000000000001'$$,
  $$values (4::bigint)$$,
  'the weekly distribution grants the discounts after the credits (RN50)'
);

select is(
  has_function_privilege('authenticated', 'grant_earned_discounts()', 'execute'),
  false,
  'a user cannot grant discounts'
);

select * from finish();
rollback;
