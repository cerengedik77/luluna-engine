-- ============================================================
-- 015: Pilot ve gelişim motoru açık rızası (veli)
-- Her rıza değişikliği yeni bir satırdır (geri çekme dahil); son satır geçerlidir.
-- Tekrar çalıştırmak güvenlidir.
-- ============================================================

create table if not exists public.pilot_consents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users (id) on delete cascade,
  text_version text not null,
  behavioral_data boolean not null,
  share_with_teacher boolean not null,
  research_use boolean not null,
  decided_at timestamptz not null default now()
);

create index if not exists pilot_consents_user_idx
  on public.pilot_consents (user_id, decided_at desc);

alter table public.pilot_consents enable row level security;

drop policy if exists pilot_consents_insert_own on public.pilot_consents;
create policy pilot_consents_insert_own on public.pilot_consents
  for insert with check (auth.uid() = user_id);

drop policy if exists pilot_consents_select_own on public.pilot_consents;
create policy pilot_consents_select_own on public.pilot_consents
  for select using (auth.uid() = user_id);

-- Kayıtlar değiştirilemez ve silinemez (yalnızca yeni karar eklenir).
