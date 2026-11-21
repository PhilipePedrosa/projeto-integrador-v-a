create table public.redemption_presences (
  token char(24) primary key,
  customer_id uuid not null unique references public.users (id) on delete cascade,
  expires_at timestamptz not null
);

alter table public.redemption_presences enable row level security;
revoke all on public.redemption_presences from anon, authenticated;

create function public.abbreviated_customer_name(p_customer_id uuid)
returns text
language sql
stable
set search_path = public
as $$
  select case person_type
    when 'PJ' then coalesce(nullif(trim(trade_name), ''), legal_name)
    else split_part(trim(name), ' ', 1) || ' '
      || upper(left(regexp_replace(trim(last_name), '^.*\s', ''), 1)) || '.'
  end
  from profiles
  where user_id = p_customer_id;
$$;

revoke execute on function public.abbreviated_customer_name(uuid) from public, anon, authenticated;

create function public.publish_presence()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_token char(24) := left(replace(gen_random_uuid()::text, '-', ''), 24);
begin
  if not exists (select 1 from users where id = auth.uid() and role = 4 and active) then
    raise exception 'only a customer becomes visible for the redemption'
      using errcode = '42501';
  end if;

  delete from redemption_presences where customer_id = auth.uid();
  insert into redemption_presences (token, customer_id, expires_at)
  values (v_token, auth.uid(), now() + interval '10 minutes');

  return jsonb_build_object(
    'token', v_token,
    'name', abbreviated_customer_name(auth.uid()),
    'points', (select points from wallets where user_id = auth.uid())
  );
end;
$$;

create function public.withdraw_presence()
returns void
language sql
security definer
set search_path = public
as $$
  delete from redemption_presences where customer_id = auth.uid();
$$;

revoke execute on function public.publish_presence() from public, anon;
revoke execute on function public.withdraw_presence() from public, anon;
grant execute on function public.publish_presence() to authenticated;
grant execute on function public.withdraw_presence() to authenticated;
