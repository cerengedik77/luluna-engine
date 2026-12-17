-- ============================================================
-- 014: Deneme formatı v2 (çekirdek sözleşmesi, Aşama 1)
-- Her cevap kaydı beceri haritasına (beceri + hedef), ortama, kaynağa,
-- rutin adımına ve beş kademeli ipucu düzeyine bağlanır.
-- Eski satırlar varsayılanlarla okunur. Tekrar çalıştırmak güvenlidir.
-- ============================================================

alter table public.attempt_answers
  add column if not exists skill_id text,
  add column if not exists goal_id text,
  add column if not exists context text not null default 'app',
  add column if not exists source text not null default 'game',
  add column if not exists step_id text,
  add column if not exists prompt_level text not null default 'independent';

alter table public.attempt_answers
  drop constraint if exists attempt_answers_context_chk;
alter table public.attempt_answers
  add constraint attempt_answers_context_chk
  check (context in ('app', 'home', 'classroom', 'community', 'glasses'));

alter table public.attempt_answers
  drop constraint if exists attempt_answers_source_chk;
alter table public.attempt_answers
  add constraint attempt_answers_source_chk
  check (source in ('game', 'teacherObservation', 'parentObservation', 'device'));

alter table public.attempt_answers
  drop constraint if exists attempt_answers_prompt_level_chk;
alter table public.attempt_answers
  add constraint attempt_answers_prompt_level_chk
  check (prompt_level in ('independent', 'gestural', 'verbal', 'visual', 'model', 'physical'));

-- Öğretmen ve kurum raporları beceri ve hedefe göre okur.
create index if not exists attempt_answers_student_skill_idx
  on public.attempt_answers (student_id, skill_id, attempted_at);
create index if not exists attempt_answers_student_goal_idx
  on public.attempt_answers (student_id, goal_id, attempted_at);
