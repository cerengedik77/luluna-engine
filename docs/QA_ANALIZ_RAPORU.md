# LuLuna — Uçtan Uca Test & İyileştirme Analiz Raporu

| Alan | Değer |
|------|--------|
| **Proje** | LuLuna (LulunaAPP) |
| **Amaç** | Özel eğitim destekli öğrenme platformu (öğrenci / veli / öğretmen) |
| **Sürüm** | 1.0.0+1 |
| **Platform** | Android + iOS (Flutter) |
| **Rapor tarihi** | 20 Ağustos 2026 |
| **Kapsam** | Kod incelemesine dayalı QA / UX / tasarım / fonksiyonel kalite |
| **Demo hesaplar** | `student@demo.com`, `teacher@demo.com`, `veli@demo.com` / `demo1234` |

> Bu belge test ve iyileştirme planı için hazırlanmıştır. Kod değişikliği içermez; düzenlemeler sonraki aşamada yapılacaktır.

---

## 1. Yönetici özeti

Uygulama Demo Mode’da açılır; matematik, dil, puzzle, motor, boyama, biliş, hafıza, konuşma, günlük yaşam ve öğretmen araçları gibi geniş bir iskelet çalışır. Tema (Clinical Serenity teal) ve büyük dokunma alanları tutarlıdır.

Buna karşılık **öğretmen→öğrenci ödev döngüsü kırık**, **veli ayrı panele sahip değil**, **her soğuk açılışta oturum siliniyor**, **konuşma STT’si sessizce mock’a düşebiliyor** ve **KVKK metnindeki vaatler ile ürün UI’ı uyuşmuyor**. Ana ekran 11 modülle özel eğitim kullanımı için fazla yoğun; erişilebilirlik tüm oyun ekranlarına yayılmamış.

---

## 2. Önerilen uçtan uca test planı (Demo Mode)

### Önkoşullar

- Debug derleme; Supabase anahtarı olmadan çalıştır (yerel demo hesaplar oluşsun).
- Her soğuk açılışta `auth_session` silinir → her zaman giriş ekranı beklenir (`lib/main.dart`).

### A) Öğrenci yolculuğu

1. Veli / Çocuk Girişi → debug **Öğrenci** chip → Giriş Yap  
2. KVKK onay → İzinler (hem “İzinleri ver” hem “Şimdilik geç”)  
3. `/student` ana ekran: 11 modül + erişilebilirlik paneli  
4. Her modülde en az bir etkinlik bitir: Matematik, Türkçe, Puzzle, Çizgi, Boyama, Eşleştirme, Mantık/Veri, Hafıza, Konuşma/Sosyal, Günlük Yaşam, Kavram  
5. Çıkış → uygulamayı öldürüp aç → zorunlu yeniden girişi doğrula  

### B) Veli yolculuğu

1. `veli@demo.com` ile gir  
2. KVKK + izinler  
3. Çocuk profili doldur (ad, tetikleyici, sakinleştirici, ses tonu)  
4. Öğrenci ana ekranına düşüldüğünü not et (ayrı veli paneli yok)  
5. Profil alanlarının etkinlik davranışını değiştirmediğini kontrol et  

### C) Öğretmen yolculuğu

1. Öğretmen Girişi → `/teacher`  
2. Demo öğrenciler (Ayşe / Mehmet) → detay → seviye chip’leri  
3. Ödev oluştur → öğrenci hesabında görünüyor mu?  
4. Rutin ekle → process kill/restart → rutin duruyor mu?  
5. Kavram motoru → yayınla → öğrenci Kavram listesi  
6. AI içerik → onayla → `/student/ai-activities` (ana ekranda kısayol yok)  
7. Raporlar  

### D) Yüksek sinyalli checklist

| # | Senaryo | Beklenen bulgu |
|---|---------|----------------|
| 1 | Öğretmen ödev atar → öğrenci ana ekranı | “Bugünkü Çalışmalarım” **yok** (metin var, UI yok) |
| 2 | Oturum ortasında uygulama kapanır | Zorunlu yeniden giriş |
| 3 | Konuşma / STT (mikrofon yok veya sessiz) | Sessizce mock ile ilerleyebilir |
| 4 | Veli girişi | Öğrenci UI; veli paneli yok |
| 5 | Öğretmen özel rutin → restart | Rutin kaybolabilir (bellekte) |
| 6 | AI etkinlikleri | Ana ekranda giriş yok |
| 7 | KVKK vaatleri | Ayarlar / hesap sil / dışa aktar UI yok |

---

## 3. Tasarım değerlendirmesi

### Güçlü yanlar

- Clinical Serenity teal paleti (`#00434B`), Manrope + Inter tutarlı  
- Büyük dokunma hedefleri (ör. 56dp birincil butonlar)  
- Boş durum panelleri birçok öğretmen ekranında iyi  
- Erişilebilirlik paneli keşfedilebilir  

### Tasarım / UI sorunları

| Bulgu | Açıklama |
|-------|----------|
| Ana ekran kalabalığı | 11 modül alt alta; özel eğitim için yoğun. Yorum hâlâ “MVP: Matematik, Türkçe, Puzzle” |
| Beceri etiketi çakışması | Eşleştirme, Mantık, Hafıza → hepsi `visualPerception` |
| Sabit küçük fontlar | KVKK ~10px alt yazı; AAC’de sabit boyutlar |
| Yüksek kontrast zayıf | Metin kalınlaşır; yüzey/kontrast tam değişmez. Birçok oyun ekranında scope eksik |
| “Sesli yönerge” yanıltıcı | Toggle var; matematik/Türkçe oturumunda gerçek TTS yok |
| `soundEnabled` ölü ayar | Kaydedilir, başka yerde kullanılmaz |
| KVKK güven kartları | “Uçtan uca şifreleme” vb. demo/yerel gerçekle uyuşmaz |
| Ölü placeholder’lar | `module_placeholder_screen`, `teacher_tool_placeholder` router’da bağlı değil |

---

## 4. Akış / UX sorunları

| Sorun | Kanıt / etki |
|-------|----------------|
| Her açılışta oturum silme | `main.dart` — çocuk/öğretmen için pratik değil |
| Veli = öğrenci akışı | `router.dart` — veli paneli / takip yok |
| Ödev döngüsü kırık | Öğretmen: “Bugünkü Çalışmalarım”; `studentOpenAssignmentsProvider` ana ekranda **kullanılmıyor** |
| AI etkinlikleri yetim | Route `/student/ai-activities` var; ana ekranda tile yok |
| Çıkış / silmede onay yok | Yanlış dokunuş riski |
| Özel rutinler kalıcı değil | `RoutineSequenceCatalog._custom` bellek içi |
| AI oynatmada sabit studentId | `studentId: 'student'` — analitik yanlış yazılabilir |
| Kavram → `students.first` | Hep ilk öğrenciye bağlanma riski |
| Gizlilik / hesap sil UI yok | KVKK vaat eder; `privacyPolicyUrl` UI’da kullanılmıyor |

---

## 5. Fonksiyonel kalite

- Android **release imzası hâlâ debug** (`android/app/build.gradle.kts`)  
- Sıralama listelerinde `ValueKey('$index-$item')` — yeniden sıralamada kırılgan  
- Demo eğitim verisi bellek içi; bazı seviye güncellemeleri no-op olabilir  
- STT başarısız olunca **sessiz mock** (`platform_speech_recognition.dart`)  
- Görseller çoğunlukla `mock://` / placeholder  
- Connectivity servisi var; ürün UI’sinde offline uyarısı yok  

---

## 6. Özel eğitim hedeflerine göre boşluklar

| Alan | Mevcut | Boşluk |
|------|--------|--------|
| AAC | 8 sabit kart + TTS | Özelleştirme, klasör, cümle kurma yok |
| Konuşma | Diyalog + STT | Güven skoru yok; mock sessiz; kalibrasyon yok |
| İlerleme | Yerel denemeler | Cihazlar arası senkron zayıf |
| Veli | Profil alanları | Koçluk paneli / ev ödevi görünümü yok |
| Duyusal/kriz iddiaları | KVKK’da geçiyor | Uygulamada yok — yanıltıcı rıza riski |
| Sesli rehberlik | Toggle | Oturumlara bağlı değil |

---

## 7. Öncelikli iyileştirme listesi

### P0 — Demo güvenilirliği / güven / çekirdek döngü

1. ~~Oturumu her açılışta silmeyi kaldır~~ **(yapıldı — oturum korunuyor)**  
2. ~~Öğrenci ana ekranına ödevleri bağla~~ **(yapıldı — “Bugünkü Çalışmalarım”)**  
3. ~~KVKK metnini gerçek ürünle hizala~~ **(yapıldı — ekran + PRIVACY_POLICY)**  
4. Release signing (mağaza öncesi)  
5. STT mock’unda “Demo ses tanıma” banner’ı  

### P1 — UX / ürün bütünlüğü

6. Ayrı veli kabuğu (ilerleme, ödev, erişilebilirlik)  
7. AI etkinliklerini ana ekrana bağla; sabit `studentId` düzelt  
8. Öğretmen rutinlerini kalıcı yap; çıkış/silmede onay  
9. ReorderableListView key’lerini sabit kimliğe çevir  
10. Erişilebilirliği tüm oyun ekranlarına uygula; sesli yönerge → TTS  
11. Ana ekranı sadeleştir (klasör / “Bugün” / önce ödev)  

### P2 — Derinlik / polish

12. AAC genişletme  
13. Gerçek yüksek kontrast teması; çok küçük etiketleri kaldır  
14. Hafıza / biliş / eşleştirme için ayrı skill alanları  
15. Çocuk profilini kullan veya alanları gizle  
16. Offline banner + senkron kuyruğu  
17. Ölü placeholder’ları temizle; Demo Mode sınırlarını uygulama içi yaz  

---

## 8. Ne iyi çalışıyor?

- Aile / öğretmen giriş yolları ve demo chip’leri net  
- Geniş etkinlik yelpazesi (özel eğitim MVP iskeleti güçlü)  
- Öğretmen zinciri: öğrenci → seviye → ödev → kavram → AI → rapor  
- Tema ve büyük dokunma hedefleri tutarlı  
- Supabase olmadan Demo Mode ile E2E yürüyüş mümkün  
- Router, rol set edildikten sonra öğrenci/öğretmen kabuklarını ayırıyor  

---

## 9. Tek paragraf özet (ekip paylaşımı)

> Uygulama demoda açılıyor ve modüller çoğunlukla oynanabiliyor; ancak **öğretmen→öğrenci ödev döngüsü kırık**, **veli paneli yok**, **oturum her açılışta siliniyor**, **konuşma STT’si sessizce mock’a düşebiliyor**, **KVKK vaatleri ile UI uyuşmuyor**. Tasarım sistemi (teal, büyük butonlar) iyi; ana ekran 11 modülle özel eğitim için fazla yoğun ve erişilebilirlik tüm oyunlara yayılmamış.

---

## 10. Sonraki adım

Bu rapor onaylandıktan sonra düzenlemelere (P0 → P1 → P2) geçilecektir. Öncelik sırası ekip kararına göre daraltılabilir.
