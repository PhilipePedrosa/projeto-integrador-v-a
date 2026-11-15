begin;
select plan(13);

insert into auth.users (id) values
  ('a1000000-0000-4000-8000-000000000001'),
  ('a2000000-0000-4000-8000-000000000002'),
  ('a3000000-0000-4000-8000-000000000003'),
  ('a4000000-0000-4000-8000-000000000004');
select create_operator('a1000000-0000-4000-8000-000000000001', 'ana.lima', 'Ana Lima',
  '52998224725', 2::smallint);
select create_operator('a2000000-0000-4000-8000-000000000002', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('a3000000-0000-4000-8000-000000000003', 'carlos.m', 'Carlos Mendes',
  '39053344705', 3::smallint);
select create_customer('a4000000-0000-4000-8000-000000000004', '87748248800', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
update users set active = false where identifier = 'carlos.m';
insert into trusted_devices (user_id, credential_hash, expires_at) values
  ('a2000000-0000-4000-8000-000000000002', 'hash-joao', now() + interval '7 days'),
  ('a1000000-0000-4000-8000-000000000001', 'hash-ana', now() + interval '7 days');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select results_eq(
  $$select username, name, cpf, role, temporary_password from list_operators(true)$$,
  $$values ('ana.lima'::text, 'Ana Lima'::text, '52998224725'::text, 2::smallint, true),
           ('joao.frentista', 'João Pereira', '11144477735', 3::smallint, true)$$,
  'the administrator lists the active operators by name, without customers (criterion 1)'
);

select results_eq(
  $$select username from list_operators(false)$$,
  $$values ('carlos.m'::text)$$,
  'the administrator lists the inactive operators (criterion 1)'
);

select lives_ok(
  $$select update_operator('a2000000-0000-4000-8000-000000000002', 'João P. Pereira', 2::smallint)$$,
  'the administrator changes the name and the role of an operator (RF38)'
);

select results_eq(
  $$select name, role from list_operators(true) where username = 'joao.frentista'$$,
  $$values ('João P. Pereira'::text, 2::smallint)$$,
  'the operator keeps the new name and role'
);

select lives_ok(
  $$select set_operator_active('a2000000-0000-4000-8000-000000000002', false)$$,
  'the administrator inactivates an operator (RF39)'
);

reset role;

select results_eq(
  $$select active, (select count(*) from trusted_devices where user_id = users.id)
    from users where identifier = 'joao.frentista'$$,
  $$values (false, 0::bigint)$$,
  'the inactivation ends the validation of the device (criterion 2, RN19B)'
);

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "a1000000-0000-4000-8000-000000000001"}', true);

select lives_ok(
  $$select set_operator_active('a3000000-0000-4000-8000-000000000003', true)$$,
  'the administrator reactivates an operator (criterion 3)'
);

select results_eq(
  $$select username from list_operators(false)$$,
  $$values ('joao.frentista'::text)$$,
  'the reactivated operator leaves the inactive list'
);

select throws_ok(
  $$select set_operator_active('a1000000-0000-4000-8000-000000000001', false)$$,
  '22023',
  'an administrator does not change the own access',
  'the administrator cannot inactivate the own account'
);

select throws_ok(
  $$select update_operator('a1000000-0000-4000-8000-000000000001', 'Ana', 3::smallint)$$,
  '22023',
  'an administrator does not change the own access',
  'the administrator cannot change the own role'
);

select throws_ok(
  $$select set_operator_active('a4000000-0000-4000-8000-000000000004', false)$$,
  'P0002',
  'the operator does not exist',
  'a customer is not managed as an operator (RN65)'
);

select set_config('request.jwt.claims', '{"sub": "a3000000-0000-4000-8000-000000000003"}', true);

select throws_ok(
  $$select list_operators(true)$$,
  '42501',
  null,
  'an attendant does not list the operators'
);

select throws_ok(
  $$select set_operator_active('a2000000-0000-4000-8000-000000000002', true)$$,
  '42501',
  null,
  'an attendant does not change an operator'
);

select * from finish();
rollback;
