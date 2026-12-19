-- GridStock leaderboard setup. Safe to run more than once.
create table if not exists public.players (
  id uuid primary key,
  doc jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.players enable row level security;
grant select, insert, update on public.players to anon, authenticated;
grant delete on public.players to authenticated;

drop policy if exists "players read" on public.players;
create policy "players read" on public.players for select to anon, authenticated using (true);
drop policy if exists "players insert own" on public.players;
create policy "players insert own" on public.players for insert to authenticated with check (auth.uid() = id);
drop policy if exists "players update own" on public.players;
create policy "players update own" on public.players for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "players delete own" on public.players;
create policy "players delete own" on public.players for delete to authenticated using (auth.uid() = id);

-- Full game save per account, so a player can log in on another device. Private to its owner.
create table if not exists public.saves (
  id uuid primary key references auth.users(id) on delete cascade,
  g jsonb not null,
  updated_at timestamptz not null default now()
);
alter table public.saves enable row level security;
grant select, insert, update on public.saves to authenticated;
drop policy if exists "saves read own" on public.saves;
create policy "saves read own" on public.saves for select to authenticated using (auth.uid() = id);
drop policy if exists "saves insert own" on public.saves;
create policy "saves insert own" on public.saves for insert to authenticated with check (auth.uid() = id);
drop policy if exists "saves update own" on public.saves;
create policy "saves update own" on public.saves for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

create table if not exists public.admins (email text primary key);
alter table public.admins enable row level security;
grant select on public.admins to authenticated;
drop policy if exists "admins self" on public.admins;
create policy "admins self" on public.admins for select to authenticated using (lower(email) = lower(auth.jwt() ->> 'email'));

do $$ begin
  alter publication supabase_realtime add table public.players;
exception when duplicate_object then null; end $$;
