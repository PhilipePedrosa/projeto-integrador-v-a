create function public.identify_presence(p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_customer_id uuid;
begin
  if not is_active_operator() then
    raise exception 'only an active operator identifies a customer' using errcode = '42501';
  end if;

  select customer_id into v_customer_id
  from redemption_presences
  where token = p_token and expires_at > now();

  if v_customer_id is null then
    return null;
  end if;

  return jsonb_build_object(
    'name', abbreviated_customer_name(v_customer_id),
    'discounts', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', discounts.id,
          'amount', discounts.amount,
          'fuel', fuels.name,
          'valid_until', discounts.valid_until
        )
        order by discounts.valid_until
      )
      from discounts join fuels on fuels.id = discounts.fuel_id
      where discounts.wallet_id = v_customer_id
        and discounts.used_at is null
        and discounts.expired_at is null
        and discounts.valid_until > now()
    ), '[]'::jsonb)
  );
end;
$$;

revoke execute on function public.identify_presence(text) from public, anon;
grant execute on function public.identify_presence(text) to authenticated;
