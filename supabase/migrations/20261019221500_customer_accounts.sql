create table public.users (
  id uuid primary key references auth.users (id) on delete cascade,
  identifier text not null unique,
  role smallint not null check (role between 1 and 5),
  active boolean not null default true,
  temporary_password boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.profiles (
  user_id uuid primary key references public.users (id) on delete cascade,
  person_type char(2) check (person_type in ('PF', 'PJ')),
  name text,
  last_name text,
  legal_name text,
  trade_name text,
  registration_status text,
  cpf char(11) unique,
  phone text,
  email text,
  postal_code char(8),
  street text,
  district text,
  city text,
  state char(2),
  updated_at timestamptz not null default now()
);

create table public.wallets (
  user_id uuid primary key references public.users (id) on delete cascade,
  points numeric(12, 2) not null default 0,
  updated_at timestamptz not null default now()
);

create table public.terms_acceptances (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  version text not null,
  accepted_at timestamptz not null default now()
);

create table public.marketing_consents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.users (id) on delete cascade,
  granted boolean not null,
  changed_at timestamptz not null default now()
);

alter table public.users enable row level security;
alter table public.profiles enable row level security;
alter table public.wallets enable row level security;
alter table public.terms_acceptances enable row level security;
alter table public.marketing_consents enable row level security;

grant select on public.users, public.profiles, public.wallets,
  public.terms_acceptances, public.marketing_consents to authenticated;

create policy "users read their own user" on public.users
  for select to authenticated using (id = auth.uid());
create policy "users read their own profile" on public.profiles
  for select to authenticated using (user_id = auth.uid());
create policy "users read their own wallet" on public.wallets
  for select to authenticated using (user_id = auth.uid());
create policy "users read their own terms acceptances" on public.terms_acceptances
  for select to authenticated using (user_id = auth.uid());
create policy "users read their own marketing consents" on public.marketing_consents
  for select to authenticated using (user_id = auth.uid());

create function public.create_customer(
  p_user_id uuid,
  p_identifier text,
  p_name text,
  p_last_name text,
  p_phone text,
  p_email text,
  p_postal_code text,
  p_street text,
  p_district text,
  p_city text,
  p_state text,
  p_terms_version text,
  p_marketing_consent boolean
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into users (id, identifier, role)
  values (p_user_id, p_identifier, 4);

  insert into profiles (
    user_id, person_type, name, last_name, phone, email,
    postal_code, street, district, city, state
  )
  values (
    p_user_id, 'PF', p_name, p_last_name, p_phone, p_email,
    p_postal_code, p_street, p_district, p_city, p_state
  );

  insert into wallets (user_id) values (p_user_id);
  insert into terms_acceptances (user_id, version) values (p_user_id, p_terms_version);
  insert into marketing_consents (user_id, granted) values (p_user_id, p_marketing_consent);
end;
$$;

revoke execute on function public.create_customer(
  uuid, text, text, text, text, text, text, text, text, text, text, text, boolean
) from public, anon, authenticated;
grant execute on function public.create_customer(
  uuid, text, text, text, text, text, text, text, text, text, text, text, boolean
) to service_role;
