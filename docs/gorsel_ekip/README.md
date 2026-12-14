# LuLuna — Ekip görsel paketleri

Patron isteği: görselleri betik yerine **yapay zekâ ile** üretmek. Her paket, ilgili soruyu ve görselin nasıl duracağını anlatır; İngilizce prompt kopyala-yapıştır.

## 1. Tur — bitti

| Kişi | Paket | Word dosyası | Adet |
|------|-------|--------------|------|
| **Sümeyye Doğan** | Kavramlar | `LuLuna_Sumeyye.docx` | 30 |
| **Ali Kerem** | Eş Anlamlılar | `LuLuna_Ali_Kerem.docx` | 30 |
| **Salih** | Zıt kavramlar | `LuLuna_Salih.docx` | 30 |
| **Ceren** | 5N1K | `LuLuna_Ceren.docx` | 30 |

## 2. Tur — kalan Türkçe

Her alt kategori ayrı Word. Kolay / orta / zor **aynı sahne**; 10 özgün çizim, 30 dosya adı.

| Alt kategori | Word dosyası | Adet | Özgün çizim |
|--------------|--------------|------|-------------|
| **Eş Anlamlılar** | `LuLuna_Es_Anlamlilar.docx` | 30 | 10 |
| **Eş Sesliler** | `LuLuna_Es_Sesliler.docx` | 30 | 10 |
| **Alfabetik Sıralama** | `LuLuna_Alfabetik_Siralama.docx` | 30 | 10 |
| **Kelime / Cümle Sıralama** | `LuLuna_Kelime_Cumle_Siralama.docx` | 33 | 33 (13 kelime + 10 eylem + 10 birleşik) |

Toplam bu tur: **123 madde, 63 özgün çizim** (ilk üç pakette kolay/orta/zor kopya).

Eş Anlamlılar hem 1. turdaki `LuLuna_Ali_Kerem.docx` hem bu listedeki `LuLuna_Es_Anlamlilar.docx` ile aynı 30 sorudur; yeni üretim için kategori dosyasını kullan.

## 3. Tur — matematik işlem

Her işlem ayrı Word. Kolay / orta: sayma görseli. Zor: hikâye sahnesi (ayrı prompt). Aynı düzen ikinci kez gelirse yeni prompt yok; PNG kopyalanır.

| Alt kategori | Word dosyası | Madde | Özgün çizim |
|--------------|--------------|------|-------------|
| **Toplama** | `LuLuna_Toplama.docx` | 30 | 30 |
| **Çıkarma** | `LuLuna_Cikarma.docx` | 30 | 30 |
| **Çarpma** | `LuLuna_Carpma.docx` | 30 | 30 |
| **Bölme** | `LuLuna_Bolme.docx` | 30 | 27 (3 orta soru kolay ile aynı) |

Toplam bu tur: **120 madde, 117 özgün çizim**.

## 4. Tur — sayı tanıma ve kesirler

Dört işlem paketinin altında, ayrı Word dosyaları. Aynı dilim / aynı nesne+adet ikinci kez gelirse yeni prompt yok.

| Alt kategori | Word dosyası | Madde | Özgün çizim |
|--------------|--------------|------|-------------|
| **Sayı Tanıma** | `LuLuna_Sayi_Tanima.docx` | 30 | 25 (5 orta = kolay kopya) |
| **Kesirler** | `LuLuna_Kesirler.docx` | 30 | 16 (aynı dilim düzeni kopya) |

Kesir prompt’u pasta grafiği (`pie chart`) demez; dilimler pizza gibi eşit olmalı (3’te 120°, 6’da 60°). Farklı boyutta dilim çıkarsa yeniden üret.

## 5. Tur — puzzle

Uygulama sahneyi **kendisi keser** (kolay 3, orta 5, zor 10 parça). Görselde yapboz çizgisi yok.

| Alt kategori | Word dosyası | Madde | Özgün çizim | Boyut |
|--------------|--------------|------|-------------|-------|
| **Puzzle** | `LuLuna_Puzzle.docx` | 30 | 30 | **1024×768 (4:3)** |

Kolay: 1×3 dikey dilim (üç büyük nesne). Orta: 1×5. Zor: 2×5; üst yarı boş kalmasın.

Puzzle mesajı (kopyala):

```
LuLuna puzzle görselleri. Ekteki Word: LuLuna_Puzzle.docx
Her maddede sahne tarifi ve İngilizce prompt var; Gemini / ChatGPT’ye yapıştır.
PNG 1024×768 (4:3), yazı/rakam yok, yapboz çizgisi çizme.
Dosya adını değiştirme. 30 ayrı çizim.
```

## 6. Tur — eşleştirme

Yazılı kart yerine tek nesne resmi. Kova başlığı (Kırmızı, Büyük…) uygulamada yazı kalır.

| Alt kategori | Word dosyası | Madde | Özgün çizim | Boyut |
|--------------|--------------|------|-------------|-------|
| **Eşleştirme** | `LuLuna_Eslestirme.docx` | 19 | 19 | **1024×1024 (kare)** |

Renk net, şekil silueti net; büyük nesne kartı doldurur, küçük nesne ortada minik kalır. `cat_elma.png` hem renk hem yenebilir sorusunda aynı.

Eşleştirme mesajı (kopyala):

```
LuLuna eşleştirme kartları. Ekteki Word: LuLuna_Eslestirme.docx
İngilizce prompt’u Gemini / ChatGPT’ye yapıştır.
PNG 1024×1024 kare, tek nesne, yazı yok, dosya adını değiştirme.
19 kart.
```

## 7. Tur — mantık

Örüntü renkleri uygulamada **renkli daire** (yazı yok, görsel üretilmez).  
Farklı olanı bul ve olay sıralama: kare kart.

| Alt kategori | Word dosyası | Madde | Özgün çizim | Boyut |
|--------------|--------------|------|-------------|-------|
| **Mantık** | `LuLuna_Mantik.docx` | 17 | 17 | **1024×1024 (kare)** |

8 kart uymayanı bul (meyve/araba, hayvan/masa) + 9 kart sıra (bitki, tavuk, gün).

Mantık mesajı (kopyala):

```
LuLuna mantık kartları. Ekteki Word: LuLuna_Mantik.docx
İngilizce prompt’u Gemini / ChatGPT’ye yapıştır.
PNG 1024×1024 kare, tek nesne, yazı yok, dosya adını değiştirme.
17 kart (farklı olanı bul + olay sıralama).
```

## Bu turda yok

- Matematik backlog (sayı sıralama, grafik, çetele…) ve diğer modüller (boyama, rutin).

## Arkadaşa kısa mesaj (kopyala)

```
LuLuna için görsel üretiyoruz. Sana düşen paket ekteki Word dosyası.
Her maddede soru, doğru cevap ve görsel tarifi var.
Alttaki İngilizce metni Gemini / ChatGPT görsel üretimine yapıştır.
PNG 1024×640 yatay, yazı/rakam yok, dosya adını değiştirme.
Kolay / orta / zor aynı çizim; üç dosya adına kopyala.
```

Kaynak sorular: `assets/curriculum/questions.json`. Tam müfredat listesi: `docs/GORSEL_URETIM_SORULAR.md`.
