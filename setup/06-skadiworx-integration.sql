-- Worldroot v0.4.3: add Skadiworx to the existing six database division values
-- (Worldroot corporate + five creative divisions). Run after migrations 01, 03, 04, 05.
-- Transactional; no existing rows, user accounts, credentials, RLS policies or projects deleted.
begin;
do $$ begin
  if to_regprocedure('public.wr_admin_action(text,jsonb)') is null
    or to_regprocedure('public.wr_admin_finish_invite(uuid,text,text,text,text)') is null
    or to_regprocedure('public.wr_admin_invite_preflight(text)') is null then
    raise exception 'Install migrations 04 and 05 first';
  end if;
end $$;
-- The original inline CHECK constraints use PostgreSQL's default names.
-- Fail atomically if the baseline constraints are missing rather than silently changing an unknown schema.
alter table public.wr_roles drop constraint wr_roles_division_check;
alter table public.wr_roles add constraint wr_roles_division_check check (division in ('worldroot','publishing','gaming','productions','records','art','skadiworx'));
alter table public.wr_projects drop constraint wr_projects_division_check;
alter table public.wr_projects add constraint wr_projects_division_check check (division in ('worldroot','publishing','gaming','productions','records','art','skadiworx'));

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
   if div is null or div not in ('worldroot','publishing','gaming','productions','records','art','skadiworx') or job is null or job not in ('administrator','author','editor','developer','producer','musician','artist','contributor') or (job='administrator' and div<>'worldroot') then raise exception 'Invalid role'; end if;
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

create or replace function public.wr_admin_finish_invite(p_user_id uuid,p_email text,p_display_name text,p_division text,p_role text) returns void
language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 perform pg_catalog.pg_advisory_xact_lock(78142204);
 perform public.wr_admin_assert();
 if p_user_id is null or p_user_id=auth.uid() or not exists(select 1 from auth.users where id=p_user_id and lower(email)=lower(p_email) and invited_at is not null) then raise exception 'Invited auth account required'; end if;
 if p_display_name is null or length(trim(p_display_name)) not between 1 and 120 then raise exception 'Invalid name'; end if;
 if p_division is null or p_division not in ('worldroot','publishing','gaming','productions','records','art','skadiworx') or p_role is null or p_role not in ('author','editor','developer','producer','musician','artist','contributor') then raise exception 'Invalid initial role'; end if;
 -- Never overwrite a provisioned creator or elevate someone to administrator through an invite.
 insert into public.wr_creators(user_id,display_name,active) values(p_user_id,trim(p_display_name),true);
 insert into public.wr_roles(user_id,division,role) values(p_user_id,p_division,p_role);
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'invite_creator',jsonb_build_object('user_id',p_user_id,'division',p_division,'role',p_role));
end $$;

-- Reassert original restricted RPC grants. Founder checks inside each function are unchanged.
revoke all on function public.wr_admin_action(text,jsonb),public.wr_admin_finish_invite(uuid,text,text,text,text) from public,anon,authenticated;
grant execute on function public.wr_admin_action(text,jsonb),public.wr_admin_finish_invite(uuid,text,text,text,text) to authenticated;
commit;
