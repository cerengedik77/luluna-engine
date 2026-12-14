-- ============================================================
-- 011: Veli progress RLS + client_id (idempotent sync) + profil tetikleyici
-- ============================================================

-- Yeni auth kullanıcısı → profiles satırı
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, email, display_name, updated_at)
  values (
    new.id,
    new.email,
    coalesce(
      new.raw_user_meta_data->>'display_name',
      new.raw_user_meta_data->>'full_name',
      new.raw_user_meta_data->>'name'
    ),
    now()
  )
  on conflict (id) do update
    set email = excluded.email,
        display_name = coalesce(excluded.display_name, public.profiles.display_name),
        updated_at = now();
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- İstemci tarafı id — upsert / hydrate için
alter table public.activity_attempts
  add column if not exists client_id text;

alter table public.attempt_answers
  add column if not exists client_id text;

create unique index if not exists activity_attempts_client_id_uidx
  on public.activity_attempts (client_id)
  where client_id is not null;

create unique index if not exists attempt_answers_client_id_uidx
  on public.attempt_answers (client_id)
  where client_id is not null;

-- Veli: bağlı çocuğun oturum / cevaplarını okusun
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
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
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
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
    )
  );

-- Veli insert: profile_id veya parent_student üzerinden
drop policy if exists "attempts_insert_own_student" on public.activity_attempts;
create policy "attempts_insert_own_student" on public.activity_attempts
  for insert to authenticated with check (
    exists (
      select 1 from public.students s
      where s.id = activity_attempts.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
    )
  );

drop policy if exists "answers_insert_own_student" on public.attempt_answers;
create policy "answers_insert_own_student" on public.attempt_answers
  for insert to authenticated with check (
    exists (
      select 1 from public.students s
      where s.id = attempt_answers.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
    )
  );

-- Upsert (update) için veli / sahip
drop policy if exists "attempts_update_own_student" on public.activity_attempts;
create policy "attempts_update_own_student" on public.activity_attempts
  for update to authenticated using (
    exists (
      select 1 from public.students s
      where s.id = activity_attempts.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
    )
  )
  with check (
    exists (
      select 1 from public.students s
      where s.id = activity_attempts.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
    )
  );

drop policy if exists "answers_update_own_student" on public.attempt_answers;
create policy "answers_update_own_student" on public.attempt_answers
  for update to authenticated using (
    exists (
      select 1 from public.students s
      where s.id = attempt_answers.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
    )
  )
  with check (
    exists (
      select 1 from public.students s
      where s.id = attempt_answers.student_id
        and (
          s.profile_id = auth.uid()
          or exists (
            select 1 from public.parent_student ps
            where ps.student_id = s.id and ps.parent_id = auth.uid()
          )
        )
    )
  );
