# Veritabanı — Yayın Öncesi Walkthrough

Amaç: Veli kayıt → çocuk profili → etkinlikler → raporlar zincirinin
**aynı cihaz ve yeni cihaz / yeniden kurulum** senaryolarında buluttan
doğru çalışması. Store build: `ENABLE_TEACHER=false` (veli / çocuk).

Durum işaretleri: `⬜` yapılmadı · `🔄` devam · `✅` bitti · `⛔` engel

---

## Faz 0 — Altyapı (bloklayıcı)

| # | Adım | Ne | Doğrulama |
|---|------|----|----------|
| 0.1 | `✅` | `config/store.json` gerçek anahtarlar (+ `.gitignore`) | `Env.hasSupabase` store APK’da |
| 0.2 | `✅` | Migration history onarıldı; `011`–`013` canlıya push | `supabase migration list` local=remote |
| 0.3 | `✅` | RLS smoke: veli session/answer SELECT | Canlı E2E `SMOKE_PASS` |
| 0.4 | `✅` | Store derleme: `--dart-define-from-file=config/store.json` | Dokümante |

---

## Faz 1 — Auth & hesap

| # | Adım | Ne | Doğrulama |
|---|------|----|----------|
| 1.1 | `✅` | `handle_new_user` + Flutter upsert (`role`/`full_name`) | Signup → `profiles` satırı |
| 1.2 | `✅` | `fetchRemoteRole` + AppState hydrate | Yeni cihaz rolü |
| 1.3 | `✅` | KVKK bulut yaz/oku (mevcut) | — |
| 1.4 | `✅` | Remember Me testleri | `auth_remember_test` yeşil |

---

## Faz 2 — Çocuk profili

| # | Adım | Ne | Doğrulama |
|---|------|----|----------|
| 2.1 | `✅` | Cloud hata → UI SnackBar; yutma yok | `saveProfile` throw |
| 2.2 | `✅` | `fetchRemoteProfile` + AppState sync | E2E re-login student name |
| 2.3 | `✅` | RPC `ensure_parent_child_invite` | E2E invite code |
| 2.4 | `✅` | PIN yerel; bilinen kısıtlarda yazıldı | Metin güncel |

---

## Faz 3 — Etkinlik yazma

| # | Adım | Ne | Doğrulama |
|---|------|----|----------|
| 3.1 | `✅` | Veli RLS SELECT/INSERT/UPDATE/DELETE (`011`/`012`) | E2E SELECT |
| 3.2 | `✅` | Tüm modüller `append` → `onAppended` → `pushAttempt` | Tek merkez |
| 3.3 | `✅` | `client_id` + delete/insert idempotent; geçersiz `activity_id` yok | Mapper test |
| 3.4 | `✅` | Offline kuyruk + online `flushQueue` | `education_progress_queue_v1` |
| 3.5 | `✅` | `student_id` resolve: id / profile_id / parent student | Sync kodu |

---

## Faz 4 — Hydrate & raporlar

| # | Adım | Ne | Doğrulama |
|---|------|----|----------|
| 4.1 | `✅` | `pullProgress` + `hydrateLocalProgress` login’de | E2E history=1 |
| 4.2 | `✅` | Analitik yerel cache (hydrate sonrası) | Provider aynı |
| 4.3 | `✅` | Bilinen kısıtlar metni | Kuyruk + hydrate |

---

## Faz 5 — Ödev

| # | Adım | Ne | Doğrulama |
|---|------|----|----------|
| 5.1 | `✅` | Ödev id UUID | `teacher_assignments_screen` |
| 5.2 | `⬜` | Tamamlanma bulut sync (öğretmen kapalı — düşük öncelik) | Store dışı |
| 5.3 | `⬜` | skill_levels pull (düşük öncelik) | Store dışı |

---

## Faz 6 — Kabul

| # | Senaryo | Durum |
|---|---------|--------|
| 1 | Kayıt → Auth + profiles | `✅` canlı smoke |
| 2 | Çocuk profili → students + invite | `✅` |
| 3 | Etkinlik yaz → DB satır | `✅` |
| 4 | Veli SELECT geçmiş | `✅` |
| 5 | Çıkış → giriş → geçmiş | `✅` |
| 6 | Uygulama içi UI sil-kur | Manuel cihaz testi önerilir |
| 7 | Store APK (`store.json`) | Manuel release derlemesi |

Canlı API smoke (2026-10-03): **SMOKE_PASS**
(signup → profile → invite → session/answer insert → select → re-login history)

---

## Store derleme

```bash
flutter build appbundle --release --dart-define-from-file=config/store.json
# veya
flutter build apk --release --dart-define-from-file=config/store.json
```

`config/store.json` ve `config/gemini.json` commit edilmez.
