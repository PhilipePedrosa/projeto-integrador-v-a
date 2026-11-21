begin;
select plan(1);

insert into auth.users (id) values ('c1000000-0000-4000-8000-000000000001');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);

select throws_ok(
  $$insert into public.wallet_transactions (wallet_id, type, points, description, redemption_id, occurred_at)
    values ('c1000000-0000-4000-8000-000000000001', 4, -80, 'Lavagem simples',
      'f0000000-0000-4000-8000-000000000009', now())$$,
  '23503',
  null,
  'a redemption entry of the history points to an existing redemption'
);

select * from finish();
rollback;
