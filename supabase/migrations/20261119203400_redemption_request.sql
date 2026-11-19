create table public.redemptions (
  id uuid primary key default gen_random_uuid(),
  number bigint generated always as identity unique,
  customer_id uuid references public.users (id) on delete set null,
  operator_id uuid not null references public.users (id),
  status smallint not null default 1 check (status between 1 and 5),
  reason text,
  total_points numeric(12,2) not null check (total_points >= 0),
  created_at timestamptz not null default now(),
  completed_at timestamptz,
  updated_at timestamptz not null default now()
);

create index redemptions_by_customer on public.redemptions (customer_id, created_at desc);
create index redemptions_by_operator on public.redemptions (operator_id, created_at desc);

create trigger redemptions_touch_updated_at
  before update on public.redemptions
  for each row execute function public.touch_updated_at();

create table public.redemption_items (
  id uuid primary key default gen_random_uuid(),
  redemption_id uuid not null references public.redemptions (id) on delete cascade,
  product_id uuid references public.products (id),
  discount_id uuid references public.discounts (id),
  description text not null,
  quantity integer not null check (quantity > 0),
  points numeric(12,2) not null check (points >= 0),
  check ((product_id is null) <> (discount_id is null))
);

alter table public.redemptions enable row level security;
alter table public.redemption_items enable row level security;

grant select on public.redemptions, public.redemption_items to authenticated;

create policy "customers and operators read the redemptions" on public.redemptions
  for select to authenticated
  using (customer_id = auth.uid() or is_active_operator());

create policy "customers and operators read the items" on public.redemption_items
  for select to authenticated
  using (exists (
    select 1 from redemptions
    where redemptions.id = redemption_items.redemption_id
      and (redemptions.customer_id = auth.uid() or is_active_operator())
  ));

alter publication supabase_realtime add table public.redemptions;

create function public.request_redemption(p_token text, p_items jsonb)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_customer_id uuid;
  v_redemption_id uuid;
  v_item jsonb;
  v_requested integer := jsonb_array_length(p_items);
  v_found integer;
begin
  if not is_active_operator() then
    raise exception 'only an active operator requests a redemption' using errcode = '42501';
  end if;

  select customer_id into v_customer_id
  from redemption_presences
  where token = p_token and expires_at > now();

  if v_customer_id is null then
    raise exception 'the customer is no longer in the screen of the redemption'
      using errcode = 'P0002';
  end if;

  if v_requested = 0 then
    raise exception 'the redemption has no item' using errcode = '22023';
  end if;

  insert into redemptions (customer_id, operator_id, total_points)
  values (v_customer_id, auth.uid(), 0)
  returning id into v_redemption_id;

  insert into redemption_items (redemption_id, product_id, description, quantity, points)
  select v_redemption_id, products.id, products.name, (item ->> 'quantity')::integer,
    products.points_cost
  from jsonb_array_elements(p_items) item
  join products on products.id = (item ->> 'product_id')::uuid
  where products.deleted_at is null and (item ->> 'quantity')::integer > 0;

  insert into redemption_items (redemption_id, discount_id, description, quantity, points)
  select v_redemption_id, discounts.id,
    'Desconto de ' || format_money(discounts.amount) || ', ' || lower(fuels.name), 1, 0
  from jsonb_array_elements(p_items) item
  join discounts on discounts.id = (item ->> 'discount_id')::uuid
  join fuels on fuels.id = discounts.fuel_id
  where discounts.wallet_id = v_customer_id
    and discounts.used_at is null
    and discounts.expired_at is null
    and discounts.valid_until > now();

  select count(*) into v_found from redemption_items where redemption_id = v_redemption_id;

  if v_found <> v_requested then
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

create function public.cancel_redemption(p_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if not is_active_operator() then
    raise exception 'only an active operator cancels a redemption' using errcode = '42501';
  end if;

  update redemptions set status = 5, reason = 'cancelled'
  where id = p_id and status = 1;

  if not found then
    raise exception 'only a pending redemption is cancelled' using errcode = '22023';
  end if;
end;
$$;

revoke execute on function public.request_redemption(text, jsonb) from public, anon;
revoke execute on function public.cancel_redemption(uuid) from public, anon;
grant execute on function public.request_redemption(text, jsonb) to authenticated;
grant execute on function public.cancel_redemption(uuid) to authenticated;
