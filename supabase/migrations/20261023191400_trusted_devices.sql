create table public.trusted_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  credential_hash text not null unique,
  validated_at timestamptz not null default now(),
  expires_at timestamptz not null
);

alter table public.trusted_devices enable row level security;

grant select, delete on public.trusted_devices to authenticated;

create policy "administrators read their own validated devices" on public.trusted_devices
  for select to authenticated using (user_id = auth.uid());

create policy "administrators end their own validations" on public.trusted_devices
  for delete to authenticated using (user_id = auth.uid());
