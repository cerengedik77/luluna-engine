# LuLuna — 1 Haftalık Pro Yol Haritası

| Alan | Değer |
|------|--------|
| **Hedef** | Demo’dan güvenilir, dürüst, paylaşıma hazır **pro** seviyeye çıkmak |
| **Süre** | 7 gün |
| **Kural** | Mevcut yapıyı bozma; her gün sonunda uygulama çalışır kalsın |
| **Tarih** | 21 Ağustos 2026 |
| **Durum** | Yol haritası aktif — uygulama başlıyor |

---

## Başlangıç noktası (tamamlananlar)

- [x] Oturum soğuk açılışta korunuyor  
- [x] Öğrenci ana ekranında “Bugünkü Çalışmalarım”  
- [x] KVKK / gizlilik metni gerçek ürünle hizalı  
- [x] Giriş yolu seçimi eşit tasarım kartları  
- [x] Ortak buton dili (`LulunaPrimaryButton` / `LulunaSecondaryButton`) + Google buton hizası  

---

## Pro tanımı (hafta sonu kabul kriteri)

Uygulama **pro** sayılır eğer:

1. Oturum kalıcı, ödev görünür, KVKK gerçekçi  
2. Mock / demo davranışları kullanıcıya etiketlenmiş  
3. Veli ile öğrenci deneyimi ayrışmış  
4. Erişilebilirlik kritik oyun ekranlarında işler  
5. Release build alınabiliyor (`flutter build apk --release`)  
6. 15 dakikalık demo senaryosu + bilinen kısıtlar listesi hazır  

---

## Öncelik (sıkışınca)

```text
Dürüstlük (STT / ses) → Ödev–AI döngüsü → Veli kabuğu
→ Erişilebilirlik → Stabilite → Release → Demo günü
```

---

## Gün 1 — Güven & dürüstlük (P0 bitir) ✅

**Amaç:** Kullanıcı yanıltılmasın; vaat = gerçek.

| # | İş | Çıkış |
|---|-----|--------|
| 1.1 | STT mock fallback’te “Demo ses tanıma” banner’ı | ✅ Banner görünür |
| 1.2 | `voiceInstructions` → gerçek TTS | ✅ Soru metni okunur |
| 1.3 | `soundEnabled` TTS / AAC / senaryo susturma | ✅ Bağlandı |
| 1.4 | Öğrenci / veli / öğretmen kısa smoke test | ⬜ Manuel |

**Dosya ipuçları:** `platform_speech_recognition.dart`, `dialogue_runner_widget.dart`, `activity_session_screen.dart`, `education_accessibility_sheet.dart`

---

## Gün 2 — Öğrenci–öğretmen döngüsü ✅

**Amaç:** Öğretmen atar → öğrenci görür → tamamlar → durum güncellenir.

| # | İş | Çıkış |
|---|-----|--------|
| 2.1 | AI etkinliklerini öğrenci ana ekranına bağla | ✅ Tile eklendi |
| 2.2 | Sabit `studentId: 'student'` düzelt | ✅ Profil/auth id |
| 2.3 | Öğretmen rutinlerini SharedPreferences ile kalıcı yap | ✅ hydrate + persist |
| 2.4 | Çıkış ve ödev silmede onay diyaloğu | ✅ `showLulunaConfirmDialog` |

**Dosya ipuçları:** `student_home_screen.dart`, `student_ai_activities_screen.dart`, `routine_sequence_catalog.dart`, `teacher_assignments_screen.dart`

---

## Gün 3 — Veli & ana ekran sadeleştirme ✅

**Amaç:** Veli “ben de öğrenci miyim?” demesin; ana ekran sakin kalsın.

| # | İş | Çıkış |
|---|-----|--------|
| 3.1 | Veli kabuğu: ilerleme özeti + ödevler + erişilebilirlik | ✅ `/parent` |
| 3.2 | Öğrenci ana ekranı: “Bugün” → “Öğrenme” | ✅ Gruplandı |
| 3.3 | Çocuk profili dürüst etiket + ses tonu TTS | ✅ |

**Dosya ipuçları:** `parent_home_screen.dart`, `router.dart`, `student_home_screen.dart`, `child_profile_screen.dart`

---

## Gün 4 — Erişilebilirlik & özel eğitim polish ✅

**Amaç:** Büyük yazı / yüksek kontrast gerçekten işlesin.

| # | İş | Çıkış |
|---|-----|--------|
| 4.1 | `WithEducationAccessibility` öğrenci oyun/hub’lara | ✅ |
| 4.2 | Yüksek kontrast: yüzey + metin | ✅ |
| 4.3 | AAC büyük hit + kullanım sayacı (az dikkatte gizle) | ✅ |
| 4.4 | ReorderableListView `ValueKey(item)` | ✅ |

**Dosya ipuçları:** `education_ui.dart`, hub ekranları, `aac_board_screen.dart`, `question_player.dart`

---

## Gün 5 — Stabilite & kalite ✅

**Amaç:** Pro demoda sürpriz crash / boş durum olmasın.

| # | İş | Çıkış |
|---|-----|--------|
| 5.1 | Kritik testler (rutin kalıcılık, veli rol, ödev) | ✅ |
| 5.2 | Emülatör / cihaz smoke | ⬜ Manuel |
| 5.3 | Offline banner (öğrenci + veli) | ✅ |
| 5.4 | Ölü placeholder ekranları silindi | ✅ |

**Dosya ipuçları:** `OfflineStatusBanner`, `test/pro_day5_stability_test.dart`
---

## Gün 6 — Release / mağaza hazırlığı ✅

**Amaç:** Paylaşılabilir release artefaktı.

| # | İş | Çıkış |
|---|-----|--------|
| 6.1 | Android release signing (`key.properties`) | ✅ şablon + gradle |
| 6.2 | iOS bundle / display name | ✅ `com.luluna.app` / Luluna |
| 6.3 | Sürüm `1.0.1+2` | ✅ |
| 6.4 | Privacy URL + TR mağaza metni | ✅ `STORE_LISTING_TR.md` |
| 6.5 | Demo Mode rozeti | ✅ giriş + paneller |

**Dosyalar:** `docs/RELEASE_SIGNING.md`, `android/key.properties.example`, `DemoModeBadge`

---

## Gün 7 — Pro demo günü ✅

**Amaç:** Ekibe / paydaşa 15 dk’lık net demo.

| # | İş | Çıkış |
|---|-----|--------|
| 7.1 | Demo senaryosu (veli → öğrenci → öğretmen) | ✅ `DEMO_SENARYOSU.md` |
| 7.2 | Bilinen kısıtlar (1 sayfa + uygulama içi) | ✅ rozet → `/info/limitations` |
| 7.3 | Görsel tur checklist | ✅ `PRO_GO_NO_GO.md` (manuel imza) |
| 7.4 | Pro checklist | ✅ go / no-go formu |

**Dosyalar:** `docs/DEMO_SENARYOSU.md`, `docs/BILINEN_KISITLAR.md`, `docs/PRO_GO_NO_GO.md`, `KnownLimitationsScreen`

### 15 dk demo senaryosu (özet)

1. **Öğretmen** giriş → ödev ata → kavram/AI (opsiyonel)  
2. **Öğrenci** giriş → Bugünkü Çalışmalarım → bir oturum bitir  
3. **Veli** giriş → kabuk / profil / ilerleme  
4. Erişilebilirlik paneli göster  
5. Bilinen kısıtları 1 dk’da söyle (Demo rozeti)  

Tam script: [`DEMO_SENARYOSU.md`](./DEMO_SENARYOSU.md)

---

## Takip tablosu

| Gün | Tema | Durum |
|-----|------|--------|
| 1 | Güven & dürüstlük | ✅ |
| 2 | Ödev–AI döngüsü | ✅ |
| 3 | Veli & ana ekran | ✅ |
| 4 | Erişilebilirlik | ✅ |
| 5 | Stabilite | ✅ |
| 6 | Release | ✅ |
| 7 | Pro demo | ✅ |

Durum işaretleri: ⬜ bekliyor · 🟡 devam · ✅ bitti

---

## İlgili belgeler

- [QA Analiz Raporu](./QA_ANALIZ_RAPORU.md)  
- [Gizlilik Politikası (taslak)](./PRIVACY_POLICY.md)  
- [Demo senaryosu](./DEMO_SENARYOSU.md) · [Bilinen kısıtlar](./BILINEN_KISITLAR.md) · [Go/no-go](./PRO_GO_NO_GO.md)  
- Ana README: proje özeti ve faz geçmişi  

---

## Sonraki adım

**7 günlük pro yolu tamamlandı.** Kalan: cihaz smoke + `PRO_GO_NO_GO.md` imzası; mağaza için gerçek keystore (`RELEASE_SIGNING.md`).
