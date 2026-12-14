# LuLuna — 15 dk pro demo senaryosu

Hesaplar (Demo Mode): `teacher@demo.com` · `student@demo.com` · `veli@demo.com` — şifre: `demo1234`

Önkoşul: Temiz oturum veya çıkış yapılmış uygulama. Rozet: **Demo Mode — yerel**.

---

## Zaman çizelgesi

| Dk | Rol | Ne göster |
|----|-----|-----------|
| 0–1 | — | Giriş yolu kartları (Veli/Çocuk vs Öğretmen), Demo rozeti |
| 1–5 | Öğretmen | Ödev + (opsiyonel) kavram/AI |
| 5–10 | Öğrenci | Bugünkü çalışmalar + 1 oturum |
| 10–13 | Veli | İlerleme / ödev izleme / erişilebilirlik |
| 13–15 | — | Bilinen kısıtlar (rozet veya `/info/limitations`) |

---

## Adım adım

### 0–1 · Açılış
1. Uygulamayı aç → **Veli / Çocuk** ve **Öğretmen** kartları eşit.
2. Demo Mode rozetine dikkat çek (veya dokun → kısıtlar).

### 1–5 · Öğretmen
1. **Öğretmen Girişi** → `teacher@demo.com` / `demo1234`.
2. KVKK / izinler (ilk kez) — kısa geç.
3. Panel: öğrenci listesi → **Ödevler** → bir ödev ata (veya mevcutu göster).
4. İsteğe bağlı: Kavram / AI içerik ekranı (1 ekran).
5. Çıkış (onay diyaloğu).

### 5–10 · Öğrenci
1. **Veli / Çocuk Girişi** → `student@demo.com` / `demo1234`.
2. Ana: **Bugün** sekmesi → açık ödev / çalışmalar.
3. Bir etkinlik oturumu bitir (kısa matematik veya dil).
4. Erişilebilirlik ikonu → yazı boyutu / yüksek kontrast (1 dokunuş).
5. Çıkış.

### 10–13 · Veli
1. Aynı yol → `veli@demo.com` / `demo1234`.
2. Veli paneli: ilerleme özeti, ödev listesi (izleme; öğrenme ızgarası yok).
3. Çocuk profili / erişilebilirlik kısaca.
4. Çıkış.

### 13–15 · Şeffaflık
1. Demo rozetine bas → **Bilinen kısıtlar** (1 dk).
2. Kapanış cümlesi: *“Pro demo hazır; mağaza için gerçek keystore + Supabase yapılandırması ayrı adım.”*

---

## Söylememen gerekenler
- “Canlı kriz izleme / E2E şifreleme / ESP32” — ürün vaadi değil.
- “Production cloud sync çalışıyor” — Demo Mode’da yerel.

## Yedek (bir şey kırılırsa)
- Ödev boşsa: Öğrenme sekmesinden herhangi bir hub’ı aç.
- STT yoksa: konuşma ekranında **Demo ses tanıma** banner’ını göster, geç.
