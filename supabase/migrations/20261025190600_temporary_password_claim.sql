create or replace function public.custom_access_token_hook(event jsonb)
returns jsonb
language plpgsql
stable
as $$
declare
  account record;
begin
  select role, temporary_password into account
  from public.users where id = (event ->> 'user_id')::uuid;

  if not found then
    return event;
  end if;

  return jsonb_set(
    jsonb_set(event, '{claims,user_role}', to_jsonb(account.role)),
    '{claims,temporary_password}',
    to_jsonb(account.temporary_password)
  );
end;
$$;
