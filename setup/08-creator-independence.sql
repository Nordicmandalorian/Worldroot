-- Worldroot v0.4.4: delegated administration, owner-managed projects and worlds.
-- Requires 07. Run ONCE in a maintenance window after reviewing v1.1 policies.
-- No account, project, or creative work is deleted. Policy revision requires renewed acknowledgement.
begin;
do $$ begin
 if not exists(select 1 from public.wr_policy_versions where privacy_version='1.0' and terms_version='1.0') or not exists(select 1 from public.wr_founder) then raise exception 'Expected v0.4.3.4 baseline (policies 1.0)'; end if;
end $$;
create function public.wr_is_admin() returns boolean language sql stable security definer set search_path='' as $$
 select public.wr_access_allowed() and exists(select 1 from public.wr_roles r where r.user_id=auth.uid() and r.division='worldroot' and r.role='administrator');
$$;
create or replace function public.wr_admin_assert() returns void language plpgsql security definer set search_path='' as $$
begin
 if not public.wr_is_admin() then raise exception 'Administrator access and current policies required' using errcode='42501'; end if;
end $$;
-- Independent worlds. No anonymous direct table access. A public listing is an explicit owner request followed by admin approval.
create table public.wr_worlds (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid references public.wr_creators(user_id) on delete set null,
 slug text not null unique default gen_random_uuid()::text check(slug ~ '^[a-z0-9-]+$'),
 parent_id uuid references public.wr_worlds(id) on delete set null,
 name text not null check(length(trim(name)) between 1 and 160),
 kind text not null check(kind in ('Universe','World','Setting','Alternate reality','Other')),
 genre text not null default '' check(length(genre)<=120),
 tagline text not null default '' check(length(tagline)<=240),
 overview text not null default '' check(length(overview)<=5000),
 public_credit text not null default '' check(length(public_credit)<=160),
 development_status text not null default 'Concept' check(development_status in ('Concept','In development','Established','Ongoing')),
 listing_status text not null default 'private' check(listing_status in ('private','pending','published','returned')),
 updated_at timestamptz not null default now(), created_at timestamptz not null default now(),
 check(parent_id is distinct from id)
);
create index wr_worlds_owner_idx on public.wr_worlds(owner_id);
create index wr_worlds_parent_idx on public.wr_worlds(parent_id);
alter table public.wr_worlds enable row level security;
revoke all on public.wr_worlds from public,anon,authenticated;
alter table public.wr_projects add column owner_id uuid references public.wr_creators(user_id) on delete set null,
 add column world_id uuid references public.wr_worlds(id) on delete set null,
 add column progress integer check(progress between 0 and 100),
 add column archived boolean not null default false,
 add column official_status text not null default 'personal' check(official_status in ('personal','pending','official','returned'));
create index wr_projects_owner_idx on public.wr_projects(owner_id);
-- Existing projects were managed by the founder. Retain all current assignments and metadata; do not infer progress or world links.
update public.wr_projects set owner_id=(select user_id from public.wr_founder);
-- Existing public world pages are migrated as already published, without creating duplicate records.
insert into public.wr_worlds(owner_id,slug,name,kind,genre,tagline,overview,public_credit,development_status,listing_status)
select user_id,'mythgraven','Mythgraven','Universe','Fantasy','A shared fantasy setting','Mythgraven is the shared fantasy setting that encompasses the world of Aeridane and connects its stories, tabletop adventures and creative projects. It provides a home for a growing community of storytellers. In development: Adventures in Mythgraven, a collaborative anthology.','','Ongoing','published' from public.wr_founder;
insert into public.wr_worlds(owner_id,slug,parent_id,name,kind,genre,tagline,overview,public_credit,development_status,listing_status)
select user_id,'aeridane',(select id from public.wr_worlds where slug='mythgraven'),'Aeridane','World','Fantasy','A world of kingdoms, magic and conflict','Aeridane is home to the Kingfall Trilogy, where the struggle for Arendath’s independence sets powerful forces in motion. Its expanding lore supports future stories, tabletop adventures and other creative work. Published: Tides of Betrayal. In development: Bastion of Stone and tabletop sourcebooks.','','Ongoing','published' from public.wr_founder;
-- An account removal must never delete worlds or projects. Unowned worlds are withdrawn from public listings.
create function public.wr_world_owner_guard() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if new.owner_id is null then new.listing_status:='private'; end if;
 return new;
end $$;
create trigger wr_world_owner_guard before update on public.wr_worlds for each row execute function public.wr_world_owner_guard();
-- Owner access extends existing project reading; RLS from 07 still requires current policies.
create function public.wr_project_read(p_id uuid) returns boolean language sql stable security definer set search_path='' as $$
 select public.wr_access_allowed() and (public.wr_is_admin() or exists(select 1 from public.wr_projects p where p.id=p_id and p.owner_id=auth.uid()) or exists(select 1 from public.wr_project_members m where m.project_id=p_id and m.user_id=auth.uid()));
$$;
drop policy "Read assigned projects or administrator projects" on public.wr_projects;
create policy "Read owned assigned or admin projects" on public.wr_projects for select to authenticated using(public.wr_project_read(id));
-- All mutations remain RPC-only. Ownership never comes from an arbitrary client-supplied field.
create function public.wr_project_save(p_id uuid,p_title text,p_division text,p_stage text,p_summary text,p_milestone date,p_progress integer,p_archived boolean,p_world_id uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare p public.wr_projects%rowtype; result uuid; is_admin boolean;
begin
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 perform pg_catalog.pg_advisory_xact_lock(78142204);
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 is_admin:=public.wr_is_admin();
 if p_id is not null then
  select * into p from public.wr_projects where id=p_id for update;
  if not found or (not is_admin and p.owner_id is distinct from auth.uid()) then raise exception 'Project owner or administrator required' using errcode='42501'; end if;
 end if;
 if p_division is null or p_division not in ('worldroot','publishing','gaming','productions','records','art','skadiworx') or (not is_admin and (p_division='worldroot' or not exists(select 1 from public.wr_roles r where r.user_id=auth.uid() and r.division=p_division))) then raise exception 'Assigned creative division required' using errcode='42501'; end if;
 if p_world_id is not null and p_world_id is distinct from p.world_id and not exists(select 1 from public.wr_worlds w where w.id=p_world_id and (is_admin or w.owner_id=auth.uid())) then raise exception 'Choose a world you manage' using errcode='42501'; end if;
 if p_id is null then
  insert into public.wr_projects(owner_id,title,division,stage,summary,milestone_date,progress,archived,world_id) values(auth.uid(),trim(p_title),p_division,trim(p_stage),coalesce(p_summary,''),p_milestone,p_progress,p_archived,p_world_id) returning id into result;
 else
  update public.wr_projects set title=trim(p_title),division=p_division,stage=trim(p_stage),summary=coalesce(p_summary,''),milestone_date=p_milestone,progress=p_progress,archived=p_archived,world_id=p_world_id where id=p_id returning id into result;
 end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),case when p_id is null then 'project_owner_create' else 'project_owner_update' end,jsonb_build_object('project_id',result));
 return result;
end $$;
create function public.wr_project_listing(p_id uuid,p_action text) returns void language plpgsql security definer set search_path='' as $$
declare p public.wr_projects%rowtype;
begin
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 perform pg_catalog.pg_advisory_xact_lock(78142204);
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 select * into p from public.wr_projects where id=p_id for update;
 if not found then raise exception 'Project unavailable' using errcode='42501'; end if;
 if p_action='request' and p.owner_id=auth.uid() and p.official_status in ('personal','returned') then update public.wr_projects set official_status='pending' where id=p_id;
 elsif p_action='withdraw' and p.owner_id=auth.uid() and p.official_status='pending' then update public.wr_projects set official_status='personal' where id=p_id;
 elsif public.wr_is_admin() and p_action in ('approve','return') and p.official_status='pending' then update public.wr_projects set official_status=case when p_action='approve' then 'official' else 'returned' end where id=p_id;
 elsif public.wr_is_admin() and p_action='return' and p.official_status='official' then update public.wr_projects set official_status='returned' where id=p_id;
 else raise exception 'Project review action not permitted' using errcode='42501'; end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'project_review_'||p_action,jsonb_build_object('project_id',p_id));
end $$;
-- No private account information is exposed by world lists. Public attribution is separately provided text.
create function public.wr_world_list() returns setof public.wr_worlds language plpgsql stable security definer set search_path='' as $$
begin
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 return query select w.* from public.wr_worlds w where w.owner_id=auth.uid() or public.wr_is_admin() order by lower(w.name),w.id;
end $$;
create function public.wr_world_save(p_id uuid,p_name text,p_kind text,p_genre text,p_tagline text,p_overview text,p_credit text,p_status text,p_parent uuid) returns uuid language plpgsql security definer set search_path='' as $$
declare w public.wr_worlds%rowtype; result uuid; is_admin boolean;
begin
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 perform pg_catalog.pg_advisory_xact_lock(78142204);
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 is_admin:=public.wr_is_admin();
 if p_id is not null then
  select * into w from public.wr_worlds where id=p_id for update;
  if not found or (not is_admin and w.owner_id is distinct from auth.uid()) then raise exception 'World owner or administrator required' using errcode='42501'; end if;
 end if;
 if p_parent is not null then
  if not exists(select 1 from public.wr_worlds x where x.id=p_parent and (is_admin or x.owner_id=auth.uid())) then raise exception 'Choose a parent world you manage' using errcode='42501'; end if;
  if p_id is not null and exists(with recursive parents(id,parent_id) as (select x.id,x.parent_id from public.wr_worlds x where x.id=p_parent union select x.id,x.parent_id from public.wr_worlds x join parents a on x.id=a.parent_id) select 1 from parents where id=p_id) then raise exception 'World hierarchy cannot contain a cycle'; end if;
 end if;
 if p_id is null then
  insert into public.wr_worlds(owner_id,parent_id,name,kind,genre,tagline,overview,public_credit,development_status) values(auth.uid(),p_parent,trim(p_name),p_kind,coalesce(trim(p_genre),''),coalesce(trim(p_tagline),''),coalesce(trim(p_overview),''),coalesce(trim(p_credit),''),p_status) returning id into result;
 else
  -- An edit withdraws the old listing; the owner must explicitly submit the revised text for review again.
  update public.wr_worlds set parent_id=p_parent,name=trim(p_name),kind=p_kind,genre=coalesce(trim(p_genre),''),tagline=coalesce(trim(p_tagline),''),overview=coalesce(trim(p_overview),''),public_credit=coalesce(trim(p_credit),''),development_status=p_status,listing_status='private',updated_at=now() where id=p_id returning id into result;
 end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),case when p_id is null then 'world_create' else 'world_update' end,jsonb_build_object('world_id',result));
 return result;
end $$;
create function public.wr_world_listing(p_id uuid,p_action text) returns void language plpgsql security definer set search_path='' as $$
declare w public.wr_worlds%rowtype;
begin
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 perform pg_catalog.pg_advisory_xact_lock(78142204);
 if not public.wr_access_allowed() then raise exception 'Workspace access required' using errcode='42501'; end if;
 select * into w from public.wr_worlds where id=p_id for update;
 if not found then raise exception 'World unavailable' using errcode='42501'; end if;
 if p_action='request' and w.owner_id=auth.uid() and w.listing_status in ('private','returned') and length(trim(w.overview))>0 then update public.wr_worlds set listing_status='pending' where id=p_id;
 elsif p_action='withdraw' and (w.owner_id=auth.uid() or public.wr_is_admin()) then update public.wr_worlds set listing_status='private' where id=p_id;
 elsif public.wr_is_admin() and p_action in ('approve','return') and w.listing_status='pending' and w.owner_id is not null then update public.wr_worlds set listing_status=case when p_action='approve' then 'published' else 'returned' end where id=p_id;
 else raise exception 'World review action not permitted' using errcode='42501'; end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'world_review_'||p_action,jsonb_build_object('world_id',p_id));
end $$;
create function public.wr_public_worlds() returns table(slug text,name text,kind text,genre text,tagline text,overview text,public_credit text,development_status text,parent_slug text,parent_name text) language sql stable security definer set search_path='' as $$
 select w.slug,w.name,w.kind,w.genre,w.tagline,w.overview,w.public_credit,w.development_status,p.slug,p.name from public.wr_worlds w left join public.wr_worlds p on p.id=w.parent_id and p.listing_status='published' and p.owner_id is not null and not exists(select 1 from public.wr_deletion_pending d where d.user_id=p.owner_id) where w.listing_status='published' and w.owner_id is not null and not exists(select 1 from public.wr_deletion_pending d where d.user_id=w.owner_id) order by case when w.parent_id is null then 0 else 1 end,lower(w.name),w.slug;
$$;
-- Transfer workspace management, not copyright. Explicit administrator action; unpublish transferred world until new manager submits it.
create function public.wr_transfer_workspace(p_kind text,p_id uuid,p_owner uuid) returns void language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert(); perform pg_catalog.pg_advisory_xact_lock(78142204); perform public.wr_admin_assert();
 if p_owner is null or not exists(select 1 from public.wr_creators c where c.user_id=p_owner and c.active and not exists(select 1 from public.wr_deletion_pending d where d.user_id=c.user_id)) then raise exception 'Active creator required'; end if;
 if p_kind='project' then
  update public.wr_projects set owner_id=p_owner where id=p_id and exists(select 1 from public.wr_roles r where r.user_id=p_owner and (r.division=wr_projects.division or (r.division='worldroot' and r.role='administrator')));
 elsif p_kind='world' then update public.wr_worlds set owner_id=p_owner,listing_status='private' where id=p_id;
 else raise exception 'Invalid workspace type'; end if;
 if not found then raise exception 'Workspace not found or creator has no matching division role'; end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'workspace_transfer',jsonb_build_object('kind',p_kind,'id',p_id,'owner_id',p_owner));
end $$;
-- Administrator profile photo access remains private and rechecked by existing Edge Function.
create or replace function public.wr_avatar_access(p_user_id uuid) returns boolean language plpgsql stable security definer set search_path='' as $$
begin
 if not public.wr_access_allowed() then return false; end if;
 if p_user_id=auth.uid() then return true; end if;
 if public.wr_is_admin() then return exists(select 1 from auth.users u where u.id=p_user_id); end if;
 return exists(select 1 from public.wr_directory() d where d.creator_id=p_user_id and d.has_photo);
end $$;

-- Preserve the existing administration workflow; protect the actual founder as well as the acting admin.
create or replace function public.wr_admin_action(p_action text,p_data jsonb) returns void language plpgsql security definer set search_path='' as $$
declare target uuid; project uuid; div text; job text; enabled boolean; audit jsonb;
begin
 perform public.wr_admin_assert();
 -- Serialize admin mutations; only the verified founder may execute them.
 perform pg_catalog.pg_advisory_xact_lock(78142204);
 perform public.wr_admin_assert();
 if p_action in ('provision','activation','grant_role','revoke_role','assign','unassign') then
   target := (p_data->>'user_id')::uuid;
   if target is null then raise exception 'Creator required'; end if;
 end if;
 if p_action in ('activation','provision','grant_role','revoke_role') and (target=auth.uid() or exists(select 1 from public.wr_founder f where f.user_id=target)) then
   raise exception 'Founder and your own administrative account and roles are protected';
 end if;
 case p_action
 when 'provision' then
   if not exists(select 1 from auth.users where id=target) then raise exception 'Create Auth user in Supabase first'; end if;
   insert into public.wr_creators(user_id,display_name,active) values(target,trim(p_data->>'display_name'),false);
   audit:=jsonb_build_object('user_id',target);
 when 'activation' then
   enabled:=(p_data->>'active')::boolean;
   update public.wr_creators set active=enabled where user_id=target;
   if not found then raise exception 'Creator not provisioned'; end if;
   audit:=jsonb_build_object('user_id',target,'active',enabled);
 when 'grant_role','revoke_role' then
   div:=p_data->>'division'; job:=p_data->>'role';
   if div is null or div not in ('worldroot','publishing','gaming','productions','records','art','skadiworx') or job is null or job not in ('administrator','author','editor','developer','producer','musician','artist','contributor') or (job='administrator' and div<>'worldroot') then raise exception 'Invalid role'; end if;
   if p_action='grant_role' then insert into public.wr_roles(user_id,division,role) values(target,div,job) on conflict do nothing;
   else delete from public.wr_roles where user_id=target and division=div and role=job; end if;
   audit:=jsonb_build_object('user_id',target,'division',div,'role',job);
 when 'create_project','update_project' then
   if p_action='create_project' then
     insert into public.wr_projects(owner_id,title,division,stage,summary,milestone_date) values(auth.uid(),trim(p_data->>'title'),p_data->>'division',trim(p_data->>'stage'),coalesce(p_data->>'summary',''),nullif(p_data->>'milestone_date','')::date) returning id into project;
   else
     project:=(p_data->>'project_id')::uuid;
     update public.wr_projects set title=trim(p_data->>'title'),division=p_data->>'division',stage=trim(p_data->>'stage'),summary=coalesce(p_data->>'summary',''),milestone_date=nullif(p_data->>'milestone_date','')::date where id=project;
     if not found then raise exception 'Project not found'; end if;
   end if;
   audit:=jsonb_build_object('project_id',project);
 when 'assign','unassign' then
   project:=(p_data->>'project_id')::uuid;
   if p_action='assign' then
     if not exists(select 1 from public.wr_creators where user_id=target and active) then raise exception 'Creator must be active'; end if;
     insert into public.wr_project_members(project_id,user_id) values(project,target) on conflict do nothing;
   else delete from public.wr_project_members where project_id=project and user_id=target; end if;
   audit:=jsonb_build_object('project_id',project,'user_id',target);
 else raise exception 'Unsupported action';
 end case;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),p_action,audit);
end $$;
create or replace function public.wr_admin_snapshot() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 return jsonb_build_object(
 'founder_id',(select user_id from public.wr_founder),'actor_id',auth.uid(),
 'creators',coalesce((select jsonb_agg(jsonb_build_object('user_id',u.id,'email',u.email,'display_name',c.display_name,'active',coalesce(c.active,false),'provisioned',c.user_id is not null,'headline',c.headline,'pen_name',c.pen_name,'invited_at',u.invited_at,'email_confirmed_at',u.email_confirmed_at,'last_sign_in_at',u.last_sign_in_at) order by coalesce(c.display_name,u.email)) from auth.users u left join public.wr_creators c on c.user_id=u.id),'[]'::jsonb),
 'roles',coalesce((select jsonb_agg(to_jsonb(r)) from public.wr_roles r),'[]'::jsonb),
 'projects',coalesce((select jsonb_agg(to_jsonb(p) order by p.created_at desc) from public.wr_projects p),'[]'::jsonb),
 'members',coalesce((select jsonb_agg(to_jsonb(m)) from public.wr_project_members m),'[]'::jsonb),
 'activity',coalesce((select jsonb_agg(to_jsonb(l) order by l.id desc) from (select * from public.wr_admin_log order by id desc limit 100) l),'[]'::jsonb));
end $$;
create or replace function public.wr_account_prepare(p_user_id uuid,p_email text,p_action text) returns jsonb language plpgsql security definer set search_path='' as $$
declare u auth.users%rowtype;
begin
 perform public.wr_admin_assert(); perform pg_catalog.pg_advisory_xact_lock(78142204); perform public.wr_admin_assert();
 if p_user_id is null or p_user_id=auth.uid() or exists(select 1 from public.wr_founder f where f.user_id=p_user_id) then raise exception 'Founder and acting administrator accounts are protected' using errcode='42501'; end if;
 if p_action is null or p_action not in ('reset','delete','cancel') then raise exception 'Unsupported account action'; end if;
 -- Keep destructive preparation disabled for both founders and delegated admins until a separate secure deletion release.
 if p_action in ('delete','cancel') then raise exception 'Account deletion is disabled pending separate security testing' using errcode='42501'; end if;
 select * into u from auth.users where id=p_user_id for update;
 if not found or u.email is null or lower(trim(coalesce(p_email,'')))<>lower(u.email) then raise exception 'Account confirmation does not match'; end if;
 if p_action='reset' and exists(select 1 from public.wr_deletion_pending where user_id=p_user_id) then raise exception 'Account deletion pending'; end if;
 if p_action='cancel' and (exists(select 1 from public.wr_projects p where p.owner_id=p_user_id) or exists(select 1 from public.wr_worlds w where w.owner_id=p_user_id) or u.invited_at is null or u.email_confirmed_at is not null or u.last_sign_in_at is not null or exists(select 1 from public.wr_policy_acceptances where user_id=p_user_id) or exists(select 1 from public.wr_creators c where c.user_id=p_user_id and (c.pen_name<>'' or c.biography<>'')) or exists(select 1 from storage.objects o where o.bucket_id='wr-creator-avatars' and o.name=p_user_id::text||'/avatar')) then raise exception 'Invitation no longer unused; review profile before permanent deletion'; end if;
 if p_action in ('delete','cancel') then
  insert into public.wr_deletion_pending(user_id) values(p_user_id) on conflict do nothing;
  update public.wr_creators set active=false where user_id=p_user_id;
 end if;
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'account_'||p_action||'_started',jsonb_build_object('user_id',p_user_id));
 return jsonb_build_object('email',u.email,'user_id',u.id);
end $$;
create function public.wr_workspace_owners() returns table(user_id uuid,display_name text) language plpgsql stable security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 return query select c.user_id,c.display_name from public.wr_creators c where c.active and not exists(select 1 from public.wr_deletion_pending d where d.user_id=c.user_id) order by lower(c.display_name),c.user_id;
end $$;
revoke all on function public.wr_workspace_owners() from public,anon,authenticated;
grant execute on function public.wr_workspace_owners() to authenticated;
-- Grants: no default public execution of private RPCs. Existing RPC grants retained/reasserted.
revoke all on function public.wr_is_admin(),public.wr_project_read(uuid),public.wr_project_save(uuid,text,text,text,text,date,integer,boolean,uuid),public.wr_project_listing(uuid,text),public.wr_world_list(),public.wr_world_save(uuid,text,text,text,text,text,text,text,uuid),public.wr_world_listing(uuid,text),public.wr_public_worlds(),public.wr_transfer_workspace(text,uuid,uuid),public.wr_world_owner_guard(),public.wr_admin_assert(),public.wr_admin_action(text,jsonb),public.wr_admin_snapshot(),public.wr_avatar_access(uuid) from public,anon,authenticated;
grant execute on function public.wr_is_admin(),public.wr_project_read(uuid),public.wr_project_save(uuid,text,text,text,text,date,integer,boolean,uuid),public.wr_project_listing(uuid,text),public.wr_world_list(),public.wr_world_save(uuid,text,text,text,text,text,text,text,uuid),public.wr_world_listing(uuid,text),public.wr_transfer_workspace(text,uuid,uuid),public.wr_admin_action(text,jsonb),public.wr_admin_snapshot(),public.wr_avatar_access(uuid) to authenticated;
grant execute on function public.wr_public_worlds() to anon,authenticated;
-- Retain previous acceptance rows; every creator must acknowledge the revised disclosures.
update public.wr_policy_versions set privacy_version='1.1',terms_version='1.1' where singleton;
commit;
