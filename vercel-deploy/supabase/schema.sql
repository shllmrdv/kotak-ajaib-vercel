create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  display_name text not null,
  class_name text not null default '',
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

alter table public.profiles
  add column if not exists class_name text not null default '';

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
  insert into public.profiles (id, display_name, class_name, role, assigned_teacher_slot)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), 'Siswa'),
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'class_name'), ''), ''),
    'student',
    case
      when new.raw_user_meta_data ->> 'assigned_teacher_slot' in ('a', 'b', 'c')
        then new.raw_user_meta_data ->> 'assigned_teacher_slot'
      else 'a'
    end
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

create table if not exists public.counseling_appointments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles (id) on delete cascade,
  teacher_slot text not null check (teacher_slot in ('a', 'b', 'c')),
  appointment_date date not null,
  start_time time not null,
  student_phone text not null default '',
  topic text not null,
  note text not null default '',
  status text not null default 'scheduled'
    check (status in ('scheduled', 'completed', 'cancelled')),
  created_at timestamptz not null default now()
);

alter table public.counseling_appointments
  add column if not exists student_phone text not null default '';

create unique index if not exists counseling_appointments_one_active_slot
  on public.counseling_appointments (teacher_slot, appointment_date, start_time)
  where status = 'scheduled';

create index if not exists counseling_appointments_student_time
  on public.counseling_appointments (student_id, appointment_date, start_time);

alter table public.counseling_appointments enable row level security;

drop policy if exists "students_and_assigned_teachers_read_appointments"
  on public.counseling_appointments;
create policy "students_and_assigned_teachers_read_appointments"
  on public.counseling_appointments
  for select
  to authenticated
  using (
    student_id = (select auth.uid())
    or teacher_slot = public.current_kotakajaib_teacher_slot()
  );

drop policy if exists "teachers_update_appointments"
  on public.counseling_appointments;
create policy "teachers_update_appointments"
  on public.counseling_appointments
  for update
  to authenticated
  using (teacher_slot = public.current_kotakajaib_teacher_slot())
  with check (
    teacher_slot = public.current_kotakajaib_teacher_slot()
    and status in ('scheduled', 'completed', 'cancelled')
  );

drop policy if exists "teachers_read_students_with_appointments"
  on public.profiles;
create policy "teachers_read_students_with_appointments"
  on public.profiles
  for select
  to authenticated
  using (
    role = 'student'
    and exists (
      select 1
      from public.counseling_appointments as a
      where a.student_id = profiles.id
        and a.teacher_slot = public.current_kotakajaib_teacher_slot()
    )
  );

grant select on public.counseling_appointments to authenticated;
grant update (status) on public.counseling_appointments to authenticated;

create or replace function public.counseling_schedule_slots(
  p_teacher_slot text,
  p_appointment_date date
)
returns table (start_time time)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_role text;
  v_weekday integer;
begin
  select p.role into v_role
  from public.profiles as p
  where p.id = (select auth.uid());

  if v_role is distinct from 'student' then
    return;
  end if;

  v_weekday := extract(isodow from p_appointment_date);
  if p_teacher_slot = 'a' and v_weekday between 1 and 3 then
    return query select unnest(array['07:30'::time, '08:15'::time]);
  elsif p_teacher_slot = 'a' and v_weekday = 4 then
    return query select unnest(array['09:00'::time, '09:45'::time]);
  elsif p_teacher_slot = 'b' and v_weekday between 1 and 3 then
    return query select unnest(array['09:00'::time, '09:45'::time]);
  elsif p_teacher_slot = 'b' and v_weekday = 4 then
    return query select unnest(array['10:30'::time, '11:15'::time]);
  elsif p_teacher_slot = 'c' and v_weekday between 1 and 3 then
    return query select unnest(array['10:30'::time, '11:15'::time]);
  elsif p_teacher_slot = 'c' and v_weekday = 4 then
    return query select unnest(array['13:00'::time, '13:45'::time]);
  end if;
end;
$$;

create or replace function public.get_available_counseling_slots(
  p_teacher_slot text,
  p_appointment_date date
)
returns table (start_time text)
language sql
stable
security definer
set search_path = ''
as $$
  select to_char(slots.start_time, 'HH24:MI')
  from public.counseling_schedule_slots(p_teacher_slot, p_appointment_date) as slots
  where p_appointment_date >= (now() at time zone 'Asia/Jakarta')::date
    and not exists (
      select 1
      from public.counseling_appointments as a
      where a.teacher_slot = p_teacher_slot
        and a.appointment_date = p_appointment_date
        and a.start_time = slots.start_time
        and a.status = 'scheduled'
    )
    and (
      p_appointment_date > (now() at time zone 'Asia/Jakarta')::date
      or slots.start_time > (now() at time zone 'Asia/Jakarta')::time
    )
  order by slots.start_time;
$$;

create or replace function public.get_counseling_schedule(
  p_teacher_slot text,
  p_appointment_date date
)
returns table (start_time text, is_available boolean)
language sql
stable
security definer
set search_path = ''
as $$
  select
    to_char(slots.start_time, 'HH24:MI'),
    not exists (
      select 1
      from public.counseling_appointments as a
      where a.teacher_slot = p_teacher_slot
        and a.appointment_date = p_appointment_date
        and a.start_time = slots.start_time
        and a.status = 'scheduled'
    )
  from public.counseling_schedule_slots(p_teacher_slot, p_appointment_date) as slots
  where p_appointment_date >= (now() at time zone 'Asia/Jakarta')::date
    and (
      p_appointment_date > (now() at time zone 'Asia/Jakarta')::date
      or slots.start_time > (now() at time zone 'Asia/Jakarta')::time
    )
  order by slots.start_time;
$$;

drop function if exists public.book_counseling_appointment(text, date, time, text, text);

create or replace function public.book_counseling_appointment(
  p_teacher_slot text,
  p_appointment_date date,
  p_start_time time,
  p_topic text,
  p_note text,
  p_student_phone text
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_role text;
  v_appointment_id uuid;
  v_student_phone text;
begin
  select p.role into v_role
  from public.profiles as p
  where p.id = (select auth.uid());

  if v_role is distinct from 'student' then
    raise exception 'Hanya akun siswa yang dapat memesan jadwal.';
  end if;
  v_student_phone := regexp_replace(coalesce(p_student_phone, ''), '[^0-9]', '', 'g');
  if v_student_phone !~ '^62[0-9]{7,13}$' then
    raise exception 'Nomor telepon Indonesia tidak valid.';
  end if;
  if p_appointment_date is null
    or p_appointment_date < (now() at time zone 'Asia/Jakarta')::date
    or not exists (
      select 1
      from public.counseling_schedule_slots(p_teacher_slot, p_appointment_date) as slots
      where slots.start_time = p_start_time
    )
    or not exists (
      select 1
      from public.get_available_counseling_slots(p_teacher_slot, p_appointment_date) as slots
      where slots.start_time = to_char(p_start_time, 'HH24:MI')
    )
  then
    raise exception 'Slot jadwal tidak tersedia. Pilih hari dan waktu dari jadwal guru.';
  end if;

  insert into public.counseling_appointments (
    student_id, teacher_slot, appointment_date, start_time, student_phone, topic, note
  )
  values (
    (select auth.uid()),
    p_teacher_slot,
    p_appointment_date,
    p_start_time,
    v_student_phone,
    left(coalesce(nullif(trim(p_topic), ''), 'Belum disebutkan'), 80),
    left(coalesce(p_note, ''), 1000)
  )
  returning id into v_appointment_id;

  return v_appointment_id;
exception
  when unique_violation then
    raise exception 'Waktu ini baru saja dipesan siswa lain. Pilih slot yang masih tersedia.'
      using errcode = '23505';
end;
$$;

revoke all on function public.counseling_schedule_slots(text, date) from public;
revoke all on function public.get_available_counseling_slots(text, date) from public;
revoke all on function public.get_counseling_schedule(text, date) from public;
revoke all on function public.book_counseling_appointment(text, date, time, text, text, text) from public;
grant execute on function public.counseling_schedule_slots(text, date) to authenticated;
grant execute on function public.get_available_counseling_slots(text, date) to authenticated;
grant execute on function public.get_counseling_schedule(text, date) to authenticated;
grant execute on function public.book_counseling_appointment(text, date, time, text, text, text) to authenticated;

-- Ask PostgREST to refresh its function/schema cache after this script is run.
notify pgrst, 'reload schema';
