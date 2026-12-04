-- FitTogo member data foundation.
-- Safe to apply to the existing Agora Supabase project: all objects remain
-- inside the dedicated fittogo schema. Does not modify Agora public objects.
-- Apply after supabase/schema.sql.

create table if not exists fittogo.assessments (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  answers jsonb not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists assessments_user_created_idx
  on fittogo.assessments (user_id, created_at desc);

create table if not exists fittogo.workout_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  assessment_id uuid references fittogo.assessments(id) on delete set null,
  plan jsonb not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists workout_plans_user_active_idx
  on fittogo.workout_plans (user_id, is_active, created_at desc);

create table if not exists fittogo.meal_plans (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  assessment_id uuid references fittogo.assessments(id) on delete set null,
  plan jsonb not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create index if not exists meal_plans_user_active_idx
  on fittogo.meal_plans (user_id, is_active, created_at desc);

create table if not exists fittogo.progress_entries (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  recorded_on date not null default current_date,
  weight_kg numeric(5,2),
  waist_cm numeric(5,2),
  note text,
  created_at timestamptz not null default now(),
  constraint progress_entries_measurement_check
    check (weight_kg is not null or waist_cm is not null or nullif(trim(note), '') is not null),
  constraint progress_entries_weight_check
    check (weight_kg is null or weight_kg between 20 and 500),
  constraint progress_entries_waist_check
    check (waist_cm is null or waist_cm between 20 and 300)
);

create index if not exists progress_entries_user_date_idx
  on fittogo.progress_entries (user_id, recorded_on desc);

create or replace function fittogo.has_approved_access()
returns boolean
language sql
stable
security definer
set search_path = ''
as $fittogo$
  select exists (
    select 1
    from fittogo.members m
    where m.user_id = (select auth.uid())
      and m.status = 'approved'
  );
$fittogo$;

revoke all on function fittogo.has_approved_access() from public, anon;
grant execute on function fittogo.has_approved_access() to authenticated;

alter table fittogo.assessments enable row level security;
alter table fittogo.workout_plans enable row level security;
alter table fittogo.meal_plans enable row level security;
alter table fittogo.progress_entries enable row level security;

revoke all on fittogo.assessments, fittogo.workout_plans,
  fittogo.meal_plans, fittogo.progress_entries
  from public, anon, authenticated;

grant select, insert, update, delete on fittogo.assessments,
  fittogo.workout_plans, fittogo.meal_plans, fittogo.progress_entries
  to authenticated;

drop policy if exists "Members manage their own assessments" on fittogo.assessments;
create policy "Members manage their own assessments"
on fittogo.assessments for all to authenticated
using (user_id = (select auth.uid()) and fittogo.has_approved_access())
with check (user_id = (select auth.uid()) and fittogo.has_approved_access());

drop policy if exists "Members manage their own workout plans" on fittogo.workout_plans;
create policy "Members manage their own workout plans"
on fittogo.workout_plans for all to authenticated
using (user_id = (select auth.uid()) and fittogo.has_approved_access())
with check (user_id = (select auth.uid()) and fittogo.has_approved_access());

drop policy if exists "Members manage their own meal plans" on fittogo.meal_plans;
create policy "Members manage their own meal plans"
on fittogo.meal_plans for all to authenticated
using (user_id = (select auth.uid()) and fittogo.has_approved_access())
with check (user_id = (select auth.uid()) and fittogo.has_approved_access());

drop policy if exists "Members manage their own progress" on fittogo.progress_entries;
create policy "Members manage their own progress"
on fittogo.progress_entries for all to authenticated
using (user_id = (select auth.uid()) and fittogo.has_approved_access())
with check (user_id = (select auth.uid()) and fittogo.has_approved_access());

-- Ensure future objects in this schema are not accidentally exposed.
alter default privileges in schema fittogo
  revoke all on tables from public, anon;
