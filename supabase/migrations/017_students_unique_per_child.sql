-- ============================================================
-- 017: Bir veli hesabında birden çok çocuk
-- Eski kural (hesap başına tek öğrenci kaydı) yerine, hesap + çocuk
-- anahtarı başına tek kayıt. Veri silinmez; yalnızca dizin değişir.
-- ============================================================
create unique index if not exists students_profile_child_uidx
  on public.students (profile_id, child_key) where profile_id is not null;
drop index if exists public.students_profile_id_uidx;
