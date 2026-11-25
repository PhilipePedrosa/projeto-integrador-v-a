begin;
select plan(20);

insert into auth.users (id) values
  ('c1000000-0000-4000-8000-000000000001'),
  ('c2000000-0000-4000-8000-000000000002'),
  ('c3000000-0000-4000-8000-000000000003'),
  ('c4000000-0000-4000-8000-000000000004');
select create_customer('c1000000-0000-4000-8000-000000000001', '52998224725', 'Maria',
  'Souza', '62999998888', 'maria@example.com', '74000000', 'Avenida Goiás',
  'Setor Central', 'Goiânia', 'GO', '1.0', false);
select create_customer('c2000000-0000-4000-8000-000000000002', '87748248800', 'Ricardo',
  'Alves', '62977776666', 'ricardo@example.com', '74000000', 'Rua 2', 'Centro',
  'Goiânia', 'GO', '1.0', false);
select create_operator('c3000000-0000-4000-8000-000000000003', 'joao.frentista', 'João Pereira',
  '11144477735', 3::smallint);
select create_operator('c4000000-0000-4000-8000-000000000004', 'ana.frentista', 'Ana Lima',
  '39053344705', 3::smallint);
insert into products (id, name, image_path, price, points_cost) values
  ('a1000000-0000-4000-8000-000000000001', 'Lavagem simples', 'lavagem.png', 40, 80);
insert into redemption_presences (token, customer_id, expires_at, items) values
  ('aaaaaaaaaaaaaaaaaaaaaaaa', 'c1000000-0000-4000-8000-000000000001', now() + interval '5 minutes',
    '[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1}]'),
  ('bbbbbbbbbbbbbbbbbbbbbbbb', 'c2000000-0000-4000-8000-000000000002', now() - interval '1 minute',
    '[{"product_id": "a1000000-0000-4000-8000-000000000001", "quantity": 1}]');

set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select is(
  pair_presence('aaaaaaaaaaaaaaaaaaaaaaaa') ->> 'name',
  'Maria S.',
  'the operator pairs with the customer and receives the order (HU38 criterion 3)'
);

select results_eq(
  $$select operator_id, acknowledged_at is null from redemption_presences
    where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'$$,
  $$values ('c3000000-0000-4000-8000-000000000003'::uuid, true)$$,
  'the pairing waits for the device of the customer (HU38 criterion 3)'
);

select throws_ok(
  $$select request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  'P0003',
  'only the paired operator sends the order',
  'the server refuses the order before the device of the customer confirms the pairing '
    || '(HU38 criterion 9, RN40A)'
);

select throws_ok(
  $$select pair_presence('bbbbbbbbbbbbbbbbbbbbbbbb')$$,
  'P0002',
  'the customer is no longer in the screen of the redemption',
  'an expired identifier does not pair'
);

select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);

select lives_ok(
  $$select acknowledge_pairing()$$,
  'the device of the customer confirms the pairing (HU38 criterion 4)'
);

select results_eq(
  $$select acknowledged_at is not null, operator_name
    from redemption_presences where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'$$,
  $$values (true, 'João P.'::text)$$,
  'the customer reads the own presence with the paired operator (HU38 criterion 4)'
);

select set_config('request.jwt.claims', '{"sub": "c2000000-0000-4000-8000-000000000002"}', true);

select is_empty(
  $$select 1 from redemption_presences where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'$$,
  'another customer does not read the presence'
);

select set_config('request.jwt.claims', '{"sub": "c4000000-0000-4000-8000-000000000004"}', true);

select throws_ok(
  $$select pair_presence('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  'P0003',
  'the customer is with another operator',
  'a second operator does not pair with a customer who is with another operator '
    || '(HU38 criterion 5, RN40A)'
);

select isnt_empty(
  $$select 1 from redemption_presences where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'$$,
  'the operators read the presences, so that the pairing reaches them by the Realtime'
);

select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select lives_ok(
  $$select request_redemption('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  'the paired operator sends the order after the confirmation of the customer (HU38 criterion 4)'
);

select isnt(
  (select requested_at from redemption_presences where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'),
  null,
  'the presence records the sent order, so that the customer stops watching the silence of the '
    || 'operator while the confirmation is open'
);

reset role;
update redemption_presences set operator_seen_at = now() - interval '5 seconds',
  customer_seen_at = now() - interval '5 seconds';
set local role authenticated;

select lives_ok(
  $$select touch_pairing('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  'the device of the operator tells the server that it is still in the redemption'
);

select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);
select touch_presence();

select results_eq(
  $$select operator_seen_at = now(), customer_seen_at = now() from redemption_presences
    where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'$$,
  $$values (true, true)$$,
  'each device renews the own time of presence every few seconds (RN40A)'
);

reset role;
update redemption_presences set operator_seen_at = now() - interval '11 seconds';
set local role authenticated;
select set_config('request.jwt.claims', '{"sub": "c4000000-0000-4000-8000-000000000004"}', true);

select lives_ok(
  $$select pair_presence('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  'another operator pairs when the previous one is silent for more than 10 seconds '
    || '(HU38 criterion 8, RN40A)'
);

select set_config('request.jwt.claims', '{"sub": "c3000000-0000-4000-8000-000000000003"}', true);

select lives_ok(
  $$select unpair_presence('aaaaaaaaaaaaaaaaaaaaaaaa')$$,
  'an operator who is no longer paired leaves without error'
);

select is(
  (select operator_id from redemption_presences where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'),
  'c4000000-0000-4000-8000-000000000004'::uuid,
  'an operator only undoes the own pairing'
);

select set_config('request.jwt.claims', '{"sub": "c4000000-0000-4000-8000-000000000004"}', true);
select unpair_presence('aaaaaaaaaaaaaaaaaaaaaaaa');

select results_eq(
  $$select operator_id is null and operator_name is null, paired_at is null, acknowledged_at is null
    from redemption_presences where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'$$,
  $$values (true, true, true)$$,
  'the operator who leaves undoes the pairing, and the customer goes back to the search '
    || '(HU38 criterion 7)'
);

select pair_presence('aaaaaaaaaaaaaaaaaaaaaaaa');
select set_config('request.jwt.claims', '{"sub": "c1000000-0000-4000-8000-000000000001"}', true);
select release_pairing();

select is(
  (select operator_id from redemption_presences where token = 'aaaaaaaaaaaaaaaaaaaaaaaa'),
  null,
  'the customer undoes the pairing with a silent operator (HU38 criterion 8)'
);

reset role;

select ok(
  exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime' and tablename = 'redemption_presences'
  ),
  'the presences reach the two devices by the Realtime (RNF21)'
);

select function_returns(
  'public', 'pair_presence', array['text'], 'jsonb',
  'the pairing returns the order of the customer to the operator'
);

select * from finish();
rollback;
