-- Read only. Each boolean should be true immediately after migration 08.
select
 exists(select 1 from public.wr_policy_versions where privacy_version='1.1' and terms_version='1.1') as policies_current,
 exists(select 1 from public.wr_founder f join public.wr_creators c using(user_id) join public.wr_roles r using(user_id) where c.active and r.division='worldroot' and r.role='administrator') as founder_intact,
 (select count(*) from public.wr_worlds where slug in ('mythgraven','aeridane') and listing_status='published')=2 as seed_worlds_ready,
 exists(select 1 from public.wr_worlds w join public.wr_worlds p on p.id=w.parent_id where w.slug='aeridane' and p.slug='mythgraven') as hierarchy_ready,
 to_regprocedure('public.wr_project_save(uuid,text,text,text,text,date,integer,boolean,uuid)') is not null as project_studio_ready,
 to_regprocedure('public.wr_world_save(uuid,text,text,text,text,text,text,text,uuid)') is not null as world_studio_ready,
 has_function_privilege('authenticated','public.wr_admin_snapshot()','EXECUTE') and not has_function_privilege('anon','public.wr_admin_snapshot()','EXECUTE') as admin_rpc_private,
 has_function_privilege('anon','public.wr_public_worlds()','EXECUTE') and not has_function_privilege('anon','public.wr_world_list()','EXECUTE') as public_projection_ready,
 not has_table_privilege('anon','public.wr_worlds','SELECT') and not has_table_privilege('authenticated','public.wr_worlds','SELECT') as worlds_table_private,
 not has_table_privilege('authenticated','public.wr_projects','INSERT') and not has_table_privilege('authenticated','public.wr_projects','UPDATE') and not has_table_privilege('authenticated','public.wr_projects','DELETE') as project_writes_rpc_only,
 exists(select 1 from pg_catalog.pg_class where oid='public.wr_worlds'::regclass and relrowsecurity) as world_rls_enabled,
 position('Account deletion is disabled pending separate security testing' in pg_get_functiondef('public.wr_account_prepare(uuid,text,text)'::regprocedure))>0 as destructive_prepare_disabled;
-- Verify only approved public content is returned. No account emails, private biographies, UUIDs or auth information.
select slug,name,kind,parent_slug from public.wr_public_worlds();
