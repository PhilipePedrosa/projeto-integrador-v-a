create function public.assert_active_admin() returns void
language plpgsql
stable
set search_path = public
as $$
begin
  if not is_active_admin() then
    raise exception 'only an active administrator manages the operators'
      using errcode = '42501';
  end if;
end;
$$;

create function public.assert_manageable_operator(p_id uuid) returns void
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform assert_active_admin();

  if p_id = auth.uid() then
    raise exception 'an administrator does not change the own access' using errcode = '22023';
  end if;

  if not exists (select 1 from users where id = p_id and role in (2, 3)) then
    raise exception 'the operator does not exist' using errcode = 'P0002';
  end if;
end;
$$;

create function public.list_operators(p_active boolean)
returns table (
  id uuid,
  username text,
  name text,
  cpf text,
  role smallint,
  active boolean,
  temporary_password boolean,
  created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform assert_active_admin();

  return query
  select users.id, users.identifier, profiles.name, profiles.cpf::text, users.role,
         users.active, users.temporary_password, users.created_at
  from users
  join profiles on profiles.user_id = users.id
  where users.role in (2, 3) and users.active = p_active
  order by profiles.name;
end;
$$;

create function public.update_operator(p_id uuid, p_name text, p_role smallint) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform assert_manageable_operator(p_id);

  if p_role not in (2, 3) then
    raise exception 'an operator is an administrator or an attendant' using errcode = '22023';
  end if;

  update users set role = p_role, updated_at = now() where id = p_id;
  update profiles set name = p_name, updated_at = now() where user_id = p_id;
end;
$$;

create function public.set_operator_active(p_id uuid, p_active boolean) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform assert_manageable_operator(p_id);

  update users set active = p_active, updated_at = now() where id = p_id;

  if not p_active then
    delete from trusted_devices where user_id = p_id;
  end if;
end;
$$;

revoke execute on function public.assert_active_admin() from public, anon;
revoke execute on function public.assert_manageable_operator(uuid) from public, anon;
revoke execute on function public.list_operators(boolean) from public, anon;
revoke execute on function public.update_operator(uuid, text, smallint) from public, anon;
revoke execute on function public.set_operator_active(uuid, boolean) from public, anon;
grant execute on function public.assert_active_admin() to authenticated;
grant execute on function public.assert_manageable_operator(uuid) to authenticated;
grant execute on function public.list_operators(boolean) to authenticated;
grant execute on function public.update_operator(uuid, text, smallint) to authenticated;
grant execute on function public.set_operator_active(uuid, boolean) to authenticated;
