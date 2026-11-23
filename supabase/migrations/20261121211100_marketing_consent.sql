create function public.marketing_consent() returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select granted from marketing_consents
       where user_id = auth.uid()
       order by changed_at desc
       limit 1),
    false
  );
$$;

create function public.set_marketing_consent(p_granted boolean) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (select 1 from users where id = auth.uid() and role = 4) then
    raise exception 'only a customer records the marketing consent' using errcode = '42501';
  end if;

  insert into marketing_consents (user_id, granted, changed_at)
  values (auth.uid(), p_granted, clock_timestamp());
end;
$$;

revoke execute on function public.marketing_consent() from public, anon;
revoke execute on function public.set_marketing_consent(boolean) from public, anon;
grant execute on function public.marketing_consent() to authenticated;
grant execute on function public.set_marketing_consent(boolean) to authenticated;
