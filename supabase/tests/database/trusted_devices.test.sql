begin;
select plan(9);

select has_table('public', 'trusted_devices', 'trusted_devices exists');

select is(
  (select relrowsecurity from pg_class where oid = 'public.trusted_devices'::regclass),
  true,
  'row level security is enabled on trusted_devices (RNF09)'
);

insert into auth.users (id) values
  ('7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d'),
  ('8b2e3d4c-5f6a-4b7c-9d8e-0f1a2b3c4d5e');

insert into users (id, identifier, role) values
  ('7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d', 'ana', 2),
  ('8b2e3d4c-5f6a-4b7c-9d8e-0f1a2b3c4d5e', 'bruno', 2);

select lives_ok(
  $$insert into trusted_devices (user_id, credential_hash, expires_at) values
    ('7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d', 'hash-ana', now() + interval '7 days'),
    ('8b2e3d4c-5f6a-4b7c-9d8e-0f1a2b3c4d5e', 'hash-bruno', now() + interval '7 days')$$,
  'a validated device keeps the hash of its credential and the end of the validation'
);

select results_eq(
  $$select validated_at = now() from trusted_devices where credential_hash = 'hash-ana'$$,
  $$values (true)$$,
  'the validation starts now by default'
);

select throws_ok(
  $$insert into trusted_devices (user_id, credential_hash, expires_at)
    values ('7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d', 'hash-ana', now())$$,
  '23505',
  null,
  'two devices cannot share the same credential'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d"}';

select results_eq(
  $$select credential_hash from trusted_devices$$,
  $$values ('hash-ana'::text)$$,
  'an administrator sees only the own validated devices'
);

delete from trusted_devices;

reset role;

select results_eq(
  $$select credential_hash from trusted_devices order by credential_hash$$,
  $$values ('hash-bruno'::text)$$,
  'an administrator ends only the own validations when signing out (RN19B)'
);

set local role authenticated;
set local request.jwt.claims = '{"sub": "7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d"}';

select throws_ok(
  $$insert into trusted_devices (user_id, credential_hash, expires_at)
    values ('7a1d2c3b-4e5f-4a6b-8c7d-9e0f1a2b3c4d', 'forged', now() + interval '7 days')$$,
  '42501',
  null,
  'an administrator cannot validate a device without the server'
);

reset role;

delete from users where id = '8b2e3d4c-5f6a-4b7c-9d8e-0f1a2b3c4d5e';

select is_empty(
  $$select * from trusted_devices where user_id = '8b2e3d4c-5f6a-4b7c-9d8e-0f1a2b3c4d5e'$$,
  'the validations go away with the user'
);

select * from finish();
rollback;
