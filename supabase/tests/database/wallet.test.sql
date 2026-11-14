begin;
select plan(12);

select has_table('public', 'wallet_fuel_volumes', 'wallet_fuel_volumes exists, for the liters of each fuel (RN28)');
select has_table('public', 'wallet_transactions', 'wallet_transactions exists, for the history (RF16)');

select is(
  (select bool_and(relrowsecurity) from pg_class
   where oid in ('public.wallet_fuel_volumes'::regclass, 'public.wallet_transactions'::regclass)),
  true,
  'row level security is enabled on the wallet tables (RNF09)'
);

insert into auth.users (id) values
  ('1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'),
  ('2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e');
select create_customer('1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e', '11144477735', 'João',
  'Lima', '62988887777', 'joao@example.com', '74000000', 'Rua 1', 'Centro',
  'Goiânia', 'GO', '1.0', false);
insert into fuels (id, name, price_per_liter, points_per_liter)
values ('3c4d5e6f-7a8b-4c9d-0e1f-2a3b4c5d6e7f', 'Gasolina comum', 6.29, 1);

insert into wallet_fuel_volumes (wallet_id, fuel_id, liters) values
  ('1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', '3c4d5e6f-7a8b-4c9d-0e1f-2a3b4c5d6e7f', 38.20),
  ('2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e', '3c4d5e6f-7a8b-4c9d-0e1f-2a3b4c5d6e7f', 10);
insert into wallet_transactions (wallet_id, type, points, liters, description, occurred_at) values
  ('1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', 1, 38.20, 38.20, 'Gasolina comum, 38,20 L', '2026-10-06 12:20-03'),
  ('2b3c4d5e-6f7a-4b8c-9d0e-1f2a3b4c5d6e', 1, 10, 10, 'Gasolina comum, 10,00 L', '2026-10-06 13:00-03');

select throws_ok(
  $$insert into wallet_fuel_volumes (wallet_id, fuel_id, liters)
    values ('1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', '3c4d5e6f-7a8b-4c9d-0e1f-2a3b4c5d6e7f', 1)$$,
  '23505',
  null,
  'a wallet keeps one total for each fuel (RN28)'
);

select throws_ok(
  $$insert into wallet_transactions (wallet_id, type, description, occurred_at)
    values ('1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', 5, 'Outro', now())$$,
  '23514',
  null,
  'a transaction is a refueling, a discount earned or expired, or a redemption (RN37)'
);

select throws_ok(
  $$update wallets set points = -1 where user_id = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'$$,
  '23514',
  null,
  'the balance of points never becomes negative (RN35)'
);

update wallets set updated_at = '2000-01-01', points = 38.20
  where user_id = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d';
update wallet_fuel_volumes set updated_at = '2000-01-01', liters = 40
  where wallet_id = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d';
update wallet_transactions set updated_at = '2000-01-01', description = 'Gasolina comum'
  where wallet_id = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d';

select results_eq(
  $$select (select updated_at from wallets where user_id = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'),
           (select updated_at from wallet_fuel_volumes where wallet_id = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d'),
           (select updated_at from wallet_transactions where wallet_id = '1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d')$$,
  $$values (now(), now(), now())$$,
  'every change refreshes the date that the synchronization compares (RNF20)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d"}', true);

select results_eq(
  $$select liters from wallet_fuel_volumes$$,
  $$values (40::numeric(12,2))$$,
  'a customer reads only the own liters'
);

select results_eq(
  $$select type, points, liters, description from wallet_transactions$$,
  $$values (1::smallint, 38.20::numeric(12,2), 38.20::numeric(12,2), 'Gasolina comum'::text)$$,
  'a customer reads only the own history'
);

select throws_ok(
  $$insert into wallet_transactions (wallet_id, type, description, occurred_at)
    values ('1a2b3c4d-5e6f-4a7b-8c9d-0e1f2a3b4c5d', 1, 'Falso', now())$$,
  '42501',
  null,
  'a customer cannot write in the own history'
);

select throws_ok(
  $$update wallet_fuel_volumes set liters = 1000$$,
  '42501',
  null,
  'a customer cannot change the own liters'
);

select results_eq(
  $$select points from wallets$$,
  $$values (38.20::numeric(12,2))$$,
  'a customer reads the own balance'
);

select * from finish();
rollback;
