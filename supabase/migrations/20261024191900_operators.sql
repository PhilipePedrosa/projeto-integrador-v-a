alter table public.profiles drop constraint profiles_cpf_key;

create unique index profiles_customer_cpf_key on public.profiles (cpf)
  where person_type is not null;

create unique index profiles_operator_cpf_key on public.profiles (cpf)
  where person_type is null;

create function public.create_operator(
  p_user_id uuid,
  p_username text,
  p_name text,
  p_cpf text,
  p_role smallint
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if p_role not in (2, 3) then
    raise exception 'an operator is an administrator or an attendant'
      using errcode = '22023';
  end if;

  insert into users (id, identifier, role, temporary_password)
  values (p_user_id, p_username, p_role, true);

  insert into profiles (user_id, name, cpf) values (p_user_id, p_name, p_cpf);
end;
$$;

revoke execute on function public.create_operator(uuid, text, text, text, smallint)
  from public, anon, authenticated;
grant execute on function public.create_operator(uuid, text, text, text, smallint)
  to service_role;
