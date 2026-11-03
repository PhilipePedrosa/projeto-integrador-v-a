begin;
select plan(14);

select has_table('public', 'products', 'products exists');

select is(
  (select relrowsecurity from pg_class where oid = 'public.products'::regclass),
  true,
  'row level security is enabled on products (RNF09)'
);

select col_type_is(
  'public', 'products', 'points_cost', 'numeric(12,2)',
  'the points cost has two decimal places (RNF07)'
);

select col_type_is(
  'public', 'products', 'price', 'numeric(12,2)',
  'the price has two decimal places (RNF07)'
);

insert into auth.users (id) values
  ('a1a1a1a1-1111-4111-8111-111111111111'),
  ('b2b2b2b2-2222-4222-8222-222222222222');

insert into users (id, identifier, role) values
  ('a1a1a1a1-1111-4111-8111-111111111111', 'ana', 2),
  ('b2b2b2b2-2222-4222-8222-222222222222', 'bruno', 3);

set local role authenticated;
set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

select lives_ok(
  $$insert into products (id, name, image_path, price, points_cost, updated_at) values
    ('d4d4d4d4-4444-4444-8444-444444444444', 'Boné', 'bone.jpg', 30, 250,
     '2026-10-01 10:00-03')$$,
  'the administrator registers a product with the image, the price and the points cost (RF21)'
);

select throws_ok(
  $$insert into products (name, image_path, price, points_cost) values ('Caneca', 'caneca.jpg', 20, 0)$$,
  '23514',
  null,
  'the points cost is positive'
);

update products set price = 32 where name = 'Boné';

select results_eq(
  $$select price, updated_at = now() from products$$,
  $$values (32.00::numeric(12,2), true)$$,
  'the administrator changes the product, and the change renews the update time'
);

select lives_ok(
  $$insert into storage.objects (bucket_id, name) values ('products', 'caneca.jpg')$$,
  'the administrator uploads the image of a product'
);

set local request.jwt.claims = '{"sub": "b2b2b2b2-2222-4222-8222-222222222222"}';

select throws_ok(
  $$insert into products (name, image_path, price, points_cost) values ('Caneca', 'caneca.jpg', 20, 150)$$,
  '42501',
  null,
  'an attendant cannot register a product'
);

select throws_ok(
  $$insert into storage.objects (bucket_id, name) values ('products', 'forged.jpg')$$,
  '42501',
  null,
  'an attendant cannot upload an image'
);

update products set deleted_at = now();

select results_eq(
  $$select count(*)::int from products where deleted_at is null$$,
  $$values (1)$$,
  'an attendant cannot delete a product'
);

set local request.jwt.claims = '{"sub": "a1a1a1a1-1111-4111-8111-111111111111"}';

update products set deleted_at = now();

set local request.jwt.claims = '{"sub": "b2b2b2b2-2222-4222-8222-222222222222"}';

select results_eq(
  $$select name, deleted_at is not null from products$$,
  $$values ('Boné'::text, true)$$,
  'the deleted product leaves the store and keeps the name for the old redemptions (HU18 criterion 2)'
);

reset role;

select results_eq(
  $$select public from storage.buckets where id = 'products'$$,
  $$values (true)$$,
  'the images of the products are public, for the store'
);

set local role anon;

select throws_ok(
  $$select * from products$$,
  '42501',
  null,
  'nobody signed out reads the products'
);

select * from finish();
rollback;
