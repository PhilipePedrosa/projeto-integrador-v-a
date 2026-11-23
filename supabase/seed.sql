-- Test operators for the local stack only. supabase db push never sends this file.
do $$
declare
  operator record;
begin
  for operator in
    select *
    from (values
      ('a0000000-0000-4000-8000-000000000002'::uuid, 'admin', 'Administrador de Teste',
        '11144477735', 2::smallint),
      ('a0000000-0000-4000-8000-000000000003'::uuid, 'frentista', 'Frentista de Teste',
        '12345678909', 3::smallint)
    ) as seed(id, username, name, cpf, role)
    where not exists (select 1 from public.users where identifier = seed.username)
  loop
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, confirmation_token, recovery_token,
      email_change_token_new, email_change, created_at, updated_at
    ) values (
      '00000000-0000-0000-0000-000000000000', operator.id, 'authenticated', 'authenticated',
      operator.username || '@operador.conecta.local',
      extensions.crypt('123123', extensions.gen_salt('bf')), now(),
      '{"provider": "email", "providers": ["email"]}', '{}', '', '', '', '', now(), now()
    );

    insert into auth.identities (
      user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at
    ) values (
      operator.id, operator.id,
      jsonb_build_object(
        'sub', operator.id::text,
        'email', operator.username || '@operador.conecta.local',
        'email_verified', true
      ),
      'email', null, now(), now()
    );

    perform public.create_operator(
      operator.id, operator.username, operator.name, operator.cpf, operator.role
    );
  end loop;
end;
$$;
