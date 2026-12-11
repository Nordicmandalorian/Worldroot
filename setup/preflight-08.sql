-- Read only. Run BEFORE migration 08. Review every existing global administrator; after accepting v1.1 they will gain company-wide admin access.
select c.user_id,c.display_name,c.active,exists(select 1 from public.wr_founder f where f.user_id=c.user_id) as is_founder
from public.wr_creators c join public.wr_roles r on r.user_id=c.user_id
where r.division='worldroot' and r.role='administrator' order by is_founder desc,c.display_name;
select privacy_version,terms_version from public.wr_policy_versions;
select count(*) as existing_projects from public.wr_projects;
