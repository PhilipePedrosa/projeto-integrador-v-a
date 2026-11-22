alter table public.redemption_items
  drop constraint redemption_items_check,
  drop constraint redemption_items_discount_id_fkey,
  add constraint redemption_items_one_kind check (product_id is null or discount_id is null),
  add constraint redemption_items_discount_id_fkey
    foreign key (discount_id) references public.discounts (id) on delete set null;
