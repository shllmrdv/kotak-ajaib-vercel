create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null,
  role text not null default 'student'
    check (role in ('student', 'teacher')),
  teacher_slot text,
  assigned_teacher_slot text not null default 'a',
  created_at timestamptz not null default now(),
  constraint profiles_teacher_slot_check
    check (
      (role = 'student' and teacher_slot is null)
      or (role = 'teacher' and teacher_slot in ('a', 'b', 'c', 'd'))
    ),
  constraint profiles_assigned_teacher_slot_check
    check (assigned_teacher_slot in ('a', 'b', 'c', 'd'))
);

create unique index if not exists profiles_one_teacher_per_slot
  on public.profiles (teacher_slot)
  where role = 'teacher';

create table if not exists public.interest_completion_events (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles (id) on delete cascade,
  completed_at timestamptz not null default now()
);

create index if not exists interest_completion_events_student_time
  on public.interest_completion_events (student_id, completed_at desc);

create or replace function public.handle_new_kotakajaib_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name, role, assigned_teacher_slot)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), 'Siswa'),
    'student',
    'a'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_kotakajaib_auth_user_created on auth.users;
create trigger on_kotakajaib_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_kotakajaib_user();

create or replace function public.current_kotakajaib_teacher_slot()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select p.teacher_slot
  from public.profiles as p
  where p.id = (select auth.uid())
    and p.role = 'teacher'
  limit 1;
$$;

revoke all on function public.current_kotakajaib_teacher_slot() from public;
grant execute on function public.current_kotakajaib_teacher_slot() to authenticated;

alter table public.profiles enable row level security;
alter table public.interest_completion_events enable row level security;

drop policy if exists "profiles_read_self_or_assigned_students" on public.profiles;
create policy "profiles_read_self_or_assigned_students"
  on public.profiles
  for select
  to authenticated
  using (
    id = (select auth.uid())
    or (
      role = 'student'
      and assigned_teacher_slot = public.current_kotakajaib_teacher_slot()
    )
  );

drop policy if exists "students_update_own_profile" on public.profiles;
create policy "students_update_own_profile"
  on public.profiles
  for update
  to authenticated
  using (
    id = (select auth.uid())
    and role = 'student'
  )
  with check (
    id = (select auth.uid())
    and role = 'student'
    and teacher_slot is null
    and assigned_teacher_slot in ('a', 'b', 'c', 'd')
  );

drop policy if exists "students_insert_own_completion" on public.interest_completion_events;
create policy "students_insert_own_completion"
  on public.interest_completion_events
  for insert
  to authenticated
  with check (
    student_id = (select auth.uid())
    and exists (
      select 1
      from public.profiles as p
      where p.id = (select auth.uid())
        and p.role = 'student'
    )
  );

drop policy if exists "students_and_assigned_teachers_read_completions"
  on public.interest_completion_events;
create policy "students_and_assigned_teachers_read_completions"
  on public.interest_completion_events
  for select
  to authenticated
  using (
    student_id = (select auth.uid())
    or exists (
      select 1
      from public.profiles as s
      where s.id = student_id
        and s.role = 'student'
        and s.assigned_teacher_slot = public.current_kotakajaib_teacher_slot()
    )
  );

grant select, update on public.profiles to authenticated;
grant select, insert on public.interest_completion_events to authenticated;
