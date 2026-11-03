begin;
select plan(6);

insert into auth.users (id) values ('9c3f4e5d-6a7b-4c8d-9e0f-1a2b3c4d5e6f');
insert into users (id, identifier, role)
values ('9c3f4e5d-6a7b-4c8d-9e0f-1a2b3c4d5e6f', 'ana', 3);

select is(
  custom_access_token_hook(
    '{"user_id": "9c3f4e5d-6a7b-4c8d-9e0f-1a2b3c4d5e6f", "claims": {"sub": "x", "role": "authenticated"}}'
  ) -> 'claims',
  '{"sub": "x", "role": "authenticated", "user_role": 3, "temporary_password": false}'::jsonb,
  'the token carries the role of the user and whether the password is temporary'
);

update users set temporary_password = true
where id = '9c3f4e5d-6a7b-4c8d-9e0f-1a2b3c4d5e6f';

select is(
  custom_access_token_hook(
    '{"user_id": "9c3f4e5d-6a7b-4c8d-9e0f-1a2b3c4d5e6f", "claims": {}}'
  ) -> 'claims' -> 'temporary_password',
  'true'::jsonb,
  'the token tells that the password is still temporary (RF07)'
);

select is(
  custom_access_token_hook(
    '{"user_id": "0d4a5b6c-7d8e-4f9a-0b1c-2d3e4f5a6b7c", "claims": {"sub": "y"}}'
  ) -> 'claims',
  '{"sub": "y"}'::jsonb,
  'the token stays the same for a user without a row in users'
);

set local role supabase_auth_admin;

select lives_ok(
  $$select custom_access_token_hook(
    '{"user_id": "9c3f4e5d-6a7b-4c8d-9e0f-1a2b3c4d5e6f", "claims": {}}')$$,
  'Supabase Auth can run the hook'
);

reset role;
set local role authenticated;

select throws_ok(
  $$select custom_access_token_hook('{"user_id": null, "claims": {}}')$$,
  '42501',
  null,
  'an authenticated user cannot run the hook'
);

reset role;
set local role anon;

select throws_ok(
  $$select custom_access_token_hook('{"user_id": null, "claims": {}}')$$,
  '42501',
  null,
  'an anonymous user cannot run the hook'
);

reset role;

select * from finish();
rollback;
