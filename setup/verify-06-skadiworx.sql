-- Read-only: each of the four columns should be true after migration 06.
select
  exists(select 1 from pg_constraint where conrelid='public.wr_roles'::regclass and conname='wr_roles_division_check' and position('skadiworx' in pg_get_constraintdef(oid))>0) as roles_ready,
  exists(select 1 from pg_constraint where conrelid='public.wr_projects'::regclass and conname='wr_projects_division_check' and position('skadiworx' in pg_get_constraintdef(oid))>0) as projects_ready,
  position('skadiworx' in pg_get_functiondef('public.wr_admin_action(text,jsonb)'::regprocedure))>0 as admin_ready,
  position('skadiworx' in pg_get_functiondef('public.wr_admin_finish_invite(uuid,text,text,text,text)'::regprocedure))>0 as invites_ready;
