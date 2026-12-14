-- ============================================================
-- 010: Veli davet kodu → öğretmen sınıfa öğrenci bağlar
-- Kod tekrar kullanılabilir (birçok öğretmen aynı kodu girebilir).
-- ============================================================

-- Ensure profiles table has updated_at column
alter table public.profiles
  add column if not exists updated_at timestamptz not null default now();

create table if not exists public.student_invite_codes (
  code text primary key,
  student_id uuid not null references public.students (id) on delete cascade,
  parent_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now()
);

create unique index if not exists student_invite_codes_student_uidx
  on public.student_invite_codes (student_id);

alter table public.student_invite_codes enable row level security;

drop policy if exists "invite_parent_all" on public.student_invite_codes;
create policy "invite_parent_all" on public.student_invite_codes
  for all to authenticated
  using (parent_id = auth.uid())
  with check (parent_id = auth.uid());

-- Öğretmen yalnızca bağladığı öğrencinin kodunu (varsa) görebilir — zorunlu değil.
drop policy if exists "invite_teacher_linked_select" on public.student_invite_codes;
create policy "invite_teacher_linked_select" on public.student_invite_codes
  for select to authenticated using (
    exists (
      select 1 from public.teacher_student ts
      where ts.student_id = student_invite_codes.student_id
        and ts.teacher_id = auth.uid()
    )
  );

-- Veli: çocuk satırı + parent_student + davet kodu (tek çocuk / profil).
create or replace function public.ensure_parent_child_invite(
  p_child_name text,
  p_profile_json jsonb default '{}'::jsonb
)
returns table (
  student_id uuid,
  invite_code text,
  child_name text
)
language plpgsql
security definer
set search_path = public
as $$
declare
  caller uuid := auth.uid();
  sid uuid;
  code_text text;
  chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  i int;
begin
  if caller is null then
    raise exception 'authentication_required';
  end if;

  insert into public.profiles (id, role, updated_at)
  values (caller, 'parent', now())
  on conflict (id) do update
    set role = coalesce(public.profiles.role, 'parent'),
        updated_at = now();

  select s.id into sid
  from public.students s
  where s.profile_id = caller
  order by s.created_at asc
  limit 1;

  if sid is null then
    insert into public.students (profile_id, name, preferences, accessibility)
    values (
      caller,
      trim(p_child_name),
      coalesce(p_profile_json, '{}'::jsonb),
      jsonb_build_object(
        'reducedDistractionMode', coalesce((p_profile_json->>'highSensitivityVisual')::boolean, false),
        'soundEnabled', not coalesce((p_profile_json->>'highSensitivitySound')::boolean, false),
        'highSensitivitySound', coalesce((p_profile_json->>'highSensitivitySound')::boolean, false),
        'highSensitivityVisual', coalesce((p_profile_json->>'highSensitivityVisual')::boolean, false)
      )
    )
    returning id into sid;
  else
    update public.students
    set name = trim(p_child_name),
        preferences = coalesce(p_profile_json, preferences),
        accessibility = jsonb_build_object(
          'reducedDistractionMode', coalesce((p_profile_json->>'highSensitivityVisual')::boolean, false),
          'soundEnabled', not coalesce((p_profile_json->>'highSensitivitySound')::boolean, false),
          'highSensitivitySound', coalesce((p_profile_json->>'highSensitivitySound')::boolean, false),
          'highSensitivityVisual', coalesce((p_profile_json->>'highSensitivityVisual')::boolean, false)
        )
    where id = sid;
  end if;

  insert into public.parent_student (parent_id, student_id)
  values (caller, sid)
  on conflict do nothing;

  select c.code into code_text
  from public.student_invite_codes c
  where c.student_id = sid
  limit 1;

  if code_text is null then
    loop
      code_text := '';
      for i in 1..6 loop
        code_text := code_text || substr(chars, 1 + floor(random() * length(chars))::int, 1);
      end loop;
      exit when not exists (
        select 1 from public.student_invite_codes x where x.code = code_text
      );
    end loop;

    insert into public.student_invite_codes (code, student_id, parent_id)
    values (code_text, sid, caller);
  end if;

  return query
  select sid, code_text, trim(p_child_name);
end;
$$;

-- Öğretmen: kodu gir → teacher_student bağla (çoklu öğretmen OK).
create or replace function public.redeem_student_invite(invite_code text)
returns table (
  student_id uuid,
  child_name text,
  parent_id uuid
)
language plpgsql
security definer
set search_path = public
as $$
declare
  caller uuid := auth.uid();
  normalized text := upper(trim(invite_code));
  sid uuid;
  pname text;
  pid uuid;
begin
  if caller is null then
    raise exception 'authentication_required';
  end if;

  insert into public.profiles (id, role, updated_at)
  values (caller, 'teacher', now())
  on conflict (id) do update
    set role = case
          when public.profiles.role in ('teacher', 'admin') then public.profiles.role
          else 'teacher'
        end,
        updated_at = now();

  select c.student_id, s.name, c.parent_id
    into sid, pname, pid
  from public.student_invite_codes c
  join public.students s on s.id = c.student_id
  where c.code = normalized;

  if sid is null then
    raise exception 'invalid_invite_code';
  end if;

  insert into public.teacher_student (teacher_id, student_id)
  values (caller, sid)
  on conflict do nothing;

  return query select sid, pname, pid;
end;
$$;

revoke all on function public.ensure_parent_child_invite(text, jsonb) from public;
revoke all on function public.redeem_student_invite(text) from public;
grant execute on function public.ensure_parent_child_invite(text, jsonb) to authenticated;
grant execute on function public.redeem_student_invite(text) to authenticated;
