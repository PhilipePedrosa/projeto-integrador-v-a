alter table public.wallet_transactions
  add constraint wallet_transactions_redemption_id_fkey
  foreign key (redemption_id) references public.redemptions (id);
