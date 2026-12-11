-- Read-only installation checks. Run in the Supabase SQL editor after migration 07.
select
 (select privacy_version='1.0' and terms_version='1.0' from public.wr_policy_versions where singleton) as versions_ready,
 to_regprocedure('public.wr_policy_accept(text,text,boolean,boolean,boolean)') is not null as acceptance_ready,
 to_regprocedure('public.wr_directory()') is not null as directory_ready,
 to_regprocedure('public.wr_admin_profile(uuid)') is not null as founder_profile_ready,
 to_regprocedure('public.wr_account_prepare(uuid,text,text)') is not null as account_management_ready,
 (select count(*)=5 from pg_policies where schemaname='public' and policyname like 'WR current policies%') as private_workspace_gates_ready,
 (select count(*)=4 from pg_policies where schemaname='storage' and policyname like 'WR current policies avatar%') as avatar_gates_ready,
 (select not public from storage.buckets where id='wr-creator-avatars') as avatars_private,
 not has_table_privilege('authenticated','public.wr_policy_acceptances','SELECT') as acceptance_table_private,
 not has_function_privilege('anon','public.wr_directory()','EXECUTE') as anonymous_directory_denied;
