create table public.points_rules (
  id uuid primary key default gen_random_uuid(),
  fuel_id uuid not null references public.fuels (id),
  points_per_liter numeric(12,2) not null check (points_per_liter >= 0),
  effective_from timestamptz not null default now()
);

create index points_rules_fuel_effective_from on public.points_rules (fuel_id, effective_from);

alter table public.points_rules enable row level security;

create function public.is_active_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from users where id = auth.uid() and role = 2 and active
  );
$$;

revoke execute on function public.is_active_admin() from public, anon;
grant execute on function public.is_active_admin() to authenticated;

create function public.save_fuel(
  p_id uuid,
  p_name text,
  p_price_per_liter numeric,
  p_points_per_liter numeric
)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  saved_id uuid;
  previous_points numeric(12,2);
begin
  if not is_active_admin() then
    raise exception 'only an active administrator manages the fuels'
      using errcode = '42501';
  end if;

  if p_id is null then
    insert into fuels (name, price_per_liter, points_per_liter)
    values (p_name, p_price_per_liter, p_points_per_liter)
    returning id into saved_id;
  else
    select points_per_liter into previous_points
    from fuels where id = p_id and deleted_at is null
    for update;

    if not found then
      raise exception 'the fuel does not exist' using errcode = 'P0002';
    end if;

    update fuels
    set name = p_name, price_per_liter = p_price_per_liter, points_per_liter = p_points_per_liter
    where id = p_id
    returning id into saved_id;
  end if;

  if previous_points is distinct from p_points_per_liter::numeric(12,2) then
    insert into points_rules (fuel_id, points_per_liter) values (saved_id, p_points_per_liter);
  end if;

  return saved_id;
end;
$$;

revoke execute on function public.save_fuel(uuid, text, numeric, numeric) from public, anon;
grant execute on function public.save_fuel(uuid, text, numeric, numeric) to authenticated;

grant update (deleted_at) on public.fuels to authenticated;

create policy "administrators delete fuels" on public.fuels
  for update to authenticated using (public.is_active_admin()) with check (public.is_active_admin());
