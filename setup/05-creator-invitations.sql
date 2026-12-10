-- Run once after successful v0.4 migration. No existing users/projects are removed.
begin;
create or replace function public.wr_admin_invite_preflight(p_email text) returns void
language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 if p_email is null or length(p_email)>254 or p_email !~ '^[^[:space:]@]+@[^[:space:]@]+[.][^[:space:]@]+$' then raise exception 'Invalid email'; end if;
 if exists(select 1 from auth.users where lower(email)=lower(p_email)) then raise exception 'Account already exists'; end if;
end $$;
create or replace function public.wr_admin_finish_invite(p_user_id uuid,p_email text,p_display_name text,p_division text,p_role text) returns void
language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 perform pg_catalog.pg_advisory_xact_lock(78142204);
 perform public.wr_admin_assert();
 if p_user_id is null or p_user_id=auth.uid() or not exists(select 1 from auth.users where id=p_user_id and lower(email)=lower(p_email) and invited_at is not null) then raise exception 'Invited auth account required'; end if;
 if p_display_name is null or length(trim(p_display_name)) not between 1 and 120 then raise exception 'Invalid name'; end if;
 if p_division is null or p_division not in ('worldroot','publishing','gaming','productions','records','art') or p_role is null or p_role not in ('author','editor','developer','producer','musician','artist','contributor') then raise exception 'Invalid initial role'; end if;
 -- Never overwrite a provisioned creator or elevate someone to administrator through an invite.
 insert into public.wr_creators(user_id,display_name,active) values(p_user_id,trim(p_display_name),true);
 insert into public.wr_roles(user_id,division,role) values(p_user_id,p_division,p_role);
 insert into public.wr_admin_log(actor_id,action,details) values(auth.uid(),'invite_creator',jsonb_build_object('user_id',p_user_id,'division',p_division,'role',p_role));
end $$;
revoke all on function public.wr_admin_invite_preflight(text),public.wr_admin_finish_invite(uuid,text,text,text,text) from public,anon,authenticated;
grant execute on function public.wr_admin_invite_preflight(text),public.wr_admin_finish_invite(uuid,text,text,text,text) to authenticated;
create or replace function public.wr_admin_snapshot() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 perform public.wr_admin_assert();
 return jsonb_build_object(
 'founder_id',auth.uid(),
 'creators',coalesce((select jsonb_agg(jsonb_build_object('user_id',u.id,'email',u.email,'display_name',c.display_name,'active',coalesce(c.active,false),'provisioned',c.user_id is not null,'headline',c.headline,'pen_name',c.pen_name,'invited_at',u.invited_at,'email_confirmed_at',u.email_confirmed_at,'last_sign_in_at',u.last_sign_in_at) order by coalesce(c.display_name,u.email)) from auth.users u left join public.wr_creators c on c.user_id=u.id),'[]'::jsonb),
 'roles',coalesce((select jsonb_agg(to_jsonb(r)) from public.wr_roles r),'[]'::jsonb),
 'projects',coalesce((select jsonb_agg(to_jsonb(p) order by p.created_at desc) from public.wr_projects p),'[]'::jsonb),
 'members',coalesce((select jsonb_agg(to_jsonb(m)) from public.wr_project_members m),'[]'::jsonb),
 'activity',coalesce((select jsonb_agg(to_jsonb(l) order by l.id desc) from (select * from public.wr_admin_log order by id desc limit 100) l),'[]'::jsonb));
end $$;

revoke all on function public.wr_admin_snapshot() from public,anon,authenticated;
grant execute on function public.wr_admin_snapshot() to authenticated;
commit;
