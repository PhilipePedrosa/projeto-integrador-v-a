insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, confirmation_token, recovery_token,
  email_change_token_new, email_change, created_at, updated_at
) values (
  '00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-000000000009',
  'authenticated', 'authenticated', 'posto@conecta.local', '', now(),
  '{"provider": "email", "providers": ["email"]}', '{}', '', '', '', '', now(), now()
);

insert into auth.identities (
  user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
) values (
  'a0000000-0000-4000-8000-000000000009', 'a0000000-0000-4000-8000-000000000009',
  '{"sub": "a0000000-0000-4000-8000-000000000009", "email": "posto@conecta.local", "email_verified": true}',
  'email', null, now(), now()
);

insert into public.users (id, identifier, role)
values ('a0000000-0000-4000-8000-000000000009', '#posto', 5);

create function public.is_counter()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select is_active_operator()
    or exists (select 1 from users where id = auth.uid() and role = 5 and active);
$$;

revoke execute on function public.is_counter() from public, anon;
grant execute on function public.is_counter() to authenticated;

create or replace function public.redemption_operators()
returns table (id uuid, username text, name text)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not is_counter() then
    raise exception 'only an active operator lists the operators of the redemption'
      using errcode = '42501';
  end if;

  return query
    select users.id, users.identifier, profiles.name
    from users join profiles on profiles.user_id = users.id
    where users.role in (2, 3) and users.active
    order by profiles.name;
end;
$$;

create or replace function public.identify_presence(p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_customer_id uuid;
begin
  if not is_counter() then
    raise exception 'only an active operator identifies a customer' using errcode = '42501';
  end if;

  select customer_id into v_customer_id
  from redemption_presences
  where token = p_token and expires_at > now();

  if v_customer_id is null then
    return null;
  end if;

  return jsonb_build_object(
    'name', abbreviated_customer_name(v_customer_id),
    'discounts', coalesce((
      select jsonb_agg(
        jsonb_build_object(
          'id', discounts.id,
          'amount', discounts.amount,
          'fuel', fuels.name,
          'valid_until', discounts.valid_until
        )
        order by discounts.valid_until
      )
      from discounts join fuels on fuels.id = discounts.fuel_id
      where discounts.wallet_id = v_customer_id
        and discounts.used_at is null
        and discounts.expired_at is null
        and discounts.valid_until > now()
    ), '[]'::jsonb)
  );
end;
$$;

create or replace function public.redemption_receipt(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'status', 'completed',
    'number', number,
    'completed_at', completed_at,
    'customer', coalesce(abbreviated_customer_name(customer_id), 'Cliente excluído'),
    'operator', abbreviated_operator_name(operator_id),
    'items', redemption_items_json(id),
    'total', total_points
  )
  from redemptions
  where id = p_id
    and status = 2
    and (customer_id = auth.uid() or is_counter());
$$;

drop policy "customers and operators read the redemptions" on public.redemptions;
drop policy "customers and operators read the items" on public.redemption_items;

create policy "customers and the counter read the redemptions" on public.redemptions
  for select to authenticated
  using (customer_id = auth.uid() or is_counter());

create policy "customers and the counter read the items" on public.redemption_items
  for select to authenticated
  using (exists (
    select 1 from redemptions
    where redemptions.id = redemption_items.redemption_id
      and (redemptions.customer_id = auth.uid() or is_counter())
  ));

create function public.operator_label(p_operator_id uuid)
returns text
language sql
stable
set search_path = public
as $$
  select case
    when (
      select count(*) from users
      where role in (2, 3) and active
        and abbreviated_operator_name(id) = abbreviated_operator_name(p_operator_id)
    ) > 1 then (select identifier from users where id = p_operator_id)
    else abbreviated_operator_name(p_operator_id)
  end;
$$;

revoke execute on function public.operator_label(uuid) from public, anon, authenticated;

create function public.todays_redemptions()
returns table (completed_at timestamptz, customer text, points numeric(12,2), operator text)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if not is_counter() then
    raise exception 'only the station and the operators list the redemptions of the day'
      using errcode = '42501';
  end if;

  return query
    select redemptions.completed_at,
      coalesce(abbreviated_customer_name(redemptions.customer_id), 'Cliente excluído'),
      redemptions.total_points,
      operator_label(redemptions.operator_id)
    from redemptions
    where redemptions.status = 2
      and (redemptions.completed_at at time zone 'America/Sao_Paulo')::date
        = (now() at time zone 'America/Sao_Paulo')::date
    order by redemptions.completed_at desc;
end;
$$;

revoke execute on function public.todays_redemptions() from public, anon;
grant execute on function public.todays_redemptions() to authenticated;
