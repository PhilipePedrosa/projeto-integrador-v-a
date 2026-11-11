create table public.sales_imports (
  id uuid primary key default gen_random_uuid(),
  admin_id uuid not null references public.users (id),
  file_name text not null,
  period_start timestamptz not null,
  period_end timestamptz not null,
  eligible_count integer not null,
  uncredited_count integer not null,
  ignored_count integer not null,
  imported_at timestamptz not null default now()
);

create table public.refuelings (
  sale_number text primary key,
  sales_import_id uuid not null references public.sales_imports (id),
  sold_at timestamptz not null,
  document varchar(14) not null,
  fuel_id uuid not null references public.fuels (id),
  liters numeric(12,2) not null check (liters > 0),
  amount numeric(12,2) not null check (amount > 0),
  unit_price numeric(12,2) not null check (unit_price > 0),
  user_id uuid references public.users (id) on delete set null,
  points numeric(12,2),
  credited_at timestamptz,
  updated_at timestamptz not null default now()
);

create index refuelings_by_user on public.refuelings (user_id, sold_at desc);

create trigger refuelings_touch_updated_at
  before update on public.refuelings
  for each row execute function public.touch_updated_at();

alter table public.wallet_transactions
  add constraint wallet_transactions_refueling_fkey
  foreign key (refueling_sale_number) references public.refuelings (sale_number);

alter table public.sales_imports enable row level security;
alter table public.refuelings enable row level security;

grant select on public.sales_imports to authenticated;

create policy "administrators read the imports" on public.sales_imports
  for select to authenticated using (public.is_active_admin());

create function public.import_sales(
  p_admin_id uuid,
  p_file_name text,
  p_rows jsonb
) returns public.sales_imports
language plpgsql
security definer
set search_path = public
as $$
declare
  v_import sales_imports;
  v_row jsonb;
  v_customer users;
  v_sold_at timestamptz;
  v_liters numeric(12,2);
  v_amount numeric(12,2);
begin
  if jsonb_array_length(p_rows) = 0 then
    raise exception 'the spreadsheet has no sale' using errcode = '22023';
  end if;

  insert into sales_imports (
    admin_id, file_name, period_start, period_end,
    eligible_count, uncredited_count, ignored_count
  )
  select p_admin_id, p_file_name, min((row ->> 'sold_at')::timestamptz),
         max((row ->> 'sold_at')::timestamptz), 0, 0, 0
  from jsonb_array_elements(p_rows) as row
  returning * into v_import;

  for v_row in select * from jsonb_array_elements(p_rows) loop
    if v_row ->> 'document' is null
       or exists (select 1 from refuelings where sale_number = v_row ->> 'sale_number') then
      v_import.ignored_count := v_import.ignored_count + 1;
      continue;
    end if;

    v_sold_at := (v_row ->> 'sold_at')::timestamptz;
    v_liters := (v_row ->> 'liters')::numeric;
    v_amount := (v_row ->> 'amount')::numeric;

    select * into v_customer from users
    where identifier = v_row ->> 'document' and role = 4;

    insert into refuelings (
      sale_number, sales_import_id, sold_at, document, fuel_id,
      liters, amount, unit_price, user_id
    )
    values (
      v_row ->> 'sale_number', v_import.id, v_sold_at, v_row ->> 'document',
      (select id from fuels
       where lower(name) = lower(v_row ->> 'fuel') and deleted_at is null),
      v_liters, v_amount,
      coalesce((v_row ->> 'unit_price')::numeric, round(v_amount / v_liters, 2)),
      v_customer.id
    );

    if v_customer.active and v_sold_at >= v_customer.created_at then
      v_import.eligible_count := v_import.eligible_count + 1;
    else
      v_import.uncredited_count := v_import.uncredited_count + 1;
    end if;
  end loop;

  update sales_imports
  set eligible_count = v_import.eligible_count,
      uncredited_count = v_import.uncredited_count,
      ignored_count = v_import.ignored_count
  where id = v_import.id
  returning * into v_import;

  return v_import;
end;
$$;

revoke execute on function public.import_sales(uuid, text, jsonb)
  from public, anon, authenticated;
grant execute on function public.import_sales(uuid, text, jsonb) to service_role;
