begin;
select plan(15);

select has_role('anon');
select has_role('authenticated');
select has_role('service_role');
select has_role('supabase_auth_admin');
select has_table('auth', 'users', 'auth.users exists for foreign keys');
select has_function('auth', 'uid', 'auth.uid() exists for row level security');
select has_index('auth', 'users', 'users_email_partial_key', array['email'],
  'the e-mail of the access is unique, as in the Supabase Auth');
select has_table('auth', 'sessions', 'auth.sessions exists for ending the sessions of a user');
select has_function('extensions', 'crypt', array['text', 'text'], 'extensions.crypt() exists for the password hashes');
select has_table('storage', 'buckets', 'storage.buckets exists for the image spaces');
select has_table('storage', 'objects', 'storage.objects exists for the image policies');
select has_table('cron', 'job', 'cron.job exists for the scheduled tasks');
select has_function('cron', 'schedule', array['text', 'text', 'text'], 'cron.schedule() exists for the scheduled tasks');
select ok(
  exists (select 1 from pg_publication where pubname = 'supabase_realtime'),
  'the supabase_realtime publication exists for the Realtime'
);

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
