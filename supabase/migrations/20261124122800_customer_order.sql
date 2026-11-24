alter table public.redemption_presences
  add column items jsonb not null default '[]'::jsonb;

create function public.order_items(p_customer_id uuid, p_items jsonb)
returns table (
  product_id uuid,
  discount_id uuid,
  description text,
  quantity integer,
  points numeric(12,2)
)
language sql
stable
security definer
set search_path = public
as $$
  select products.id, null::uuid, products.name, (item ->> 'quantity')::integer,
    products.points_cost
  from jsonb_array_elements(p_items) with ordinality as entry(item, position)
  join products on products.id = (item ->> 'product_id')::uuid
  where products.deleted_at is null and (item ->> 'quantity')::integer > 0
  union all
  select null::uuid, discounts.id,
    'Desconto de ' || format_money(discounts.amount) || ', ' || lower(fuels.name), 1, 0
  from jsonb_array_elements(p_items) with ordinality as entry(item, position)
  join discounts on discounts.id = (item ->> 'discount_id')::uuid
  join fuels on fuels.id = discounts.fuel_id
  where discounts.wallet_id = p_customer_id
    and discounts.used_at is null
    and discounts.expired_at is null
    and discounts.valid_until > now();
$$;

revoke execute on function public.order_items(uuid, jsonb) from public, anon, authenticated;

drop function public.publish_presence();

create function public.publish_presence(p_items jsonb)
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

  if jsonb_array_length(p_items) = 0 then
    raise exception 'the order has no item' using errcode = '22023';
  end if;

  if (select count(*) from order_items(auth.uid(), p_items)) <> jsonb_array_length(p_items) then
    raise exception 'an item of the order is not available' using errcode = '22023';
  end if;

  delete from redemption_presences where customer_id = auth.uid();
  insert into redemption_presences (token, customer_id, expires_at, items)
  values (v_token, auth.uid(), now() + interval '10 minutes', p_items);

  return jsonb_build_object(
    'token', v_token,
    'name', abbreviated_customer_name(auth.uid()),
    'points', (select points from wallets where user_id = auth.uid())
  );
end;
$$;

revoke execute on function public.publish_presence(jsonb) from public, anon;
grant execute on function public.publish_presence(jsonb) to authenticated;

create or replace function public.identify_presence(p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_presence redemption_presences;
begin
  if not is_counter() then
    raise exception 'only an active operator identifies a customer' using errcode = '42501';
  end if;

  select * into v_presence
  from redemption_presences
  where token = p_token and expires_at > now();

  if v_presence.customer_id is null then
    return null;
  end if;

  return (
    select jsonb_build_object(
      'name', abbreviated_customer_name(v_presence.customer_id),
      'items', coalesce(jsonb_agg(
        jsonb_build_object(
          'description', item.description,
          'quantity', item.quantity,
          'points', item.points
        )
      ), '[]'::jsonb),
      'total', coalesce(sum(item.points * item.quantity), 0)
    )
    from order_items(v_presence.customer_id, v_presence.items) item
  );
end;
$$;

drop function public.request_redemption(text, jsonb);

create function public.request_redemption(p_token text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_presence redemption_presences;
  v_redemption_id uuid;
begin
  if not is_active_operator() then
    raise exception 'only an active operator requests a redemption' using errcode = '42501';
  end if;

  select * into v_presence
  from redemption_presences
  where token = p_token and expires_at > now();

  if v_presence.customer_id is null then
    raise exception 'the customer is no longer in the screen of the redemption'
      using errcode = 'P0002';
  end if;

  insert into redemptions (customer_id, operator_id, total_points)
  values (v_presence.customer_id, auth.uid(), 0)
  returning id into v_redemption_id;

  insert into redemption_items (redemption_id, product_id, discount_id, description, quantity, points)
  select v_redemption_id, item.product_id, item.discount_id, item.description, item.quantity,
    item.points
  from order_items(v_presence.customer_id, v_presence.items) item;

  if (select count(*) from redemption_items where redemption_id = v_redemption_id)
     <> jsonb_array_length(v_presence.items) then
    raise exception 'an item of the redemption is not available' using errcode = '22023';
  end if;

  update redemptions
  set total_points = (
    select sum(points * quantity) from redemption_items where redemption_id = v_redemption_id
  )
  where id = v_redemption_id;

  return v_redemption_id;
end;
$$;

revoke execute on function public.request_redemption(text) from public, anon;
grant execute on function public.request_redemption(text) to authenticated;
