-- Feature 8: the content manager (PRD section 04, FR-19).
--
-- Who is a manager is kept in app_managers. Nobody reads that table through
-- the API; the app asks is_manager(), which answers only about the caller.
-- A manager edits the general question bank and the notice shown to all
-- users, and sees usage counts. A manager never sees another user's
-- interviews, answers or CV (PRD section 04): the counts are totals only.

create table public.app_managers (
  user_id uuid primary key references auth.users (id) on delete cascade,
  added_at timestamptz not null default now()
);

alter table public.app_managers enable row level security;
-- No policies and no grants: only the functions below (and SQL run by the
-- project owner) can read or change it.
revoke all on public.app_managers from public, anon, authenticated;

create or replace function public.is_manager()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.app_managers m
    where m.user_id = (select auth.uid())
  );
$$;

revoke execute on function public.is_manager() from public, anon;
grant execute on function public.is_manager() to authenticated;

-- General questions that managers add to the interviews (F8-4).
create table public.question_bank (
  id uuid primary key default gen_random_uuid(),
  text text not null check (char_length(btrim(text)) between 10 and 300),
  language text not null check (language in ('he', 'en')),
  category text not null default 'general'
    check (category in ('general', 'professional')),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index question_bank_language_idx
  on public.question_bank (language, active);

alter table public.question_bank enable row level security;

create policy "Users read active questions, managers read all"
  on public.question_bank for select to authenticated
  using (active or (select public.is_manager()));

create policy "Managers add questions"
  on public.question_bank for insert to authenticated
  with check ((select public.is_manager()));

create policy "Managers edit questions"
  on public.question_bank for update to authenticated
  using ((select public.is_manager()))
  with check ((select public.is_manager()));

create policy "Managers delete questions"
  on public.question_bank for delete to authenticated
  using ((select public.is_manager()));

grant select, insert, update, delete on public.question_bank to authenticated;

-- One notice that every signed-in user sees on the home screen (F8-6).
create table public.app_notice (
  id smallint primary key default 1 check (id = 1),
  message text not null default ''
    check (char_length(message) <= 300),
  active boolean not null default false,
  updated_at timestamptz not null default now()
);

insert into public.app_notice (id) values (1);

alter table public.app_notice enable row level security;

create policy "Users read the notice"
  on public.app_notice for select to authenticated
  using (true);

create policy "Managers edit the notice"
  on public.app_notice for update to authenticated
  using ((select public.is_manager()))
  with check ((select public.is_manager()));

grant select, update on public.app_notice to authenticated;

-- Usage totals for the manager's dashboard (F8-2). Counts only: no row of
-- any user leaves the database. Anyone else gets an error.
create or replace function public.manager_stats()
returns json
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_manager() then
    raise exception 'not a manager' using errcode = '42501';
  end if;
  return json_build_object(
    'users', (select count(*) from auth.users),
    'activeUsers7d', (
      select count(distinct user_id) from public.interviews
      where completed_at > now() - interval '7 days'),
    'interviews', (select count(*) from public.interviews),
    'interviews7d', (
      select count(*) from public.interviews
      where completed_at > now() - interval '7 days'),
    'cvProfiles', (select count(*) from public.cv_profiles),
    'activeQuestions', (
      select count(*) from public.question_bank where active)
  );
end;
$$;

revoke execute on function public.manager_stats() from public, anon;
grant execute on function public.manager_stats() to authenticated;
