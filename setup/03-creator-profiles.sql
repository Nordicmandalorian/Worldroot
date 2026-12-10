-- Worldroot v0.3. Run AFTER 01-portal-schema.sql from v0.2.
-- Self-editable profile fields only; roles, activation and memberships stay administrator-controlled.
begin;
alter table public.wr_creators
  add column if not exists pen_name text not null default '' check (length(pen_name)<=120),
  add column if not exists pronouns text not null default '' check (length(pronouns)<=60),
  add column if not exists headline text not null default '' check (length(headline)<=160),
  add column if not exists creative_focus text not null default '' check (length(creative_focus)<=240),
  add column if not exists biography text not null default '' check (length(biography)<=3000),
  add column if not exists website_url text not null default '' check (length(website_url)<=500 and (website_url='' or website_url ~ '^https://[^[:space:]]+$')),
  add column if not exists portfolio_url text not null default '' check (length(portfolio_url)<=500 and (portfolio_url='' or portfolio_url ~ '^https://[^[:space:]]+$'));
revoke update on public.wr_creators from public,anon,authenticated;
grant update(display_name,pen_name,pronouns,headline,creative_focus,biography,website_url,portfolio_url) on public.wr_creators to authenticated;
drop policy if exists "Edit own active creator profile" on public.wr_creators;
create policy "Edit own active creator profile" on public.wr_creators for update to authenticated
  using (user_id=(select auth.uid()) and active)
  with check (user_id=(select auth.uid()) and active);
-- Private avatars: one fixed key per creator. No public listing or cross-account access.
insert into storage.buckets (id,name,public,file_size_limit,allowed_mime_types)
values ('wr-creator-avatars','wr-creator-avatars',false,5242880,array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public=false,file_size_limit=5242880,allowed_mime_types=array['image/jpeg','image/png','image/webp'];
drop policy if exists "WR own avatar read" on storage.objects;
drop policy if exists "WR own avatar insert" on storage.objects;
drop policy if exists "WR own avatar update" on storage.objects;
drop policy if exists "WR own avatar delete" on storage.objects;
create policy "WR own avatar read" on storage.objects for select to authenticated using (
 bucket_id='wr-creator-avatars' and name=(select auth.uid())::text || '/avatar' and
 exists(select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active));
create policy "WR own avatar insert" on storage.objects for insert to authenticated with check (
 bucket_id='wr-creator-avatars' and name=(select auth.uid())::text || '/avatar' and
 exists(select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active));
create policy "WR own avatar update" on storage.objects for update to authenticated using (
 bucket_id='wr-creator-avatars' and name=(select auth.uid())::text || '/avatar' and
 exists(select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active)) with check (
 bucket_id='wr-creator-avatars' and name=(select auth.uid())::text || '/avatar' and
 exists(select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active));
create policy "WR own avatar delete" on storage.objects for delete to authenticated using (
 bucket_id='wr-creator-avatars' and name=(select auth.uid())::text || '/avatar' and
 exists(select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active));
commit;
