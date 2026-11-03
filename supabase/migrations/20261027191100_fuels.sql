create function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at := now();

  return new;
end;
$$;

create table public.fuels (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  price_per_liter numeric(12,2) not null check (price_per_liter > 0),
  points_per_liter numeric(12,2) not null check (points_per_liter >= 0),
  deleted_at timestamptz,
  updated_at timestamptz not null default now()
);

create unique index fuels_name_in_use on public.fuels (name) where deleted_at is null;

create trigger fuels_touch_updated_at
  before update on public.fuels
  for each row execute function public.touch_updated_at();

alter table public.fuels enable row level security;

grant select on public.fuels to authenticated;

create policy "signed-in users read the fuels" on public.fuels
  for select to authenticated using (true);
