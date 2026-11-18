create function public.is_active_operator()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from users where id = auth.uid() and role in (2, 3) and active
  );
$$;

revoke execute on function public.is_active_operator() from public, anon;
grant execute on function public.is_active_operator() to authenticated;

create function public.redemption_operators()
returns table (id uuid, username text, name text)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not is_active_operator() then
    raise exception 'only an active operator lists the operators of the redemption'
      using errcode = '42501';
  end if;

  return query
    select users.id, users.identifier, profiles.name
    from users join profiles on profiles.user_id = users.id
    where users.role in (2, 3) and users.active
    order by profiles.name;
end;
$$;

revoke execute on function public.redemption_operators() from public, anon;
grant execute on function public.redemption_operators() to authenticated;
