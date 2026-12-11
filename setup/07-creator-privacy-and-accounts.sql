-- Worldroot v0.4.3.4. Run after 01,03,04,05,06. Transactional; no existing user data deleted.
-- IMPORTANT: this immediately gates private access. Deploy new website promptly afterward.
begin;
create table public.wr_policy_versions (
 singleton boolean primary key default true check(singleton),
 privacy_version text not null, terms_version text not null
);
insert into public.wr_policy_versions values(true,'1.0','1.0');
create table public.wr_policy_acceptances (
 user_id uuid not null references public.wr_creators(user_id) on delete cascade,
 privacy_version text not null, terms_version text not null,
 accepted_at timestamptz not null default now(),
 adult_attested boolean not null check(adult_attested),
 primary key(user_id,privacy_version,terms_version)
);
create table public.wr_creator_preferences (
 user_id uuid primary key references public.wr_creators(user_id) on delete cascade,
 directory_visible boolean not null default false
);
create table public.wr_deletion_pending (
 user_id uuid primary key references auth.users(id) on delete cascade,
 started_at timestamptz not null default now()
);
alter table public.wr_policy_versions enable row level security;
alter table public.wr_policy_acceptances enable row level security;
alter table public.wr_creator_preferences enable row level security;
alter table public.wr_deletion_pending enable row level security;
revoke all on public.wr_policy_versions,public.wr_policy_acceptances,public.wr_creator_preferences,public.wr_deletion_pending from public,anon,authenticated;
-- All helpers are scoped to the current authenticated user, not arbitrary caller-supplied IDs.
create function public.wr_access_allowed() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.wr_creators c join public.wr_policy_acceptances a using(user_id) cross join public.wr_policy_versions v
 where c.user_id=auth.uid() and c.active and a.privacy_version=v.privacy_version and a.terms_version=v.terms_version
 and not exists(select 1 from public.wr_deletion_pending d where d.user_id=c.user_id));
$$;
create function public.wr_policy_status() returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('active',exists(select 1 from public.wr_creators c where c.user_id=auth.uid() and c.active),
 'accepted',public.wr_access_allowed(),'privacy_version',v.privacy_version,'terms_version',v.terms_version,
 'directory_visible',coalesce((select p.directory_visible from public.wr_creator_preferences p where p.user_id=auth.uid()),false),
 'accepted_at',(select a.accepted_at from public.wr_policy_acceptances a where a.user_id=auth.uid() and a.privacy_version=v.privacy_version and a.terms_version=v.terms_version))
 from public.wr_policy_versions v where auth.uid() is not null;
$$;
create function public.wr_policy_accept(p_privacy text,p_terms text,p_ack boolean,p_agree boolean,p_adult boolean) returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not exists(select 1 from public.wr_creators c where c.user_id=auth.uid() and c.active) or exists(select 1 from public.wr_deletion_pending d where d.user_id=auth.uid()) then raise exception 'Active creator required' using errcode='42501'; end if;
 if p_ack is distinct from true or p_agree is distinct from true or p_adult is distinct from true or not exists(select 1 from public.wr_policy_versions v where v.privacy_version=p_privacy and v.terms_version=p_terms) then raise exception 'Current policies and adult eligibility must be acknowledged'; end if;
 insert into public.wr_policy_acceptances(user_id,privacy_version,terms_version,adult_attested) values(auth.uid(),p_privacy,p_terms,true) on conflict do nothing;
end $$;
create function public.wr_directory_preference(p_visible boolean) returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 if p_visible is null then raise exception 'Visibility choice required'; end if;
 if p_visible and not exists(select 1 from public.wr_creators where user_id=auth.uid() and length(trim(pen_name))>0) then raise exception 'Save a pen name first'; end if;
 insert into public.wr_creator_preferences values(auth.uid(),p_visible) on conflict(user_id) do update set directory_visible=excluded.directory_visible;
end $$;
create function public.wr_directory() returns table(creator_id uuid,pen_name text,biography text,has_photo boolean) language plpgsql stable security definer set search_path='' as $$
begin
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 return query select c.user_id,c.pen_name,c.biography,exists(select 1 from storage.objects o where o.bucket_id='wr-creator-avatars' and o.name=c.user_id::text||'/avatar')
 from public.wr_creators c join public.wr_creator_preferences p using(user_id) join public.wr_policy_acceptances a using(user_id) cross join public.wr_policy_versions v
 where c.active and p.directory_visible and length(trim(c.pen_name))>0 and a.privacy_version=v.privacy_version and a.terms_version=v.terms_version
 and not exists(select 1 from public.wr_deletion_pending d where d.user_id=c.user_id) order by lower(c.pen_name),c.user_id;
end $$;
-- Keep the pre-existing founder check, adding mandatory policy acknowledgement.
create or replace function public.wr_admin_assert() returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.wr_access_allowed() or not exists(select 1 from public.wr_founder f join public.wr_creators c using(user_id) join public.wr_roles r using(user_id) where f.user_id=auth.uid() and c.active and r.division='worldroot' and r.role='administrator') then raise exception 'Founder access and current policies required' using errcode='42501'; end if;
end $$;
create function public.wr_admin_profile(p_user_id uuid) returns jsonb language plpgsql stable security definer set search_path='' as $$
declare result jsonb;
begin
 perform public.wr_admin_assert();
 select jsonb_build_object('user_id',u.id,'email',u.email,'created_at',u.created_at,'invited_at',u.invited_at,'email_confirmed_at',u.email_confirmed_at,'last_sign_in_at',u.last_sign_in_at,
 'profile',case when c.user_id is null then null else jsonb_build_object('display_name',c.display_name,'pen_name',c.pen_name,'pronouns',c.pronouns,'headline',c.headline,'creative_focus',c.creative_focus,'biography',c.biography,'website_url',c.website_url,'portfolio_url',c.portfolio_url,'active',c.active) end,
 'directory_visible',coalesce(p.directory_visible,false),
 'accepted_at',(select a.accepted_at from public.wr_policy_acceptances a cross join public.wr_policy_versions v where a.user_id=u.id and a.privacy_version=v.privacy_version and a.terms_version=v.terms_version),
 'has_photo',exists(select 1 from storage.objects o where o.bucket_id='wr-creator-avatars' and o.name=u.id::text||'/avatar'),
 'deletion_pending',exists(select 1 from public.wr_deletion_pending d where d.user_id=u.id),
 'project_count',(select count(*) from public.wr_project_members m where m.user_id=u.id)) into result
 from auth.users u left join public.wr_creators c on c.user_id=u.id left join public.wr_creator_preferences p on p.user_id=u.id where u.id=p_user_id;
 if result is null then raise exception 'Creator not found'; end if; return result;
end $$;
-- Avatar proxy uses this authorization before accessing the private bucket with a service key.
create function public.wr_avatar_access(p_user_id uuid) returns boolean language plpgsql stable security definer set search_path='' as $$
begin
 if not public.wr_access_allowed() then return false; end if;
 if p_user_id=auth.uid() then return true; end if;
 if exists(select 1 from public.wr_founder f join public.wr_roles r using(user_id) where f.user_id=auth.uid() and r.division='worldroot' and r.role='administrator') then return exists(select 1 from auth.users u where u.id=p_user_id); end if;
 return exists(select 1 from public.wr_directory() d where d.creator_id=p_user_id and d.has_photo);
end $$;
-- Account cleanup starts by deactivating access. A failed cleanup leaves the account inactive for safe retry.
create function public.wr_guard_deletion_pending() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.active and exists(select 1 from public.wr_deletion_pending d where d.user_id=new.user_id) then raise exception 'Account deletion pending'; end if;
 return new;
end $$;
create trigger wr_guard_deletion_pending before insert or update on public.wr_creators for each row execute function public.wr_guard_deletion_pending();
create function public.wr_account_prepare(p_user_id uuid,p_email text,p_action text) returns jsonb language plpgsql security definer set search_path='' as $$
declare u auth.users%rowtype;
begin
 perform public.wr_admin_assert(); perform pg_catalog.pg_advisory_xact_lock(78142204); perform public.wr_admin_assert();
 if p_user_id is null or exists(select 1 from public.wr_founder f where f.user_id=p_user_id) then raise exception 'Founder account protected' using errcode='42501'; end if;
 if p_action is null or p_action not in ('reset','delete','cancel') then raise exception 'Unsupported account action'; end if;
 select * into u from auth.users where id=p_user_id for update;
 if not found or u.email is null or lower(trim(coalesce(p_email,'')))<>lower(u.email) then raise exception 'Account confirmation does not match'; end if;
 if p_action='reset' and exists(select 1 from public.wr_deletion_pending where user_id=p_user_id) then raise exception 'Account deletion pending'; end if;
 if p_action='cancel' and (u.invited_at is null or u.email_confirmed_at is not null or u.last_sign_in_at is not null or exists(select 1 from public.wr_policy_acceptances where user_id=p_user_id) or exists(select 1 from public.wr_creators c where c.user_id=p_user_id and (c.pen_name<>'' or c.biography<>'')) or exists(select 1 from storage.objects o where o.bucket_id='wr-creator-avatars' and o.name=p_user_id::text||'/avatar')) then raise exception 'Invitation no longer unused; review profile before permanent deletion'; end if;
 if p_action in ('delete','cancel') then
  insert into public.wr_deletion_pending(user_id) values(p_user_id) on conflict do nothing;
  update public.wr_creators set active=false where user_id=p_user_id;
 end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'account_'||p_action||'_started',jsonb_build_object('user_id',p_user_id));
 return jsonb_build_object('email',u.email,'user_id',u.id);
end $$;
create function public.wr_account_audit(p_user_id uuid,p_action text,p_outcome text) returns void language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 if p_action is null or p_action not in ('reset','delete','cancel') or p_outcome is null or p_outcome not in ('completed','failed') then raise exception 'Unsupported audit event'; end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'account_'||p_action||'_'||p_outcome,jsonb_build_object('user_id',p_user_id));
end $$;
-- Restrictive policies AND with existing policies; never expand row access.
create policy "WR current policies creator read" on public.wr_creators as restrictive for select to authenticated using ((select public.wr_access_allowed()));
create policy "WR current policies creator edit" on public.wr_creators as restrictive for update to authenticated using ((select public.wr_access_allowed())) with check ((select public.wr_access_allowed()));
create policy "WR current policies roles" on public.wr_roles as restrictive for select to authenticated using ((select public.wr_access_allowed()));
create policy "WR current policies projects" on public.wr_projects as restrictive for select to authenticated using ((select public.wr_access_allowed()));
create policy "WR current policies membership" on public.wr_project_members as restrictive for select to authenticated using ((select public.wr_access_allowed()));
-- Scope restrictive storage rules to this bucket; other buckets unaffected.
create policy "WR current policies avatar read" on storage.objects as restrictive for select to authenticated using (bucket_id<>'wr-creator-avatars' or (select public.wr_access_allowed()));
create policy "WR current policies avatar insert" on storage.objects as restrictive for insert to authenticated with check (bucket_id<>'wr-creator-avatars' or (select public.wr_access_allowed()));
create policy "WR current policies avatar update" on storage.objects as restrictive for update to authenticated using (bucket_id<>'wr-creator-avatars' or (select public.wr_access_allowed())) with check (bucket_id<>'wr-creator-avatars' or (select public.wr_access_allowed()));
create policy "WR current policies avatar delete" on storage.objects as restrictive for delete to authenticated using (bucket_id<>'wr-creator-avatars' or (select public.wr_access_allowed()));
revoke all on function public.wr_access_allowed(),public.wr_policy_status(),public.wr_policy_accept(text,text,boolean,boolean,boolean),public.wr_directory_preference(boolean),public.wr_directory(),public.wr_admin_profile(uuid),public.wr_avatar_access(uuid),public.wr_guard_deletion_pending(),public.wr_account_prepare(uuid,text,text),public.wr_account_audit(uuid,text,text),public.wr_admin_assert() from public,anon,authenticated;
grant execute on function public.wr_access_allowed(),public.wr_policy_status(),public.wr_policy_accept(text,text,boolean,boolean,boolean),public.wr_directory_preference(boolean),public.wr_directory(),public.wr_admin_profile(uuid),public.wr_avatar_access(uuid),public.wr_account_prepare(uuid,text,text),public.wr_account_audit(uuid,text,text) to authenticated;
commit;
