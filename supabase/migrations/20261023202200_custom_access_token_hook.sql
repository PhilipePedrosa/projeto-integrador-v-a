create function public.custom_access_token_hook(event jsonb)
returns jsonb
language plpgsql
stable
as $$
declare
  user_role smallint;
begin
  select role into user_role from public.users where id = (event ->> 'user_id')::uuid;

  if user_role is null then
    return event;
  end if;

  return jsonb_set(event, '{claims,user_role}', to_jsonb(user_role));
end;
$$;

grant usage on schema public to supabase_auth_admin;
grant execute on function public.custom_access_token_hook(jsonb) to supabase_auth_admin;
revoke execute on function public.custom_access_token_hook(jsonb) from public, anon, authenticated;

grant select on public.users to supabase_auth_admin;

create policy "Supabase Auth reads the roles" on public.users
  for select to supabase_auth_admin using (true);
