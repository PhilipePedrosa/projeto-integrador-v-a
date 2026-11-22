begin;
select plan(8);

insert into auth.users (id, email) values
  ('c1000000-0000-4000-8000-000000000001', 'maria@example.com'),
  ('c2000000-0000-4000-8000-000000000002', 'frota@example.com'),
  ('a1000000-0000-4000-8000-000000000001', 'ana@operador.conecta.local');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_company_customer('c2000000-0000-4000-8000-000000000002', '12ABC34501DE35',
  'Transportes Cerrado Ltda.', 'Cerrado Fretes', 'ATIVA', '6233334444', 'frota@example.com',
  '74000000', 'Rua 2', 'Centro', 'Goiânia', 'GO', '1.0', false);
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '11144477735', 2::smallint);
update profiles set updated_at = now() - interval '1 day';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select lives_ok(
  $$select update_customer_profile('Maria Clara', 'Souza Lima', '62988887777',
      'maria.clara@example.com', '74110000', 'Rua 10', 'Setor Oeste', 'Goiânia', 'GO')$$,
  'the customer saves the changed data (HU10 criterion 1)'
);

reset role;

select results_eq(
  $$select name, last_name, phone, email, postal_code::text, street, district, city, state::text
      from profiles where user_id = 'c1000000-0000-4000-8000-000000000001'$$,
  $$values ('Maria Clara'::text, 'Souza Lima'::text, '62988887777'::text,
      'maria.clara@example.com'::text, '74110000'::text, 'Rua 10'::text, 'Setor Oeste'::text,
      'Goiânia'::text, 'GO'::text)$$,
  'the profile keeps the new data (HU10 criterion 1)'
);
select ok(
  (select updated_at = now() from profiles where user_id = 'c1000000-0000-4000-8000-000000000001'),
  'the change moves the date of update, so that the other devices sync it (RNF20)'
);
select is(
  (select email from auth.users where id = 'c1000000-0000-4000-8000-000000000001'),
  'maria.clara@example.com',
  'the e-mail of the access follows the e-mail of the profile'
);
select is(
  (select identifier from users where id = 'c1000000-0000-4000-8000-000000000001'),
  '52998224725',
  'the CPF does not change (HU10 criterion 2)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c2000000-0000-4000-8000-000000000002"}', true);
select update_customer_profile(null, null, '6233335555', 'frota@example.com', '74000000',
  'Rua 2', 'Centro', 'Goiânia', 'GO');
reset role;

select results_eq(
  $$select legal_name, trade_name, phone from profiles
      where user_id = 'c2000000-0000-4000-8000-000000000002'$$,
  $$values ('Transportes Cerrado Ltda.'::text, 'Cerrado Fretes'::text, '6233335555'::text)$$,
  'a company changes the contact and keeps the names that came from the Receita'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c2000000-0000-4000-8000-000000000002"}', true);

select throws_ok(
  $$select update_customer_profile(null, null, '6233335555', 'maria.clara@example.com',
      '74000000', 'Rua 2', 'Centro', 'Goiânia', 'GO')$$,
  '23505',
  null,
  'the e-mail of another account is refused'
);

select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select throws_ok(
  $$select update_customer_profile('Ana', 'Lima', '62900000000', 'ana@example.com',
      '74000000', 'Rua 2', 'Centro', 'Goiânia', 'GO')$$,
  '42501',
  'only a customer changes the own data',
  'an operator does not use the customer edition'
);

select * from finish();
rollback;
