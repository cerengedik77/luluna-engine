-- Idempotent sync: client_id ile silip yeniden yazmak için DELETE politikası

drop policy if exists "attempts_delete_own_student" on public.activity_attempts;
create policy "attempts_delete_own_student" on public.activity_attempts
  for delete to authenticated using (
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

drop policy if exists "answers_delete_own_student" on public.attempt_answers;
create policy "answers_delete_own_student" on public.attempt_answers
  for delete to authenticated using (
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
