alter table public.redemption_presences
  add column operator_id uuid references public.users (id) on delete set null,
  add column operator_name text,
  add column paired_at timestamptz,
  add column acknowledged_at timestamptz,
  add column requested_at timestamptz,
  add column customer_seen_at timestamptz not null default now(),
  add column operator_seen_at timestamptz;

grant select on public.redemption_presences to authenticated;

create policy "customers and the counter read the presences" on public.redemption_presences
  for select to authenticated
  using (customer_id = auth.uid() or is_counter());

alter publication supabase_realtime add table public.redemption_presences;

create function public.pair_presence(p_token text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_presence redemption_presences;
begin
  if not is_active_operator() then
    raise exception 'only an active operator pairs with a customer' using errcode = '42501';
  end if;

  select * into v_presence
  from redemption_presences
  where token = p_token and expires_at > now()
  for update;

  if v_presence.customer_id is null then
    raise exception 'the customer is no longer in the screen of the redemption'
      using errcode = 'P0002';
  end if;

  if v_presence.operator_id is distinct from auth.uid()
     and v_presence.operator_seen_at > now() - interval '10 seconds' then
    raise exception 'the customer is with another operator' using errcode = 'P0003';
  end if;

  update redemption_presences
  set operator_id = auth.uid(),
    operator_name = abbreviated_operator_name(auth.uid()),
    paired_at = now(),
    acknowledged_at = null,
    requested_at = null,
    operator_seen_at = now()
  where token = p_token;

  return identify_presence(p_token);
end;
$$;

create function public.acknowledge_pairing()
returns void
language sql
security definer
set search_path = public
as $$
  update redemption_presences
  set acknowledged_at = now(), customer_seen_at = now()
  where customer_id = auth.uid() and operator_id is not null;
$$;

create function public.release_pairing()
returns void
language sql
security definer
set search_path = public
as $$
  update redemption_presences
  set operator_id = null, operator_name = null, paired_at = null, acknowledged_at = null,
    operator_seen_at = null
  where customer_id = auth.uid();
$$;

create function public.unpair_presence(p_token text)
returns void
language sql
security definer
set search_path = public
as $$
  update redemption_presences
  set operator_id = null, operator_name = null, paired_at = null, acknowledged_at = null,
    operator_seen_at = null
  where token = p_token and operator_id = auth.uid();
$$;

create function public.touch_presence()
returns void
language sql
security definer
set search_path = public
as $$
  update redemption_presences set customer_seen_at = now() where customer_id = auth.uid();
$$;

create function public.touch_pairing(p_token text)
returns void
language sql
security definer
set search_path = public
as $$
  update redemption_presences set operator_seen_at = now()
  where token = p_token and operator_id = auth.uid();
$$;

revoke execute on function public.pair_presence(text) from public, anon;
revoke execute on function public.acknowledge_pairing() from public, anon;
revoke execute on function public.release_pairing() from public, anon;
revoke execute on function public.unpair_presence(text) from public, anon;
revoke execute on function public.touch_presence() from public, anon;
revoke execute on function public.touch_pairing(text) from public, anon;
grant execute on function public.pair_presence(text) to authenticated;
grant execute on function public.acknowledge_pairing() to authenticated;
grant execute on function public.release_pairing() to authenticated;
grant execute on function public.unpair_presence(text) to authenticated;
grant execute on function public.touch_presence() to authenticated;
grant execute on function public.touch_pairing(text) to authenticated;

create or replace function public.request_redemption(p_token text)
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

  if v_presence.operator_id is distinct from auth.uid() or v_presence.acknowledged_at is null then
    raise exception 'only the paired operator sends the order' using errcode = 'P0003';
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

  update redemption_presences set requested_at = now() where token = p_token;

  return v_redemption_id;
end;
$$;
