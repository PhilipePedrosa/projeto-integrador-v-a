create function public.redemptions_by_operator(p_start date, p_end date)
returns table (name text, username text, redemptions integer)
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
    with counts as (
      select operator_id, count(*)::integer as total
      from redemptions
      where status = 2
        and (completed_at at time zone 'America/Sao_Paulo')::date between p_start and p_end
      group by operator_id
    )
    select profiles.name, users.identifier, coalesce(counts.total, 0)
    from users
      join profiles on profiles.user_id = users.id
      left join counts on counts.operator_id = users.id
    where users.role in (2, 3)
      and (users.active or counts.total is not null)
    order by coalesce(counts.total, 0) desc, profiles.name;
end;
$$;

revoke execute on function public.redemptions_by_operator(date, date) from public, anon;
grant execute on function public.redemptions_by_operator(date, date) to authenticated;
