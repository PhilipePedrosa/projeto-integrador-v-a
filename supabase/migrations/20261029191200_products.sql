create table public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  image_path text not null,
  price numeric(12,2) not null check (price > 0),
  points_cost numeric(12,2) not null check (points_cost > 0),
  deleted_at timestamptz,
  updated_at timestamptz not null default now()
);

create trigger products_touch_updated_at
  before update on public.products
  for each row execute function public.touch_updated_at();

alter table public.products enable row level security;

grant select, insert on public.products to authenticated;
grant update (name, image_path, price, points_cost, deleted_at) on public.products to authenticated;

create policy "signed-in users read the products" on public.products
  for select to authenticated using (true);

create policy "administrators register products" on public.products
  for insert to authenticated with check (public.is_active_admin());

create policy "administrators change and delete products" on public.products
  for update to authenticated using (public.is_active_admin()) with check (public.is_active_admin());

insert into storage.buckets (id, name, public) values ('products', 'products', true)
on conflict (id) do nothing;

create policy "administrators upload the images of the products" on storage.objects
  for insert to authenticated with check (bucket_id = 'products' and public.is_active_admin());
