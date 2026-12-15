-- TUMA Association Supabase security setup
-- Review the exact table name in Supabase before running this script.
-- Current GitHub membership form submits to public."Applications".

alter table public."Applications" enable row level security;

-- The public membership form may submit applications only in pending status.
drop policy if exists "TUMA public may submit pending applications" on public."Applications";
create policy "TUMA public may submit pending applications"
on public."Applications"
for insert
to anon, authenticated
with check (coalesce(status, 'pending') = 'pending');

-- Only accounts whose server-managed app_metadata role is admin may read applications.
drop policy if exists "TUMA admins may read applications" on public."Applications";
create policy "TUMA admins may read applications"
on public."Applications"
for select
to authenticated
using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

-- Only admins may update applications (for example, to approve a pending member).
drop policy if exists "TUMA admins may update applications" on public."Applications";
create policy "TUMA admins may update applications"
on public."Applications"
for update
to authenticated
using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
with check ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

grant insert on public."Applications" to anon, authenticated;
grant select, update on public."Applications" to authenticated;

-- ADMIN ROLE ASSIGNMENT (run separately after confirming the admin email):
-- Supabase Dashboard > SQL Editor:
-- update auth.users
-- set raw_app_meta_data = coalesce(raw_app_meta_data, '{}'::jsonb)
--   || jsonb_build_object('role', 'admin')
-- where lower(email) = lower('tumadeskoffice02@gmail.com');
--
-- Do NOT assign role using user_metadata: users can edit user_metadata themselves.
-- Admin permissions are enforced by RLS policies above. Never expose service_role key.
