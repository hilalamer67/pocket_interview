-- Feature 6: finished interviews, one row per interview, per user.
-- RLS (NFR-4): every user reads, writes and deletes only their own rows.

create table public.interviews (
  user_id uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  id text not null check (char_length(id) between 1 and 100),
  completed_at timestamptz not null,
  data jsonb not null,
  created_at timestamptz not null default now(),
  primary key (user_id, id)
);

create index interviews_user_completed_idx
  on public.interviews (user_id, completed_at desc);

alter table public.interviews enable row level security;

create policy "Users read their own interviews"
  on public.interviews for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users add their own interviews"
  on public.interviews for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users update their own interviews"
  on public.interviews for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users delete their own interviews"
  on public.interviews for delete to authenticated
  using ((select auth.uid()) = user_id);

-- The project does not grant API access to new tables automatically,
-- so allow signed-in users only (never anon).
grant select, insert, update, delete on public.interviews to authenticated;
