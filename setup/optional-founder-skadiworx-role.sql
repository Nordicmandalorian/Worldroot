-- OPTIONAL: run only if you want the protected founder profile to display Skadiworx · Developer.
-- Does not grant additional administrative privileges, change existing roles or transfer projects.
begin;
insert into public.wr_roles(user_id,division,role)
select f.user_id,'skadiworx','developer' from public.wr_founder f
join public.wr_creators c using(user_id) where c.active
on conflict do nothing;
commit;
