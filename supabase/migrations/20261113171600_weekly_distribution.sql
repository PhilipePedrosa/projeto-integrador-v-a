do $$
begin
  if not exists (select 1 from pg_namespace where nspname = 'cron') then
    create extension pg_cron;
  end if;
end;
$$;

create function public.format_liters(p_liters numeric) returns text
language sql
immutable
as $$
  select translate(to_char(p_liters, 'FM999,999,990.00'), ',.', '.,') || ' L';
$$;

create function public.run_weekly_distribution() returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_sale record;
  v_points numeric(12,2);
begin
  for v_sale in
    select refuelings.*, fuels.name as fuel_name
    from refuelings
    join users on users.id = refuelings.user_id
    join fuels on fuels.id = refuelings.fuel_id
    where refuelings.credited_at is null
      and users.active
      and refuelings.sold_at >= users.created_at
    order by refuelings.sold_at
    for update of refuelings
  loop
    select round(v_sale.liters * points_per_liter, 2) into v_points
    from points_rules
    where fuel_id = v_sale.fuel_id
    order by effective_from <= v_sale.sold_at desc,
             case when effective_from <= v_sale.sold_at then effective_from end desc,
             effective_from
    limit 1;

    update wallets set points = points + v_points where user_id = v_sale.user_id;

    insert into wallet_fuel_volumes (wallet_id, fuel_id, liters)
    values (v_sale.user_id, v_sale.fuel_id, v_sale.liters)
    on conflict (wallet_id, fuel_id)
    do update set liters = wallet_fuel_volumes.liters + excluded.liters;

    insert into wallet_transactions (
      wallet_id, type, points, liters, description, refueling_sale_number, occurred_at
    )
    values (
      v_sale.user_id, 1, v_points, v_sale.liters,
      v_sale.fuel_name || ', ' || format_liters(v_sale.liters),
      v_sale.sale_number, v_sale.sold_at
    );

    update refuelings set points = v_points, credited_at = now()
    where sale_number = v_sale.sale_number;
  end loop;
end;
$$;

revoke execute on function public.run_weekly_distribution() from public, anon, authenticated;

select cron.schedule(
  'weekly-distribution',
  '0 12 * * 1',
  'select public.run_weekly_distribution()'
);
