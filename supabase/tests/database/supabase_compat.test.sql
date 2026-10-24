begin;
select plan(7);

select has_role('anon');
select has_role('authenticated');
select has_role('service_role');
select has_role('supabase_auth_admin');
select has_table('auth', 'users', 'auth.users exists for foreign keys');
select has_function('auth', 'uid', 'auth.uid() exists for row level security');

select set_config(
  'request.jwt.claims',
  '{"sub": "6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45"}',
  true
);
select is(
  auth.uid(),
  '6f1c2a52-6b8e-4c1f-9a3d-2f0e8b7c1d45'::uuid,
  'auth.uid() returns the subject of the JWT claims'
);

select * from finish();
rollback;
