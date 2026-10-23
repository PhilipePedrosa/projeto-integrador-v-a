create table public.login_attempts (
  identifier text primary key,
  attempts smallint not null default 0,
  locked_until timestamptz
);

alter table public.login_attempts enable row level security;

create function public.record_failed_sign_in(p_identifier text)
returns timestamptz
language plpgsql
security definer
set search_path = public
as $$
declare
  counted smallint;
  lock_end timestamptz;
begin
  insert into login_attempts as current (identifier, attempts)
  values (p_identifier, 1)
  on conflict (identifier) do update
    set attempts = current.attempts + 1,
        locked_until = null
  returning attempts into counted;

  if counted >= 5 then
    lock_end := now() + interval '15 minutes';

    update login_attempts set attempts = 0, locked_until = lock_end
    where identifier = p_identifier;
  end if;

  return lock_end;
end;
$$;

revoke execute on function public.record_failed_sign_in(text) from public, anon, authenticated;
grant execute on function public.record_failed_sign_in(text) to service_role;
