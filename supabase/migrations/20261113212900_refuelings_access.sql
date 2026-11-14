grant select on public.refuelings to authenticated;

create policy "customers read their own credited refuelings" on public.refuelings
  for select to authenticated using (user_id = auth.uid() and credited_at is not null);
