-- Little Us Word Bridge v1. ADDITIVE migration on existing Supabase project.
-- Run this entire short script FIRST. Never rerun the original schema.sql.
-- No service-role key is embedded in the Flutter client.
create table if not exists public.wb_words (
  word text primary key check (word ~ '^[a-z]{3,5}$')
);
create table if not exists public.wb_puzzles (
  id uuid primary key default gen_random_uuid(),
  start_word text not null references public.wb_words(word),
  end_word text not null references public.wb_words(word),
  difficulty text not null check (difficulty in ('easy','medium','hard')),
  optimal_moves integer not null check (optimal_moves between 2 and 10),
  shortest_path text[] not null,
  unique(start_word,end_word),
  check(start_word<>end_word and length(start_word)=length(end_word)),
  check(array_length(shortest_path,1)=optimal_moves+1)
);
create index if not exists wb_puzzles_difficulty on public.wb_puzzles(difficulty);

create table if not exists public.wb_games (
  id uuid primary key default gen_random_uuid(),
  home_id uuid not null references public.homes(id) on delete cascade,
  puzzle_id uuid not null references public.wb_puzzles(id),
  proposed_by uuid not null references auth.users(id),
  requested_mode text not null check (requested_mode in ('mixed','easy','medium','hard')),
  status text not null default 'proposed'
    check (status in ('proposed','active','finished','cancelled')),
  ready_a boolean not null default false,
  ready_b boolean not null default false,
  turn_user uuid references auth.users(id),
  current_word text not null,
  budget integer not null check (budget between 30 and 300 and budget % 3=0),
  requested_budget integer check (requested_budget between 30 and 300 and requested_budget % 3=0),
  budget_requested_by uuid references auth.users(id),
  moves_count integer not null default 0 check (moves_count between 0 and 100),
  spent integer not null default 0 check (spent >= 0 and spent % 3=0),
  seen_a timestamptz,
  seen_b timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  completed_at timestamptz,
  check (spent<=budget)
);
create unique index if not exists wb_one_open_game
  on public.wb_games(home_id) where status in ('proposed','active');
create index if not exists wb_games_home on public.wb_games(home_id,created_at desc);

create table if not exists public.wb_moves (
  id bigint generated always as identity primary key,
  game_id uuid not null references public.wb_games(id) on delete cascade,
  move_number integer not null check(move_number between 1 and 100),
  actor_id uuid not null references auth.users(id),
  from_word text not null references public.wb_words(word),
  to_word text not null references public.wb_words(word),
  heart_cost integer not null default 3 check(heart_cost=3),
  created_at timestamptz not null default now(),
  unique(game_id,move_number),
  unique(game_id,to_word)
);
create index if not exists wb_moves_game on public.wb_moves(game_id,move_number);

alter table public.wb_words enable row level security;
alter table public.wb_puzzles enable row level security;
alter table public.wb_games enable row level security;
alter table public.wb_moves enable row level security;
revoke all on public.wb_words,public.wb_puzzles,public.wb_games,public.wb_moves
  from public,anon,authenticated;
-- Private tables only. Clients interact through narrow SECURITY DEFINER RPCs.
-- Realtime broadcast is a refresh hint only. All state comes from these RPCs.
