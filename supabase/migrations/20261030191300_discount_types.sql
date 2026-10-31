create table public.discount_types (
  id uuid primary key default gen_random_uuid(),
  fuel_id uuid not null references public.fuels (id),
  amount numeric(12,2) not null check (amount > 0),
  milestone_liters numeric(12,2) not null check (milestone_liters > 0),
  validity_days smallint not null check (validity_days > 0),
  non_cumulative boolean not null default false,
  deleted_at timestamptz,
  updated_at timestamptz not null default now()
);

create trigger discount_types_touch_updated_at
  before update on public.discount_types
  for each row execute function public.touch_updated_at();

create table public.discounts (
  id uuid primary key default gen_random_uuid(),
  wallet_id uuid not null references public.wallets (user_id) on delete cascade,
  discount_type_id uuid not null references public.discount_types (id),
  fuel_id uuid not null references public.fuels (id),
  amount numeric(12,2) not null check (amount > 0),
  earned_at timestamptz not null default now(),
  valid_until timestamptz not null,
  used_at timestamptz,
  expired_at timestamptz,
  updated_at timestamptz not null default now()
);

create trigger discounts_touch_updated_at
  before update on public.discounts
  for each row execute function public.touch_updated_at();

alter table public.discount_types enable row level security;
alter table public.discounts enable row level security;

grant select, insert on public.discount_types to authenticated;
grant update (fuel_id, amount, milestone_liters, validity_days, non_cumulative, deleted_at)
  on public.discount_types to authenticated;
grant select on public.discounts to authenticated;

create policy "signed-in users read the types of discount" on public.discount_types
  for select to authenticated using (true);

create policy "administrators register types of discount" on public.discount_types
  for insert to authenticated with check (public.is_active_admin());

create policy "administrators change and delete types of discount" on public.discount_types
  for update to authenticated using (public.is_active_admin()) with check (public.is_active_admin());

create policy "customers read their own discounts" on public.discounts
  for select to authenticated using (wallet_id = auth.uid());
