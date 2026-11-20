create function public.abbreviated_operator_name(p_operator_id uuid)
returns text
language sql
stable
set search_path = public
as $$
  select case
    when trim(name) like '% %' then split_part(trim(name), ' ', 1) || ' '
      || upper(left(regexp_replace(trim(name), '^.*\s', ''), 1)) || '.'
    else trim(name)
  end
  from profiles
  where user_id = p_operator_id;
$$;

revoke execute on function public.abbreviated_operator_name(uuid) from public, anon, authenticated;

create function public.redemption_items_summary(p_redemption_id uuid)
returns text
language sql
stable
set search_path = public
as $$
  select string_agg(
    case when quantity > 1 then quantity || '× ' || description else description end,
    ', ' order by product_id is null, description
  )
  from redemption_items
  where redemption_id = p_redemption_id;
$$;

revoke execute on function public.redemption_items_summary(uuid) from public, anon, authenticated;

create function public.redemption_items_json(p_redemption_id uuid)
returns jsonb
language sql
stable
set search_path = public
as $$
  select coalesce(jsonb_agg(
    jsonb_build_object('description', description, 'quantity', quantity, 'points', points)
    order by product_id is null, description
  ), '[]'::jsonb)
  from redemption_items
  where redemption_id = p_redemption_id;
$$;

revoke execute on function public.redemption_items_json(uuid) from public, anon, authenticated;

create function public.redemption_receipt(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'status', 'completed',
    'number', number,
    'completed_at', completed_at,
    'customer', coalesce(abbreviated_customer_name(customer_id), 'Cliente excluído'),
    'operator', abbreviated_operator_name(operator_id),
    'items', redemption_items_json(id),
    'total', total_points
  )
  from redemptions
  where id = p_id
    and status = 2
    and (customer_id = auth.uid() or is_active_operator());
$$;

create function public.redemption_request(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'id', redemptions.id,
    'operator', abbreviated_operator_name(operator_id),
    'items', redemption_items_json(redemptions.id),
    'total', total_points,
    'balance', wallets.points
  )
  from redemptions join wallets on wallets.user_id = redemptions.customer_id
  where redemptions.id = p_id and customer_id = auth.uid() and status = 1;
$$;

create function public.confirm_redemption(p_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_redemption redemptions%rowtype;
  v_points numeric(12,2);
  v_reason text;
begin
  select * into v_redemption from redemptions
  where id = p_id and customer_id = auth.uid() and status = 1
  for update;

  if not found then
    raise exception 'the redemption is not waiting for this customer' using errcode = 'P0002';
  end if;

  select points into v_points from wallets where user_id = auth.uid() for update;

  perform 1 from discounts
  where id in (select discount_id from redemption_items where redemption_id = p_id)
  for update;

  if exists (
    select 1 from redemption_items join discounts on discounts.id = redemption_items.discount_id
    where redemption_items.redemption_id = p_id
      and (discounts.used_at is not null or discounts.expired_at is not null
        or discounts.valid_until <= now())
  ) then
    v_reason := 'expired_discount';
  elsif v_points < v_redemption.total_points then
    v_reason := 'insufficient_points';
  end if;

  if v_reason is not null then
    update redemptions set status = 3, reason = v_reason where id = p_id;

    return jsonb_build_object('status', 'not_completed', 'reason', v_reason);
  end if;

  update wallets set points = points - v_redemption.total_points where user_id = auth.uid();
  update discounts set used_at = now()
  where id in (select discount_id from redemption_items where redemption_id = p_id);
  insert into wallet_transactions (wallet_id, type, points, description, redemption_id, occurred_at)
  values (auth.uid(), 4, -v_redemption.total_points, redemption_items_summary(p_id), p_id, now());
  update redemptions set status = 2, completed_at = now() where id = p_id;
  delete from redemption_presences where customer_id = auth.uid();

  return redemption_receipt(p_id);
end;
$$;

create function public.refuse_redemption(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  update redemptions set status = 4, reason = 'refused'
  where id = p_id and customer_id = auth.uid() and status = 1;

  if not found then
    raise exception 'the redemption is not waiting for this customer' using errcode = 'P0002';
  end if;
end;
$$;

create function public.my_redemptions_today()
returns table (id uuid, customer text, total numeric(12,2), items text, completed_at timestamptz)
language sql
stable
security definer
set search_path = public
as $$
  select redemptions.id,
    coalesce(abbreviated_customer_name(customer_id), 'Cliente excluído'),
    total_points, redemption_items_summary(redemptions.id), redemptions.completed_at
  from redemptions
  where operator_id = auth.uid()
    and status = 2
    and (completed_at at time zone 'America/Sao_Paulo')::date
      = (now() at time zone 'America/Sao_Paulo')::date
  order by completed_at desc;
$$;

revoke execute on function public.redemption_receipt(uuid) from public, anon;
revoke execute on function public.redemption_request(uuid) from public, anon;
revoke execute on function public.confirm_redemption(uuid) from public, anon;
revoke execute on function public.refuse_redemption(uuid) from public, anon;
revoke execute on function public.my_redemptions_today() from public, anon;
grant execute on function public.redemption_receipt(uuid) to authenticated;
grant execute on function public.redemption_request(uuid) to authenticated;
grant execute on function public.confirm_redemption(uuid) to authenticated;
grant execute on function public.refuse_redemption(uuid) to authenticated;
grant execute on function public.my_redemptions_today() to authenticated;
