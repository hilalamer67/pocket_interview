-- Feature 5: the summary of the user's CV (the PDF itself is never stored).
-- RLS (NFR-4): every user reads, writes and deletes only their own row.

create table public.cv_profiles (
  user_id uuid primary key default auth.uid()
    references auth.users (id) on delete cascade,
  file_name text not null check (char_length(file_name) <= 200),
  data jsonb not null,
  updated_at timestamptz not null default now()
);

alter table public.cv_profiles enable row level security;

create policy "Users read their own CV"
  on public.cv_profiles for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users add their own CV"
  on public.cv_profiles for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users update their own CV"
  on public.cv_profiles for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users delete their own CV"
  on public.cv_profiles for delete to authenticated
  using ((select auth.uid()) = user_id);

grant select, insert, update, delete on public.cv_profiles to authenticated;
