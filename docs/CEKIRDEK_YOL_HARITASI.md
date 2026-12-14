# LuLuna Çekirdek Yol Haritası

| Güncelleme | 14 Aralık 2026 |
|------------|----------------|

## İlke

LuLuna'nın **çekirdeği sabittir**: beceri haritası, ortak deneme formatı ve gelişim
motoru. Veli, öğretmen ve kurum aynı çekirdeği kullanır; değişen yalnızca
**çıktı** (ekranlar, raporlar, dil) ve pazarlamadır. Yeni bir kanal (ileride akıllı
gözlük dahil) çekirdeğe yeni bir **deneme kaynağı** olarak eklenir; motor yeniden
yazılmaz.

```
            ┌──────────────── ÇEKİRDEK (sabit) ────────────────┐
 Oyunlar ──►│ Beceri haritası · Deneme formatı · Gelişim motoru │──► Veli çıktısı
 Rutinler ─►│ (öğrenme aşamaları, ipucu azaltma, uyarlama)      │──► Öğretmen çıktısı
 (Gözlük) ─►│                                                   │──► Kurum çıktısı
            └───────────────────────────────────────────────────┘
```

## Kullanıcı yolları

| Yol | Kim | Nasıl başlar | Ana çıktı |
|-----|-----|--------------|-----------|
| Bağımsız aile | Çocuğunu kuruma götürmeyen veli | Uygulamayı indirir, çocuk profili açar | Haftalık sade özet + "evde bunu deneyin" |
| Kuruma bağlı aile | Çocuğu bir merkeze giden veli | Davet kodunu öğretmenle paylaşır | Aynı özet + öğretmenin hedefleri |
| Öğretmen | ÖERM / özel eğitim öğretmeni | Kurum daveti veya veli kodu | BEP hedefleri, kanıt, seans önerisi |
| Kurum | Merkez yöneticisi (ör. Sobe Vakfı) | Kurum hesabı | Tüm öğrenciler, öğretmenler, pilot özeti |

## Alınan kararlar

| Konu | Karar |
|------|-------|
| Depo | Değişiklikler doğrudan `main` dalına gönderilir. LulunaAPP deposuna dokunulmaz. |
| Kurum | Ayrı kurum katmanı eklenecek: kurum → öğretmenler → öğrenciler. |
| Çıkış alanları | Matematik, Türkçe / dil, Günlük yaşam, Sosyal / iletişim. Diğer modüller "beta". |
| Pilot verisi | Denemeler (her cevap kaydı) ve özet göstergeler buluta gider; ham dokunma verisi cihazda kalır. |
| Kamera / göz teması | Sonraki faza bırakıldı (bkz. `MOTOR_FAZ1.md`). |
| Hesaplama | Cihaz içi; seviye değişikliği öğretmen onaylı. |
| Klinik sınır | Göstergeler tanı değildir (SaMD dışı). Duygu çıkarımı yapılmaz. |

## Aşamalar

Her aşamanın sonunda onay alınır; onay olmadan sonraki aşamaya geçilmez.

| # | Aşama | İçerik | Durum |
|---|-------|--------|-------|
| 0 | Zemin | Yol haritası, `supabase/.temp` temizliği, test ortamı | ✅ |
| 1 | Çekirdek sözleşmesi | Beceri haritası v1 (alan → beceri → hedef, BEP bağlantılı); deneme formatı v2 (ortam, kaynak, beş kademeli ipucu) | Bekliyor |
| 2 | Tek kapı | Tüm modüller denemeyi aynı yoldan gönderir; telemetri her modülde | Bekliyor |
| 3 | Çıktı katmanı | Bağımsız veli, öğretmen ve kurum görünümleri; kurum katmanı | Bekliyor |
| 4 | Pilot altyapısı | KVKK açık rıza, kimliksizleştirilmiş dışa aktarma, ön test / son test | Bekliyor |
| 5 | Sürüm | İçeriği çıkış alanlarına daraltma, test, mağaza | Bekliyor |

## Sonrası (bu yol haritasının dışında)

- Motorun saf Dart paketine (`packages/luluna_core`) ayrılması
- Öğretmen / veli için gerçek hayat gözlemi girişi
- Akıllı gözlük istemcisi
