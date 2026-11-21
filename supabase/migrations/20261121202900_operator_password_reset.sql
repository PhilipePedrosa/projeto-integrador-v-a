create function public.reset_operator_password(p_id uuid) returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  v_temporary_password constant text := '123123';
begin
  perform assert_manageable_operator(p_id);

  update auth.users
  set encrypted_password = extensions.crypt(v_temporary_password, extensions.gen_salt('bf')),
      updated_at = now()
  where id = p_id;
  update users set temporary_password = true, updated_at = now() where id = p_id;
  delete from trusted_devices where user_id = p_id;
  delete from auth.sessions where user_id = p_id;

  return v_temporary_password;
end;
$$;

revoke execute on function public.reset_operator_password(uuid) from public, anon;
grant execute on function public.reset_operator_password(uuid) to authenticated;
