-- FitTogo workout completion history. Isolated to the dedicated fittogo schema.
create table if not exists fittogo.workout_sessions (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
 session_date date not null default current_date,
 workout_name text not null check (char_length(trim(workout_name)) between 1 and 100),
 exercises jsonb not null check (case when jsonb_typeof(exercises)='array' then jsonb_array_length(exercises)>0 else false end),
 notes text check (notes is null or char_length(notes)<=500),
 created_at timestamptz not null default now()
);
create index if not exists workout_sessions_user_date_idx on fittogo.workout_sessions(user_id,session_date desc,created_at desc);
alter table fittogo.workout_sessions enable row level security;
revoke all on fittogo.workout_sessions from public,anon,authenticated;
grant select,insert,delete on fittogo.workout_sessions to authenticated;
drop policy if exists "Members manage their own workout sessions" on fittogo.workout_sessions;
create policy "Members manage their own workout sessions" on fittogo.workout_sessions for all to authenticated
using(user_id=(select auth.uid()) and fittogo.has_approved_access())
with check(user_id=(select auth.uid()) and fittogo.has_approved_access());
