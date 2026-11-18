begin;
select plan(4);

insert into auth.users (id) values
  ('b1000000-0000-4000-8000-000000000001'),
  ('b2000000-0000-4000-8000-000000000002'),
  ('b3000000-0000-4000-8000-000000000003'),
  ('b4000000-0000-4000-8000-000000000004');
select create_operator('b1000000-0000-4000-8000-000000000001', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('b2000000-0000-4000-8000-000000000002', 'ana.lima', 'Ana Lima',
  '52998224725', 2::smallint);
select create_operator('b3000000-0000-4000-8000-000000000003', 'carlos.m', 'Carlos Mendes',
  '39053344705', 3::smallint);
select create_customer('b4000000-0000-4000-8000-000000000004', '87748248800', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
update users set active = false where identifier = 'carlos.m';

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "b1000000-0000-4000-8000-000000000001"}', true);

select results_eq(
  $$select id, username, name from redemption_operators()$$,
  $$values
    ('b2000000-0000-4000-8000-000000000002'::uuid, 'ana.lima'::text, 'Ana Lima'::text),
    ('b1000000-0000-4000-8000-000000000001', 'joao.frentista', 'João Pereira')$$,
  'an attendant lists the active administrators and attendants by name, without the '
    || 'system user and the customers (RN22)'
);

select set_config('request.jwt.claims', '{"sub": "b2000000-0000-4000-8000-000000000002"}', true);

select is(
  (select count(*) from redemption_operators()),
  2::bigint,
  'an administrator lists the same operators'
);

select set_config('request.jwt.claims', '{"sub": "b4000000-0000-4000-8000-000000000004"}', true);

select throws_ok(
  $$select * from redemption_operators()$$,
  '42501',
  'only an active operator lists the operators of the redemption',
  'a customer does not list the operators'
);

reset role;

select is(
  has_function_privilege('anon', 'redemption_operators()', 'execute'),
  false,
  'an anonymous request does not list the operators'
);

select * from finish();
rollback;
