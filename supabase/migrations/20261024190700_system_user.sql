insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, confirmation_token, recovery_token,
  email_change_token_new, email_change, created_at, updated_at
) values (
  '00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-000000000001',
  'authenticated', 'authenticated', 'sistema@conecta.local', '', now(),
  '{"provider": "email", "providers": ["email"]}', '{}', '', '', '', '', now(), now()
);

insert into auth.identities (
  user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
) values (
  'a0000000-0000-4000-8000-000000000001', 'a0000000-0000-4000-8000-000000000001',
  '{"sub": "a0000000-0000-4000-8000-000000000001", "email": "sistema@conecta.local", "email_verified": true}',
  'email', null, now(), now()
);

insert into public.users (id, identifier, role)
values ('a0000000-0000-4000-8000-000000000001', '', 1);
