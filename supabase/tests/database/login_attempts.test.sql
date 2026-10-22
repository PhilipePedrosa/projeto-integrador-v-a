begin;
select plan(10);

select has_table('public', 'login_attempts', 'login_attempts exists');

select is(
  (select relrowsecurity from pg_class where oid = 'public.login_attempts'::regclass),
  true,
  'row level security is enabled on login_attempts (RNF09)'
);

select is(
  (select array_agg(record_failed_sign_in('52998224725')) from generate_series(1, 4)),
  array[null, null, null, null]::timestamptz[],
  'the first 4 wrong attempts do not lock the sign-in'
);

select results_eq(
  $$select attempts from login_attempts where identifier = '52998224725'$$,
  $$values (4::smallint)$$,
  'each wrong attempt is counted for the identifier'
);

select is(
  record_failed_sign_in('52998224725'),
  now() + interval '15 minutes',
  'the 5th wrong attempt in a row locks the sign-in for 15 minutes (RN17)'
);

select results_eq(
  $$select attempts from login_attempts where identifier = '52998224725'$$,
  $$values (0::smallint)$$,
  'the count starts again after the lock'
);

select is(
  record_failed_sign_in('19119119100'),
  null,
  'each identifier has its own count'
);

update login_attempts set locked_until = now() - interval '1 minute'
where identifier = '52998224725';

select is(
  record_failed_sign_in('52998224725'),
  null,
  'a wrong attempt after the lock expired starts a new count'
);

set local role authenticated;

select throws_ok(
  $$select * from login_attempts$$,
  '42501',
  null,
  'an authenticated user cannot read the attempts'
);

select throws_ok(
  $$select record_failed_sign_in('52998224725')$$,
  '42501',
  null,
  'an authenticated user cannot count attempts'
);

reset role;

select * from finish();
rollback;
