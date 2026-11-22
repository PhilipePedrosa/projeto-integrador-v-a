create function public.update_customer_profile(
  p_name text,
  p_last_name text,
  p_phone text,
  p_email text,
  p_postal_code text,
  p_street text,
  p_district text,
  p_city text,
  p_state text
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not exists (select 1 from users where id = auth.uid() and role = 4) then
    raise exception 'only a customer changes the own data' using errcode = '42501';
  end if;

  update auth.users set email = p_email, updated_at = now() where id = auth.uid();

  update profiles
  set name = case when person_type = 'PJ' then name else p_name end,
      last_name = case when person_type = 'PJ' then last_name else p_last_name end,
      phone = p_phone,
      email = p_email,
      postal_code = p_postal_code,
      street = p_street,
      district = p_district,
      city = p_city,
      state = p_state,
      updated_at = now()
  where user_id = auth.uid();
end;
$$;

revoke execute on function public.update_customer_profile(
  text, text, text, text, text, text, text, text, text) from public, anon;
grant execute on function public.update_customer_profile(
  text, text, text, text, text, text, text, text, text) to authenticated;
