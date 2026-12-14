# LuLuna Motoru — Faz 1

LuLuna motoru, çocuğun oyun içindeki davranışından eğitsel ilerleme göstergeleri
üretir, oturum içinde uyaran yoğunluğunu ayarlar ve öğretmene sonraki seans için
öneri sunar. Göstergeler tanı ya da klinik ölçüm değildir (SaMD kapsamı dışında).

## Alınan kararlar

| Konu | Karar |
| --- | --- |
| Kamera / göz teması | Faz 4'e bırakıldı. Faz 1'de kamera, mikrofon ya da biyometrik veri yok. |
| Uyarlama yetkisi | Oturum içi küçük ayarlar otomatik; seviye (kolay/orta/zor) değişikliği öğretmen onaylı. |
| Hesaplamanın yeri | Tablette (cihaz içi). Ham olaylar cihazdan çıkmaz. |

## Mimari

```
Oyun ekranı ──► TelemetryCapture (dokunma, duraksama, arka plana geçiş)
     │
     ▼
LiveEngineNotifier ──► TelemetryRepository (cihaz içi kayıt)
     │
     ├─► OverloadDetector  (yüklenme sinyalleri, son 60 sn)
     ├─► AdaptationPolicy  (uyaran düzeyi, mola, yönerge tekrarı)
     │
     ▼
IndicatorEngine (son 14 gün) ──► SessionPlanner ──► Öğretmen paneli
```

Kod: `lib/features/engine/`

| Dosya | Görev |
| --- | --- |
| `domain/telemetry_event.dart` | Olay modeli |
| `domain/engine_stats.dart` | Medyan, MAD ve kişisel ortalama (`PersonalBaseline`) |
| `domain/overload_detector.dart` | Davranış tabanlı yüklenme sinyalleri |
| `domain/adaptation_policy.dart` | Uyaran düzeyi ve mola kararları |
| `domain/indicators.dart` | Öğretmen göstergeleri |
| `domain/session_planner.dart` | Sonraki seans önerisi |
| `data/telemetry_repository.dart` | Cihaz içi olay kaydı (öğrenci başına en fazla 4.000 olay) |
| `presentation/engine_providers.dart` | Riverpod bağlantıları |
| `presentation/telemetry_capture.dart` | Dokunma ve duraksama yakalayıcı |
| `presentation/calm_break_overlay.dart` | Mola ekranı |
| `presentation/teacher_engine_section.dart` | Öğretmen paneli bölümü |

## Göstergeler

| Gösterge | Nasıl hesaplanır |
| --- | --- |
| Tablette geçen süre | Oturum süresi; uzun duraksamalar ayrı sayılır (yalnızca bu cihazdaki oturumlar) |
| Tepki hızı | Cevap süresi medyanı; dönemin ikinci yarısı ile ilk yarısının karşılaştırması |
| Yönerge takibi | İlk denemede, yönerge tekrar dinletilmeden doğru cevaplanan soruların oranı |
| Genelleme | İlk kez görülen örneklerdeki başarı ÷ daha önce görülmüş örneklerdeki başarı |
| Hata örüntüsü | Hata oranı, en uzun yanlış serisi, kişisel hızın çok altında verilen yanlışların payı, en çok zorlanılan alanlar |
| Dikkat süresi | Oturum başından ilk dağılmaya (art arda iki yanlış, uzun duraksama ya da erken çıkış) kadar geçen süre |
| Uyaran azaltma | Motorun uyaranı kaç kez azalttığı ve kaç mola alındığı |

## Yüklenme sinyalleri ve uyarlama

| Sinyal | Kural (ilk değerler) | Ağırlık |
| --- | --- | --- |
| Hızlı ve rastgele dokunma | 3 sn içinde 8 dokunma | 0,40 |
| Art arda hata | 3 yanlış (5 ve üstü: 0,50) | 0,35 |
| Uzun duraksama | max(20 sn, kişisel cevap süresi × 4) | 0,25 |
| Düşünmeden cevaplama | Son 3 cevapta, max(0,8 sn, kişisel süre × 0,35) altında 2 yanlış | 0,30 |
| Yönergeyi sık tekrar dinleme | 60 sn içinde 3 tekrar | 0,15 |

Toplam puan 0,35'i geçince uyaran **azaltılır** (titreşim yok, ikincil göstergeler
gizli, yanlışta açılır pencere yerine sakin yönerge tekrarı). 0,60'ı geçince bir
düzey daha düşer ve tekrar ederse **mola ekranı** açılır. Art arda üç sakin ve doğru
cevapla uyaran bir düzey geri gelir.

Eşikler pilot verisiyle yeniden ayarlanacak; Faz 3'te bu kurallar öğrenen bir
modelle değiştirilecek.

## Gizlilik

- Ham olaylar `SharedPreferences` içinde, yalnızca cihazda tutulur.
- Kamera, mikrofon ve biyometrik veri kullanılmaz; çıktı duygu olarak değil, uyaran
  düzeyi olarak adlandırılır (AB Yapay Zekâ Yasası, eğitimde duygu çıkarımı yasağı).
- `TelemetryRepository.clear(studentId)` çocuğun tüm olay kaydını siler.

## Sonraki fazlar

1. **Faz 2:** Öğretmenin seans sonu etiketi ("zorlandı mı?"), özet göstergelerin
   Supabase'e senkronu (ham veri değil), veli için haftalık sade özet.
2. **Faz 3:** Pilot verisiyle yüklenme ve zorluk modellerinin eğitimi.
3. **Faz 4:** İsteğe bağlı, cihaz üzerinde çalışan ekrana bakış ölçümü (açık veli onayıyla).
