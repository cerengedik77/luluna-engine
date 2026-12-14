-- ============================================================
-- LuLuna: legacy wearable semasindan egitim platformuna yukseltme
-- Dashboard → SQL Editor → New query → bu dosyanin tamamini yapistir → Run
-- Eski tablolar (children, pairing_codes, …) kalir; zarar vermez.
-- Tekrar calistirmak guvenlidir (if not exists / drop policy if exists).
-- ============================================================


-- >>> supabase/migrations/004_education_roles.sql
-- Expand profiles.role for education platform roles.
-- Keeps legacy learner/therapist for existing wearable path.

alter table public.profiles
  add column if not exists updated_at timestamptz not null default now();

alter table public.profiles
  drop constraint if exists profiles_role_check;

alter table public.profiles
  add constraint profiles_role_check
  check (role in (
    'student',
    'teacher',
    'parent',
    'admin',
    'learner',
    'therapist'
  ));



-- >>> supabase/migrations/005_education_schema_draft.sql
-- Education platform schema draft (PHASE 1).
-- Apply after profiles role expansion (004).

create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  name text not null,
  birth_date date,
  preferences jsonb not null default '{}'::jsonb,
  accessibility jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.student_skill_levels (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  skill text not null,
  tier text not null default 'easy',
  mastery_percent real not null default 0,
  unique (student_id, skill)
);

create table if not exists public.teacher_student (
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  student_id uuid not null references public.students (id) on delete cascade,
  primary key (teacher_id, student_id)
);

create table if not exists public.activities (
  id uuid primary key default gen_random_uuid(),
  skill text not null,
  category text not null,
  title text not null,
  difficulty text not null default 'easy',
  payload jsonb not null default '{}'::jsonb,
  created_by uuid references public.profiles (id),
  approved boolean not null default false,
  created_at timestamptz not null default now()
);

create table if not exists public.activity_attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  activity_id uuid references public.activities (id) on delete set null,
  skill text not null,
  difficulty text not null,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  correct_count int not null default 0,
  wrong_count int not null default 0,
  attempt_count int not null default 1,
  score real,
  duration_ms int
);

alter table public.students enable row level security;
alter table public.student_skill_levels enable row level security;
alter table public.teacher_student enable row level security;
alter table public.activities enable row level security;
alter table public.activity_attempts enable row level security;



-- >>> supabase/migrations/006_education_backend.sql
-- PHASE 8: Education backend schema (tables + RLS).
-- Builds on 004 (roles) and 005 (draft tables). Safe to re-run.

-- ------------------------------------------------------------
-- Ensure core tables from 005 exist
-- ------------------------------------------------------------
create table if not exists public.students (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  name text not null,
  birth_date date,
  preferences jsonb not null default '{}'::jsonb,
  accessibility jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create unique index if not exists students_profile_id_uidx
  on public.students (profile_id);

create table if not exists public.student_skill_levels (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  skill text not null,
  tier text not null default 'easy',
  mastery_percent real not null default 0,
  unique (student_id, skill)
);

create table if not exists public.teacher_student (
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  student_id uuid not null references public.students (id) on delete cascade,
  primary key (teacher_id, student_id)
);

create table if not exists public.parent_student (
  parent_id uuid not null references public.profiles (id) on delete cascade,
  student_id uuid not null references public.students (id) on delete cascade,
  primary key (parent_id, student_id)
);

create table if not exists public.activities (
  id uuid primary key default gen_random_uuid(),
  skill text not null,
  category text not null,
  title text not null,
  difficulty text not null default 'easy',
  payload jsonb not null default '{}'::jsonb,
  created_by uuid references public.profiles (id),
  approved boolean not null default false,
  created_at timestamptz not null default now()
);

-- Session-level attempt summary (005 name kept)
create table if not exists public.activity_attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  activity_id uuid references public.activities (id) on delete set null,
  skill text not null,
  category text,
  difficulty text not null,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  correct_count int not null default 0,
  wrong_count int not null default 0,
  attempt_count int not null default 1,
  score real,
  duration_ms int
);

alter table public.activity_attempts
  add column if not exists category text;

-- Per-question answers (analytics)
create table if not exists public.attempt_answers (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.students (id) on delete cascade,
  session_id uuid references public.activity_attempts (id) on delete set null,
  skill text not null,
  category text not null,
  difficulty text not null,
  question_id text not null,
  given_answer text not null default '',
  correct boolean not null default false,
  attempted_at timestamptz not null default now(),
  duration_ms int
);

create table if not exists public.assignments (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  skill text not null,
  category text not null,
  difficulty text not null default 'easy',
  question_count int not null default 10,
  due_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists public.assignment_students (
  assignment_id uuid not null references public.assignments (id) on delete cascade,
  student_id uuid not null references public.students (id) on delete cascade,
  status text not null default 'assigned',
  completed_at timestamptz,
  primary key (assignment_id, student_id)
);

create table if not exists public.ai_generated_content (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  title text not null,
  skill text not null,
  category text not null,
  difficulty text not null default 'easy',
  status text not null default 'draft',
  payload jsonb not null default '{}'::jsonb,
  image_url text,
  approved boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.teacher_reports (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  student_id uuid not null references public.students (id) on delete cascade,
  title text not null default 'Ã–ÄŸrenci raporu',
  body text not null default '',
  metrics jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- RLS
-- ------------------------------------------------------------
alter table public.students enable row level security;
alter table public.student_skill_levels enable row level security;
alter table public.teacher_student enable row level security;
alter table public.parent_student enable row level security;
alter table public.activities enable row level security;
alter table public.activity_attempts enable row level security;
alter table public.attempt_answers enable row level security;
alter table public.assignments enable row level security;
alter table public.assignment_students enable row level security;
alter table public.ai_generated_content enable row level security;
alter table public.teacher_reports enable row level security;

-- students: own profile OR linked teacher/parent
drop policy if exists "students_select_own_or_linked" on public.students;
create policy "students_select_own_or_linked" on public.students
  for select to authenticated using (
    profile_id = auth.uid()
    or exists (
      select 1 from public.teacher_student ts
      where ts.student_id = students.id and ts.teacher_id = auth.uid()
    )
    or exists (
      select 1 from public.parent_student ps
      where ps.student_id = students.id and ps.parent_id = auth.uid()
    )
  );

drop policy if exists "students_insert_own" on public.students;
create policy "students_insert_own" on public.students
  for insert to authenticated with check (profile_id = auth.uid());

drop policy if exists "students_update_own_or_teacher" on public.students;
create policy "students_update_own_or_teacher" on public.students
  for update to authenticated using (
    profile_id = auth.uid()
    or exists (
      select 1 from public.teacher_student ts
      where ts.student_id = students.id and ts.teacher_id = auth.uid()
    )
  );

-- skill levels
drop policy if exists "skill_levels_select_linked" on public.student_skill_levels;
create policy "skill_levels_select_linked" on public.student_skill_levels
  for select to authenticated using (
    exists (
      select 1 from public.students s
      where s.id = student_skill_levels.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.teacher_student ts
            where ts.student_id = s.id and ts.teacher_id = auth.uid()
          )
        )
    )
  );

drop policy if exists "skill_levels_write_linked" on public.student_skill_levels;
create policy "skill_levels_write_linked" on public.student_skill_levels
  for all to authenticated using (
    exists (
      select 1 from public.students s
      where s.id = student_skill_levels.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.teacher_student ts
            where ts.student_id = s.id and ts.teacher_id = auth.uid()
          )
        )
    )
  )
  with check (
    exists (
      select 1 from public.students s
      where s.id = student_skill_levels.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.teacher_student ts
            where ts.student_id = s.id and ts.teacher_id = auth.uid()
          )
        )
    )
  );

-- teacher_student
drop policy if exists "teacher_student_teacher" on public.teacher_student;
create policy "teacher_student_teacher" on public.teacher_student
  for all to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());

drop policy if exists "parent_student_parent" on public.parent_student;
create policy "parent_student_parent" on public.parent_student
  for all to authenticated
  using (parent_id = auth.uid())
  with check (parent_id = auth.uid());

-- activities: approved visible to all auth; writers own rows
drop policy if exists "activities_select" on public.activities;
create policy "activities_select" on public.activities
  for select to authenticated using (
    approved = true or created_by = auth.uid()
  );

drop policy if exists "activities_write_own" on public.activities;
create policy "activities_write_own" on public.activities
  for all to authenticated
  using (created_by = auth.uid())
  with check (created_by = auth.uid());

-- attempts / answers: student own or their teacher
drop policy if exists "attempts_select_linked" on public.activity_attempts;
create policy "attempts_select_linked" on public.activity_attempts
  for select to authenticated using (
    exists (
      select 1 from public.students s
      where s.id = activity_attempts.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.teacher_student ts
            where ts.student_id = s.id and ts.teacher_id = auth.uid()
          )
        )
    )
  );

drop policy if exists "attempts_insert_own_student" on public.activity_attempts;
create policy "attempts_insert_own_student" on public.activity_attempts
  for insert to authenticated with check (
    exists (
      select 1 from public.students s
      where s.id = activity_attempts.student_id and s.profile_id = auth.uid()
    )
  );

drop policy if exists "answers_select_linked" on public.attempt_answers;
create policy "answers_select_linked" on public.attempt_answers
  for select to authenticated using (
    exists (
      select 1 from public.students s
      where s.id = attempt_answers.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.teacher_student ts
            where ts.student_id = s.id and ts.teacher_id = auth.uid()
          )
        )
    )
  );

drop policy if exists "answers_insert_own_student" on public.attempt_answers;
create policy "answers_insert_own_student" on public.attempt_answers
  for insert to authenticated with check (
    exists (
      select 1 from public.students s
      where s.id = attempt_answers.student_id and s.profile_id = auth.uid()
    )
  );

-- assignments
drop policy if exists "assignments_teacher" on public.assignments;
create policy "assignments_teacher" on public.assignments
  for all to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());

drop policy if exists "assignment_students_select" on public.assignment_students;
create policy "assignment_students_select" on public.assignment_students
  for select to authenticated using (
    exists (
      select 1 from public.assignments a
      where a.id = assignment_students.assignment_id and a.teacher_id = auth.uid()
    )
    or exists (
      select 1 from public.students s
      where s.id = assignment_students.student_id and s.profile_id = auth.uid()
    )
  );

-- AI content
drop policy if exists "ai_content_teacher" on public.ai_generated_content;
create policy "ai_content_teacher" on public.ai_generated_content
  for all to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());

drop policy if exists "ai_content_student_approved" on public.ai_generated_content;
create policy "ai_content_student_approved" on public.ai_generated_content
  for select to authenticated using (approved = true);

-- teacher reports
drop policy if exists "teacher_reports_own" on public.teacher_reports;
create policy "teacher_reports_own" on public.teacher_reports
  for all to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());



-- >>> supabase/migrations/007_skill_key_levels.sql
-- PHASE 7: Align student_skill_levels with skill_key architecture (prompt Â§6).
-- Safe to re-run.

-- skill_key: e.g. toplama, 5n1k, puzzle (independent of SkillArea aggregate)
alter table public.student_skill_levels
  add column if not exists skill_key text;

alter table public.student_skill_levels
  add column if not exists source text not null default 'teacherSet';

alter table public.student_skill_levels
  add column if not exists updated_at timestamptz not null default now();

-- Backfill skill_key from legacy skill area name when empty
update public.student_skill_levels
set skill_key = skill
where skill_key is null or skill_key = '';

-- Prefer unique (student_id, skill_key)
alter table public.student_skill_levels
  drop constraint if exists student_skill_levels_student_id_skill_key;

create unique index if not exists student_skill_levels_student_skill_key_uidx
  on public.student_skill_levels (student_id, skill_key);

-- Optional skills catalog (MVP reference)
create table if not exists public.skills (
  key text primary key,
  label text not null,
  area text not null,
  created_at timestamptz not null default now()
);

insert into public.skills (key, label, area) values
  ('sayi_tanima', 'SayÄ± tanÄ±ma', 'mathematics'),
  ('toplama', 'Toplama', 'mathematics'),
  ('cikarma', 'Ã‡Ä±karma', 'mathematics'),
  ('5n1k', '5N1K', 'language'),
  ('zit_kavramlar', 'ZÄ±t kavramlar', 'language'),
  ('puzzle', 'Puzzle', 'puzzle')
on conflict (key) do nothing;

-- activity_questions: reusable question bank rows (optional; payload still on activities)
create table if not exists public.activity_questions (
  id uuid primary key default gen_random_uuid(),
  activity_id uuid references public.activities (id) on delete cascade,
  skill text not null,
  skill_key text,
  category text not null,
  difficulty text not null default 'easy',
  instruction text not null default '',
  question_text text not null,
  choices jsonb not null default '[]'::jsonb,
  correct_answer text not null,
  explanation text,
  metadata jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table public.activity_questions enable row level security;

drop policy if exists "activity_questions_select" on public.activity_questions;
create policy "activity_questions_select" on public.activity_questions
  for select to authenticated using (true);

drop policy if exists "activity_questions_write_auth" on public.activity_questions;
create policy "activity_questions_write_auth" on public.activity_questions
  for all to authenticated
  using (true)
  with check (true);

-- published AI content readable by students (status = published)
drop policy if exists "ai_content_student_published" on public.ai_generated_content;
create policy "ai_content_student_published" on public.ai_generated_content
  for select to authenticated using (
    approved = true or status = 'published'
  );



-- >>> supabase/migrations/008_concept_engine.sql
-- Faz 8: Kavram motoru tablolarÄ± (prompt v3 Â§2.1)

create table if not exists public.concepts (
  id text primary key,
  name text not null,
  category text not null default 'other',
  image_prompt_seed text not null default '',
  related_skills jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now()
);

create table if not exists public.concept_assignments (
  id uuid primary key default gen_random_uuid(),
  concept_id text not null references public.concepts (id),
  student_id uuid not null references public.students (id) on delete cascade,
  teacher_id uuid not null references public.profiles (id) on delete cascade,
  status text not null default 'draft',
  consistency_group_id text,
  created_at timestamptz not null default now()
);

create table if not exists public.concept_module_outputs (
  id uuid primary key default gen_random_uuid(),
  concept_assignment_id uuid not null
    references public.concept_assignments (id) on delete cascade,
  module text not null,
  generated_content_id text,
  status text not null default 'pending',
  preview_title text,
  preview_body text,
  image_seed text,
  created_at timestamptz not null default now()
);

alter table public.concepts enable row level security;
alter table public.concept_assignments enable row level security;
alter table public.concept_module_outputs enable row level security;

drop policy if exists "concepts_read_auth" on public.concepts;
create policy "concepts_read_auth" on public.concepts
  for select to authenticated using (true);

drop policy if exists "concept_assignments_teacher" on public.concept_assignments;
create policy "concept_assignments_teacher" on public.concept_assignments
  for all to authenticated
  using (teacher_id = auth.uid())
  with check (teacher_id = auth.uid());

drop policy if exists "concept_outputs_via_assignment" on public.concept_module_outputs;
create policy "concept_outputs_via_assignment" on public.concept_module_outputs
  for all to authenticated using (
    exists (
      select 1 from public.concept_assignments a
      where a.id = concept_module_outputs.concept_assignment_id
        and a.teacher_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.concept_assignments a
      where a.id = concept_module_outputs.concept_assignment_id
        and a.teacher_id = auth.uid()
    )
  );



-- >>> supabase/migrations/009_path_tracing_deviation.sql
-- Faz 11: motor path takip sapma skoru
alter table public.attempt_answers
  add column if not exists deviation_score real;


-- ============================================================
-- 010: Veli davet kodu â†’ Ã¶ÄŸretmen sÄ±nÄ±fa Ã¶ÄŸrenci baÄŸlar
-- Kod tekrar kullanÄ±labilir (birÃ§ok Ã¶ÄŸretmen aynÄ± kodu girebilir).
-- ============================================================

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

-- Ã–ÄŸretmen yalnÄ±zca baÄŸladÄ±ÄŸÄ± Ã¶ÄŸrencinin kodunu (varsa) gÃ¶rebilir â€” zorunlu deÄŸil.
drop policy if exists "invite_teacher_linked_select" on public.student_invite_codes;
create policy "invite_teacher_linked_select" on public.student_invite_codes
  for select to authenticated using (
    exists (
      select 1 from public.teacher_student ts
      where ts.student_id = student_invite_codes.student_id
        and ts.teacher_id = auth.uid()
    )
  );

-- Veli: Ã§ocuk satÄ±rÄ± + parent_student + davet kodu (tek Ã§ocuk / profil).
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

-- Ã–ÄŸretmen: kodu gir â†’ teacher_student baÄŸla (Ã§oklu Ã¶ÄŸretmen OK).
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

