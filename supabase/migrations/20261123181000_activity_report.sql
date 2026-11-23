create function public.customer_display_name(p_customer_id uuid)
returns text
language sql
stable
set search_path = public
as $$
  select coalesce(
    (select case person_type
       when 'PJ' then coalesce(nullif(trim(trade_name), ''), legal_name)
       else trim(name) || ' ' || trim(last_name)
     end
     from profiles where user_id = p_customer_id),
    'Cliente excluído'
  );
$$;

revoke execute on function public.customer_display_name(uuid) from public, anon, authenticated;

create function public.activity_report(p_start date, p_end date)
returns table (
  occurred_at timestamptz,
  kind text,
  customer text,
  operator text,
  items text,
  fuel text,
  liters numeric(12,2),
  points numeric(12,2)
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  perform assert_active_admin();

  if p_end < p_start then
    raise exception 'the period ends before it starts' using errcode = '22023';
  end if;

  return query
    select movements.occurred_at, movements.kind, movements.customer, movements.operator,
      movements.items, movements.fuel, movements.liters, movements.points
    from (
      select refuelings.sold_at as occurred_at, 'Abastecimento'::text as kind,
        customer_display_name(refuelings.user_id) as customer, null::text as operator,
        null::text as items, fuels.name as fuel, refuelings.liters, refuelings.points
      from refuelings join fuels on fuels.id = refuelings.fuel_id
      where refuelings.credited_at is not null
      union all
      select redemptions.completed_at, 'Resgate', customer_display_name(redemptions.customer_id),
        profiles.name, redemption_items_summary(redemptions.id), null, null,
        redemptions.total_points
      from redemptions join profiles on profiles.user_id = redemptions.operator_id
      where redemptions.status = 2
    ) movements
    where (movements.occurred_at at time zone 'America/Sao_Paulo')::date between p_start and p_end
    order by movements.occurred_at;
end;
$$;

revoke execute on function public.activity_report(date, date) from public, anon;
grant execute on function public.activity_report(date, date) to authenticated;
