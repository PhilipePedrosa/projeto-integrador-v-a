begin;
select plan(12);

select results_eq(
  $$select identifier, role, active, temporary_password from users where role = 1$$,
  $$values (''::text, 1::smallint, true, false)$$,
  'the migration creates the system user, identified by the blank user name (RN07, RN09)'
);

select results_eq(
  $$select a.email, a.email_confirmed_at is not null, i.provider
    from auth.users a join auth.identities i on i.user_id = a.id
    join users u on u.id = a.id where u.role = 1$$,
  $$values ('sistema@conecta.local'::text, true, 'email'::text)$$,
  'the system user has a confirmed account in Supabase Auth'
);

insert into auth.users (id) values
  ('1e2f3a4b-5c6d-4e7f-8a9b-0c1d2e3f4a5b'),
  ('2f3a4b5c-6d7e-4f8a-9b0c-1d2e3f4a5b6c'),
  ('3a4b5c6d-7e8f-4a9b-0c1d-2e3f4a5b6c7d'),
  ('4b5c6d7e-8f9a-4b0c-1d2e-3f4a5b6c7d8e');

select lives_ok(
  $$select create_operator('1e2f3a4b-5c6d-4e7f-8a9b-0c1d2e3f4a5b', 'ana', 'Ana Lima',
    '52998224725', 2::smallint)$$,
  'create_operator creates an administrator'
);

select results_eq(
  $$select identifier, role, active, temporary_password from users
    where id = '1e2f3a4b-5c6d-4e7f-8a9b-0c1d2e3f4a5b'$$,
  $$values ('ana'::text, 2::smallint, true, true)$$,
  'the operator starts active, with the temporary password (RN11)'
);

select results_eq(
  $$select person_type, name, cpf from profiles
    where user_id = '1e2f3a4b-5c6d-4e7f-8a9b-0c1d2e3f4a5b'$$,
  $$values (null::char(2), 'Ana Lima'::text, '52998224725'::char(11))$$,
  'the profile of the operator keeps the name and the CPF'
);

select is_empty(
  $$select * from wallets where user_id = '1e2f3a4b-5c6d-4e7f-8a9b-0c1d2e3f4a5b'$$,
  'an operator has no wallet'
);

select throws_ok(
  $$select create_operator('2f3a4b5c-6d7e-4f8a-9b0c-1d2e3f4a5b6c', 'bruno', 'Bruno Reis',
    '52998224725', 3::smallint)$$,
  '23505',
  null,
  'two operators cannot share the CPF (RN05)'
);

select throws_ok(
  $$select create_operator('2f3a4b5c-6d7e-4f8a-9b0c-1d2e3f4a5b6c', 'ana', 'Ana Souza',
    '11144477735', 3::smallint)$$,
  '23505',
  null,
  'two users cannot share the user name (RN05)'
);

select throws_ok(
  $$select create_operator('2f3a4b5c-6d7e-4f8a-9b0c-1d2e3f4a5b6c', 'carla', 'Carla Dias',
    '11144477735', 4::smallint)$$,
  '22023',
  'an operator is an administrator or an attendant',
  'create_operator creates only administrators and attendants'
);

select lives_ok(
  $$select create_customer('3a4b5c6d-7e8f-4a9b-0c1d-2e3f4a5b6c7d', '52998224725', 'Ana',
    'Lima', '62999998888', 'ana@example.com', '74000000', 'Avenida Goiás',
    'Setor Central', 'Goiânia', 'GO', '1.0', false)$$,
  'an operator can also have a customer account with the same CPF'
);

select throws_ok(
  $$select create_customer('4b5c6d7e-8f9a-4b0c-1d2e-3f4a5b6c7d8e', '52998224725', 'Ana',
    'Lima', '62999998888', 'ana2@example.com', '74000000', 'Avenida Goiás',
    'Setor Central', 'Goiânia', 'GO', '1.0', false)$$,
  '23505',
  null,
  'two customer accounts still cannot share the CPF (RN05)'
);

set local role authenticated;

select throws_ok(
  $$select create_operator('2f3a4b5c-6d7e-4f8a-9b0c-1d2e3f4a5b6c', 'carla', 'Carla Dias',
    '11144477735', 3::smallint)$$,
  '42501',
  null,
  'an authenticated user cannot call create_operator'
);

reset role;

select * from finish();
rollback;
