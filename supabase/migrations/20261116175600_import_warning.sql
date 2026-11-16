create function public.previous_week_imported(p_reference timestamptz default now())
returns boolean
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_week_end timestamptz :=
    date_trunc('week', p_reference at time zone 'America/Sao_Paulo')
      at time zone 'America/Sao_Paulo';
  v_week_start timestamptz := v_week_end - interval '7 days';
begin
  if not is_active_admin() then
    raise exception 'only an active administrator checks the imports' using errcode = '42501';
  end if;

  return exists (
    select 1 from sales_imports
    where period_start < v_week_end and period_end >= v_week_start
  );
end;
$$;

revoke execute on function public.previous_week_imported(timestamptz) from public, anon;
grant execute on function public.previous_week_imported(timestamptz) to authenticated;
