begin;
select plan(7);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('a1000000-0000-4000-8000-000000000001');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '11144477735', 2::smallint);
update marketing_consents set changed_at = now() - interval '1 day';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select is(marketing_consent(), false, 'the customer reads the choice made in the sign-up');

select set_marketing_consent(true);

select is(marketing_consent(), true, 'the customer reads the authorization just given');

reset role;

select ok(
  (select granted and changed_at between now() and clock_timestamp() from marketing_consents
     where user_id = 'c1000000-0000-4000-8000-000000000001' order by changed_at desc limit 1),
  'the server records the authorization with the date and the time (HU11 criterion 1)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);
select set_marketing_consent(false);
reset role;

select results_eq(
  $$select granted from marketing_consents
      where user_id = 'c1000000-0000-4000-8000-000000000001' order by changed_at$$,
  $$values (false), (true), (false)$$,
  'the server records the revocation and keeps the earlier choices (HU11 criterion 2)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select is(marketing_consent(), false, 'the customer reads the revocation');
select throws_ok(
  $$insert into marketing_consents (user_id, granted)
      values ('c1000000-0000-4000-8000-000000000001', true)$$,
  '42501',
  null,
  'the choice is recorded only by the function, with the time of the server'
);

select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select throws_ok(
  $$select set_marketing_consent(true)$$,
  '42501',
  'only a customer records the marketing consent',
  'an operator does not record a marketing consent'
);

select * from finish();
rollback;
