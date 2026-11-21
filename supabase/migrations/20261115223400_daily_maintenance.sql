create function public.expire_discounts()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_discount record;
begin
  for v_discount in
    update discounts set expired_at = now()
    where used_at is null and expired_at is null and valid_until <= now()
    returning id, wallet_id, fuel_id, amount, valid_until
  loop
    insert into wallet_transactions (wallet_id, type, description, discount_id, occurred_at)
    select v_discount.wallet_id, 3,
      format_money(v_discount.amount) || ' de ' || fuels.name,
      v_discount.id, v_discount.valid_until
    from fuels where fuels.id = v_discount.fuel_id;
  end loop;
end;
$$;

create function public.purge_unlinked_refuelings()
returns void
language sql
security definer
set search_path = public
as $$
  delete from refuelings
  where user_id is null and sold_at < now() - interval '5 years';
$$;

revoke execute on function public.expire_discounts() from public, anon, authenticated;
revoke execute on function public.purge_unlinked_refuelings() from public, anon, authenticated;

select cron.schedule(
  'daily-maintenance',
  '0 3 * * *',
  'select public.expire_discounts(); select public.purge_unlinked_refuelings()'
);
