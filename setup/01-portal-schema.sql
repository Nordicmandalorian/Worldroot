-- Worldroot Creator Portal v0.2 — run once in a NEW Supabase project.
-- No demo accounts, passwords, or private information are included.
-- The browser can only read permitted rows. Administration stays in the trusted Dashboard.
begin;
create table public.wr_creators (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (length(trim(display_name)) between 1 and 120),
  active boolean not null default false,
  created_at timestamptz not null default now()
);
create table public.wr_roles (
  user_id uuid not null references public.wr_creators(user_id) on delete cascade,
  division text not null check (division in ('worldroot','publishing','gaming','productions','records','art')),
  role text not null check (role in ('administrator','author','editor','developer','producer','musician','artist','contributor')),
  primary key(user_id, division, role),
  check (role <> 'administrator' or division = 'worldroot')
);
create table public.wr_projects (
  id uuid primary key default gen_random_uuid(),
  title text not null check (length(trim(title)) between 1 and 200),
  division text not null check (division in ('worldroot','publishing','gaming','productions','records','art')),
  stage text not null default 'Planning' check (length(trim(stage)) between 1 and 100),
  summary text not null default '' check (length(summary) <= 2000),
  milestone_date date,
  created_at timestamptz not null default now()
);
create table public.wr_project_members (
  project_id uuid not null references public.wr_projects(id) on delete cascade,
  user_id uuid not null references public.wr_creators(user_id) on delete cascade,
  primary key(project_id,user_id)
);
create index wr_project_members_user_id_idx on public.wr_project_members(user_id);
alter table public.wr_creators enable row level security;
alter table public.wr_roles enable row level security;
alter table public.wr_projects enable row level security;
alter table public.wr_project_members enable row level security;
revoke all on public.wr_creators,public.wr_roles,public.wr_projects,public.wr_project_members from public,anon,authenticated;
grant select on public.wr_creators,public.wr_roles,public.wr_projects,public.wr_project_members to authenticated;
create policy "Read own creator profile" on public.wr_creators for select to authenticated using (user_id=(select auth.uid()));
create policy "Read own roles if active" on public.wr_roles for select to authenticated using (
  user_id=(select auth.uid()) and exists (select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active)
);
create policy "Read own memberships if active" on public.wr_project_members for select to authenticated using (
  user_id=(select auth.uid()) and exists (select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active)
);
create policy "Read assigned projects or administrator projects" on public.wr_projects for select to authenticated using (
  exists (select 1 from public.wr_creators c where c.user_id=(select auth.uid()) and c.active)
  and (
    exists (select 1 from public.wr_project_members m where m.project_id=wr_projects.id and m.user_id=(select auth.uid()))
    or exists (select 1 from public.wr_roles r where r.user_id=(select auth.uid()) and r.division='worldroot' and r.role='administrator')
  )
);
-- No browser insert/update/delete grants or policies. Prevent role escalation by clients.
commit;
