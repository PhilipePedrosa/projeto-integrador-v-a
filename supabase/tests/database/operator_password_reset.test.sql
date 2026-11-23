begin;
select plan(9);

insert into auth.users (id, encrypted_password) values
  ('a1000000-0000-4000-8000-000000000001', 'hash-ana'),
  ('a2000000-0000-4000-8000-000000000002', 'hash-joao'),
  ('a3000000-0000-4000-8000-000000000003', 'hash-carla'),
  ('a4000000-0000-4000-8000-000000000004', 'hash-maria');
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '52998224725', 2::smallint);
select create_operator('a2000000-0000-4000-8000-000000000002', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('a3000000-0000-4000-8000-000000000003', 'carla.f', 'Carla Farias',
  '39053344705', 3::smallint);
select create_customer('a4000000-0000-4000-8000-000000000004', '87748248800', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
update users set temporary_password = false;
insert into trusted_devices (user_id, credential_hash, expires_at) values
  ('a2000000-0000-4000-8000-000000000002', 'hash-joao', now() + interval '7 days');
insert into auth.sessions (user_id) values
  ('a2000000-0000-4000-8000-000000000002'),
  ('a2000000-0000-4000-8000-000000000002'),
  ('a1000000-0000-4000-8000-000000000001');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select is(
  reset_operator_password('a2000000-0000-4000-8000-000000000002'),
  '123123',
  'the administrator resets the password and gets the temporary password (RN12)'
);

reset role;

select ok(
  (select encrypted_password = extensions.crypt('123123', encrypted_password)
     from auth.users where id = 'a2000000-0000-4000-8000-000000000002'),
  'the password of the operator goes back to 123123 (HU22 criterion 1)'
);
select ok(
  (select temporary_password from users where id = 'a2000000-0000-4000-8000-000000000002'),
  'the password becomes temporary (HU22 criterion 1, RN13)'
);
select is(
  (select count(*)::int from auth.sessions where user_id = 'a2000000-0000-4000-8000-000000000002'),
  0,
  'the sessions of the operator end (HU22 criterion 1)'
);
select is(
  (select count(*)::int from trusted_devices where user_id = 'a2000000-0000-4000-8000-000000000002'),
  0,
  'the validated device of the operator stops being valid (RN19B)'
);
select is(
  (select count(*)::int from auth.sessions where user_id = 'a1000000-0000-4000-8000-000000000001'),
  1,
  'the sessions of the administrator stay open'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select throws_ok(
  $$select reset_operator_password('a1000000-0000-4000-8000-000000000001')$$,
  '22023',
  'an administrator does not change the own access',
  'the administrator does not reset the own password'
);
select throws_ok(
  $$select reset_operator_password('a4000000-0000-4000-8000-000000000004')$$,
  'P0002',
  'the operator does not exist',
  'the password of a customer is not reset'
);

select set_config('request.jwt.claims', '{"sub": "a3000000-0000-4000-8000-000000000003"}', true);

select throws_ok(
  $$select reset_operator_password('a2000000-0000-4000-8000-000000000002')$$,
  '42501',
  'only an active administrator manages the operators',
  'an attendant does not reset passwords'
);

select * from finish();
rollback;
