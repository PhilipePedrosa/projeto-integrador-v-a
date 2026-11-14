create table public.discount_milestones (
  wallet_id uuid not null references public.wallets (user_id) on delete cascade,
  discount_type_id uuid not null references public.discount_types (id),
  processed_milestones integer not null default 0,
  primary key (wallet_id, discount_type_id)
);

alter table public.discount_milestones enable row level security;

create function public.format_money(p_amount numeric) returns text
language sql
immutable
as $$
  select 'R$ ' || translate(to_char(p_amount, 'FM999,999,990.00'), ',.', '.,');
$$;

create function public.grant_earned_discounts() returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pair record;
  v_milestone integer;
  v_discount_id uuid;
begin
  for v_pair in
    select volumes.wallet_id, types.*, fuels.name as fuel_name,
           floor(volumes.liters / types.milestone_liters)::integer as reached,
           coalesce(milestones.processed_milestones, 0) as processed
    from wallet_fuel_volumes as volumes
    join discount_types as types
      on types.fuel_id = volumes.fuel_id and types.deleted_at is null
    join fuels on fuels.id = types.fuel_id
    left join discount_milestones as milestones
      on milestones.wallet_id = volumes.wallet_id and milestones.discount_type_id = types.id
  loop
    continue when v_pair.reached <= v_pair.processed;

    for v_milestone in v_pair.processed + 1 .. v_pair.reached loop
      exit when v_pair.non_cumulative and exists (
        select 1 from discounts
        where wallet_id = v_pair.wallet_id and discount_type_id = v_pair.id
          and used_at is null and expired_at is null and valid_until > now()
      );

      insert into discounts (wallet_id, discount_type_id, fuel_id, amount, valid_until)
      values (
        v_pair.wallet_id, v_pair.id, v_pair.fuel_id, v_pair.amount,
        now() + make_interval(days => v_pair.validity_days)
      )
      returning id into v_discount_id;

      insert into wallet_transactions (wallet_id, type, description, discount_id, occurred_at)
      values (
        v_pair.wallet_id, 2,
        format_money(v_pair.amount) || ' aos '
          || format_liters(v_pair.milestone_liters * v_milestone) || ' de ' || v_pair.fuel_name,
        v_discount_id, now()
      );
    end loop;

    insert into discount_milestones (wallet_id, discount_type_id, processed_milestones)
    values (v_pair.wallet_id, v_pair.id, v_pair.reached)
    on conflict (wallet_id, discount_type_id)
    do update set processed_milestones = excluded.processed_milestones;
  end loop;
end;
$$;

revoke execute on function public.grant_earned_discounts() from public, anon, authenticated;

create or replace function public.run_weekly_distribution() returns void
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

  perform grant_earned_discounts();
end;
$$;

