-- Worldroot v0.4 founder-only administration. Run after 01 and 03.
-- Review founder UID before running. No auth accounts or existing project data are deleted.
begin;
create table public.wr_founder (
  singleton boolean primary key default true check (singleton),
  user_id uuid not null unique references public.wr_creators(user_id) on delete restrict
);
create table public.wr_admin_log (
  id bigint generated always as identity primary key,
  actor_id uuid not null,
  action text not null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
alter table public.wr_founder enable row level security;
alter table public.wr_admin_log enable row level security;
revoke all on public.wr_founder,public.wr_admin_log from public,anon,authenticated;
revoke all on sequence public.wr_admin_log_id_seq from public,anon,authenticated;
insert into public.wr_founder(user_id) values ('4eece0b2-f29e-4a2e-8722-46bbd8b25c17');
do $$ begin
 if not exists(select 1 from public.wr_founder f join public.wr_creators c using(user_id) join public.wr_roles r using(user_id) where c.active and r.division='worldroot' and r.role='administrator') then
   raise exception 'Founder must be an existing active global administrator';
 end if;
end $$;
create function public.wr_admin_assert() returns void language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or not exists(select 1 from public.wr_founder f join public.wr_creators c using(user_id) join public.wr_roles r using(user_id) where f.user_id=auth.uid() and c.active and r.division='worldroot' and r.role='administrator') then
   raise exception 'Founder access required' using errcode='42501';
 end if;
end $$;
create function public.wr_admin_snapshot() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 return jsonb_build_object(
 'founder_id',auth.uid(),
 'creators',coalesce((select jsonb_agg(jsonb_build_object('user_id',u.id,'email',u.email,'display_name',c.display_name,'active',coalesce(c.active,false),'provisioned',c.user_id is not null,'headline',c.headline,'pen_name',c.pen_name) order by coalesce(c.display_name,u.email)) from auth.users u left join public.wr_creators c on c.user_id=u.id),'[]'::jsonb),
 'roles',coalesce((select jsonb_agg(to_jsonb(r)) from public.wr_roles r),'[]'::jsonb),
 'projects',coalesce((select jsonb_agg(to_jsonb(p) order by p.created_at desc) from public.wr_projects p),'[]'::jsonb),
 'members',coalesce((select jsonb_agg(to_jsonb(m)) from public.wr_project_members m),'[]'::jsonb),
 'activity',coalesce((select jsonb_agg(to_jsonb(l) order by l.id desc) from (select * from public.wr_admin_log order by id desc limit 100) l),'[]'::jsonb));
end $$;
create function public.wr_admin_action(p_action text,p_data jsonb) returns void language plpgsql security definer set search_path='' as $$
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
 if p_action in ('activation','provision','grant_role','revoke_role') and target=auth.uid() then
   raise exception 'Founder account and roles are protected';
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
   if div is null or div not in ('worldroot','publishing','gaming','productions','records','art') or job is null or job not in ('administrator','author','editor','developer','producer','musician','artist','contributor') or (job='administrator' and div<>'worldroot') then raise exception 'Invalid role'; end if;
   if p_action='grant_role' then insert into public.wr_roles(user_id,division,role) values(target,div,job) on conflict do nothing;
   else delete from public.wr_roles where user_id=target and division=div and role=job; end if;
   audit:=jsonb_build_object('user_id',target,'division',div,'role',job);
 when 'create_project','update_project' then
   if p_action='create_project' then
     insert into public.wr_projects(title,division,stage,summary,milestone_date) values(trim(p_data->>'title'),p_data->>'division',trim(p_data->>'stage'),coalesce(p_data->>'summary',''),nullif(p_data->>'milestone_date','')::date) returning id into project;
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
revoke all on function public.wr_admin_assert() from public,anon,authenticated;
revoke all on function public.wr_admin_snapshot() from public,anon,authenticated;
revoke all on function public.wr_admin_action(text,jsonb) from public,anon,authenticated;
grant execute on function public.wr_admin_snapshot(),public.wr_admin_action(text,jsonb) to authenticated;
commit;
