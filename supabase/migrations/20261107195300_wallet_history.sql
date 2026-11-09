alter table public.wallets
  add constraint wallets_points_not_negative check (points >= 0);

create trigger wallets_touch_updated_at
  before update on public.wallets
  for each row execute function public.touch_updated_at();

create table public.wallet_fuel_volumes (
  wallet_id uuid not null references public.wallets (user_id) on delete cascade,
  fuel_id uuid not null references public.fuels (id),
  liters numeric(12,2) not null default 0 check (liters >= 0),
  updated_at timestamptz not null default now(),
  primary key (wallet_id, fuel_id)
);

create trigger wallet_fuel_volumes_touch_updated_at
  before update on public.wallet_fuel_volumes
  for each row execute function public.touch_updated_at();

create table public.wallet_transactions (
  id uuid primary key default gen_random_uuid(),
  wallet_id uuid not null references public.wallets (user_id) on delete cascade,
  type smallint not null check (type between 1 and 4),
  points numeric(12,2),
  liters numeric(12,2),
  description text not null,
  refueling_sale_number text,
  discount_id uuid references public.discounts (id),
  redemption_id uuid,
  occurred_at timestamptz not null,
  updated_at timestamptz not null default now()
);

create index wallet_transactions_by_wallet
  on public.wallet_transactions (wallet_id, occurred_at desc);

create trigger wallet_transactions_touch_updated_at
  before update on public.wallet_transactions
  for each row execute function public.touch_updated_at();

alter table public.wallet_fuel_volumes enable row level security;
alter table public.wallet_transactions enable row level security;

grant select on public.wallet_fuel_volumes, public.wallet_transactions to authenticated;

create policy "customers read their own liters" on public.wallet_fuel_volumes
  for select to authenticated using (wallet_id = auth.uid());
create policy "customers read their own history" on public.wallet_transactions
  for select to authenticated using (wallet_id = auth.uid());
