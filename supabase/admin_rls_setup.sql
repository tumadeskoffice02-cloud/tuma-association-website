-- TUMA Association Supabase security setup
-- Verify the exact table name in Supabase before running.
-- Membership form submits to public."Applications".

alter table public."Applications" enable row level security;

drop policy if exists "TUMA public may submit pending applications" on public."Applications";
create policy "TUMA public may submit pending applications"
on public."Applications" for insert to anon, authenticated
with check (coalesce(status, 'pending') = 'pending');

drop policy if exists "TUMA admins may read applications" on public."Applications";
create policy "TUMA admins may read applications"
on public."Applications" for select to authenticated
using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

drop policy if exists "TUMA admins may update applications" on public."Applications";
create policy "TUMA admins may update applications"
on public."Applications" for update to authenticated
using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
with check ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

grant insert on public."Applications" to anon, authenticated;
grant select, update on public."Applications" to authenticated;

-- Finance ledger schema
create table if not exists public.tuma_finance_records (
  id uuid primary key default gen_random_uuid(),
  transaction_date date not null default current_date,
  transaction_type text not null check (transaction_type in ('income', 'expense')),
  amount numeric(14,2) not null check (amount > 0),
  category text not null,
  description text not null,
  reference text,
  created_by uuid references auth.users(id),
  created_at timestamptz not null default now()
);

alter table public.tuma_finance_records enable row level security;

drop policy if exists "TUMA admins can manage finance ledger" on public.tuma_finance_records;
create policy "TUMA admins can manage finance ledger"
on public.tuma_finance_records for all to authenticated
using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
with check ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

grant select, insert, update, delete on public.tuma_finance_records to authenticated;

-- ADMIN ROLE ASSIGNMENT (run separately in Supabase SQL Editor after confirming):
-- update auth.users
-- set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb)
--   || jsonb_build_object('role', 'admin')
-- where lower(email) = lower('tumadeskoffice02@gmail.com');
-- Role must be in server-managed app_metadata, not user_metadata.
-- Never expose the Supabase service_role key in browser code.
