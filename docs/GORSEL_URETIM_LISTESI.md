# LuLuna — Görsel üretim listesi (arkadaş / illustrator teslimi)

| Tarih | 21 Ağustos 2026 |
|-------|-----------------|
| Sürüm | uygulama `1.0.1+2` |
| Durum | Eğitim görselleri **henüz yok**; sorularda `imageUrl = null`, UI’da ikon / “görsel yok” |

Bu belge: **hangi görseller üretilecek**, nasıl teslim edilecek, öncelik sırası.  
Teknik entegrasyon (kod / `questions.json` bağlama) sonra yapılır; şimdilik **dosya + doğru konu** yeterli.

---

## 1. Stil kuralları (zorunlu)

Özel eğitim / çocuk uygulaması:

- Sade, düz arka plan; **yüksek kontrast**
- Az nesne; kalabalık yok
- **Görselin içinde yazı / rakam / watermark yok**
- Sayılabilir nesnelerde sayı **tam** ve net ayrılmış (yan yana, örtüşmesin)
- Sevimli ama abartısız; gerçekçi-basit worksheet stili
- Format: **PNG**, **1024×640** (16:10 yatay). Uygulama kutusu kare değil.
- Dosya adı: aşağıdaki `filename` ile birebir (küçük harf, `_` ile)

Teslim klasör önerisi (zip):

```
luluna-images/
  P0_base/
  P1_aac_memory_concept/
  P2_curriculum_math/     # veya manifest id’si ile
  P3_curriculum_lang/
  P4_modules/
```

---

## 2. Öncelik dalgaları

| Dalga | Ne | Adet (yaklaşık) | Neden |
|-------|-----|-----------------|--------|
| **P0** | Temel nesne seti (tek nesne) | ~15 | Matematik / dil / hafıza / sınıflama ortak |
| **P1** | AAC + hafıza + kavram | ~20 | Günlük kullanım ekranları |
| **P2** | Matematik soru görselleri | 180 | Öğrenci matematik kitleri |
| **P3** | Dil (görsele bağlı) | 90 | Kavramlar + eş sesliler + 5N1K |
| **P4** | Oyun / rutin / senaryo | ~80+ | Boyama, puzzle, rutin, restoran, biliş |
| **Tam batch** | Tüm `manifest.json` | **930** | İleride otomatik üretim de mümkün |

Öneri: önce **P0 + P1**, sonra P2 (sayma). 930’u tek seferde istemeyin.

Tam prompt listesi: `docs/GORSEL_URETIM_SORULAR.md` (her soru + çizilecek içerik).  
Makine okunur: `docs/gorsel_uretim_sorular.json`.

---

## 3. P0 — Temel nesne seti (tek merkezli nesne)

Her biri: **1 nesne**, beyaz/açık düz zemin, çerçeve yok.

| # | filename | Konu (TR) | Subject (EN) |
|---|----------|-----------|--------------|
| 1 | `base_elma.png` | Kırmızı elma | Red apple |
| 2 | `base_top.png` | Renkli top | Ball |
| 3 | `base_kalem.png` | Sarı kalem | Yellow pencil |
| 4 | `base_kitap.png` | Mavi kitap | Blue book |
| 5 | `base_balik.png` | Balık | Fish |
| 6 | `base_yildiz.png` | Sarı yıldız | Yellow star |
| 7 | `base_cicek.png` | Çiçek | Flower |
| 8 | `base_araba.png` | Araba | Car |
| 9 | `base_kus.png` | Kuş | Bird |
| 10 | `base_karpuz.png` | Karpuz dilimi veya bütün | Watermelon |
| 11 | `base_kedi.png` | Kedi | Cat |
| 12 | `base_gunes.png` | Güneş | Sun |
| 13 | `base_ekmek.png` | Ekmek | Bread |
| 14 | `base_kalp.png` | Kırmızı kalp | Heart |
| 15 | `base_havuc.png` | Havuç (opsiyonel sebze) | Carrot |

---

## 4. P1 — AAC / hafıza / kavram

### 4.1 AAC iletişim panosu (kare sembol)

| # | filename | Konu |
|---|----------|------|
| 1 | `aac_su.png` | Su bardağı — “Su istiyorum” |
| 2 | `aac_aciktim.png` | Yemek tabağı — “Acıktım” |
| 3 | `aac_yardim.png` | Yardım isteyen çocuk / el |
| 4 | `aac_tuvalet.png` | Tuvalet sembolü |
| 5 | `aac_mola.png` | Mola / dinlenme |
| 6 | `aac_evet.png` | Evet (onay) |
| 7 | `aac_hayir.png` | Hayır (red) |
| 8 | `aac_daha_fazla.png` | Daha fazla |

### 4.2 Hafıza eşleştirme kartları (kare, çift aynı)

| # | filename | Konu |
|---|----------|------|
| 1–8 | `memory_elma.png`, `memory_top.png`, `memory_kedi.png`, `memory_gunes.png`, `memory_yildiz.png`, `memory_kitap.png`, `memory_araba.png`, `memory_balik.png` | Aynı konular; hafıza için sade siluet / flat |

### 4.3 Kavram motoru (tek kavram)

| # | filename | Konu |
|---|----------|------|
| 1 | `concept_elma.png` | Tek kırmızı elma |
| 2 | `concept_kedi.png` | Tek kedi |
| 3 | `concept_mutlu.png` | Gülümseyen çocuk yüzü |
| 4 | `concept_okul.png` | Basit okul binası |

---

## 5. P2 — Matematik (çocuk soruları: elma, top, …)

Kaynak: `tools/image_batch/manifest.json` → `area: mathematics` (**180 görsel**).

Dosya adı = `id` + `.png` örneği: `math_number_recognition_easy_01.png`

### 5.1 Sayı tanıma (30) — öncelikli

Nesneler döngüsü: **elma, top, kalem, kitap, balık, yıldız, çiçek, araba, kuş, karpuz**  
Her biri easy/medium/hard’da farklı sayılar. **Sayılabilir nesne en fazla 12** (çizilebilir kalsın).

Örnek:

| id | Soru | Görselde olması gereken |
|----|------|-------------------------|
| `math_number_recognition_easy_01` | Görselde kaç elma vardır? | **Tam 1** elma |
| `math_number_recognition_easy_02` | Kaç top var? | **Tam 2** top |
| `math_number_recognition_easy_03` | Kaç kalem var? | **Tam 3** kalem |
| `math_number_recognition_easy_06` | Kaç yıldız var? | **Tam 6** yıldız |
| … | … | `answer` alanındaki sayı kadar |

Bölme: kutulara eşit paylaşım; soru **“Her kutuda kaç karpuz olur?”** gibi nesne adıyla biter. 40 nesne çizilmez.

### 5.2 Diğer matematik becerileri (her biri 30)

| skill | Ne çizilecek |
|-------|----------------|
| `addition` | İki ayrı grup nesne (sol + sağ) |
| `subtraction` | Kalanlar net; gidenler silik/üstü çizili |
| `multiplication` | Eşit gruplar |
| `division` | Kutulara eşit paylaşım |
| `fractions` | Daire/çubuk dilimler boyalı — **yazı yok** |

Prompt’lar manifest’te hazır (`imagePrompt`).

---

## 6. P3 — Dil

Görsel **yalnızca görsele bağlı** kitlerde:

| skill | Adet | Konu özeti |
|-------|------|------------|
| `concepts` | 30 | Büyük/küçük, uzun/kısa… (iki nesne yan yana) |
| `homophones` | 30 | Tek net anlam (kar, gül, çay…) |
| `five_w1h` | 30 | Kim / ne / nerede sahneleri |

**Görsel yok** (yalnızca metin + şık): zıt kavramlar, eş anlamlılar, alfabetik, cümle seçme.

---

## 7. P4 — Modül görselleri (ikon yerine)

### 7.1 Sınıflama / eşleştirme

Yazı kartının yerine **kare PNG**. Prompt paketi: `docs/gorsel_ekip/LuLuna_Eslestirme.docx`. Boyut **1024×1024**. Yazı yok.

| filename | Konu | Grup ipucu |
|----------|------|------------|
| `cat_elma.png` | Elma (kırmızı) | renk + yenebilir |
| `cat_kalp.png` | Kalp | kırmızı |
| `cat_gokyuzu.png` | Gökyüzü / bulut | mavi |
| `cat_balik.png` | Balık | mavi |
| `cat_top.png` | Top | yuvarlak |
| `cat_gunes.png` | Güneş | yuvarlak |
| `cat_kutu.png` | Kutu | köşeli |
| `cat_kitap.png` | Kitap | köşeli |
| `cat_fil.png` | Fil (kartı doldurur) | büyük |
| `cat_otobus.png` | Otobüs (kartı doldurur) | büyük |
| `cat_karinca.png` | Karınca (ortada küçük) | küçük |
| `cat_dugme.png` | Düğme (ortada küçük) | küçük |
| `cat_ekmek.png` | Ekmek | yenebilir |
| `cat_tas.png` | Taş | yenmez |
| `cat_kalem.png` | Kalem | yenmez |
| `cat_defter.png` | Defter | okul |
| `cat_silgi.png` | Silgi | okul |
| `cat_tencere.png` | Tencere | mutfak |
| `cat_tabak.png` | Tabak | mutfak |

### 7.2 Boyama anahatları (kalın siyah çizgi, içi boş)

`coloring_ev.png`, `coloring_elma.png`, `coloring_araba.png`, `coloring_gunes.png`, `coloring_cicek.png`, `coloring_kedi.png`, `coloring_balik.png`, `coloring_yildiz.png`, `coloring_kalp.png`, `coloring_balon.png`

### 7.3 Puzzle kaynak (4:3, uygulama keser)

Uygulama 3 / 5 / 10 parçaya böler. Görsel **bütün** olsun; yapboz çizgisi yok. PNG **1024×768**. Prompt paketi: `docs/gorsel_ekip/LuLuna_Puzzle.docx`.

| filename | Seviye | Konu |
|----------|--------|------|
| `puzzle_easy_01.png` … `puzzle_easy_10.png` | Kolay (1×3) | Üç büyük nesne: ev+güneş, kedi, köpek, araba, balık… |
| `puzzle_medium_01.png` … `puzzle_medium_10.png` | Orta (1×5) | Soldan sağa 5 nesne: park, çiftlik, meyve, sokak… |
| `puzzle_hard_01.png` … `puzzle_hard_10.png` | Zor (2×5) | Üst+alt dolu sahne: park, sahil, mutfak, kış… |

### 7.4 Rutin adımları (kare)

Sabah / okul / yemek sonrası / uyku / dışarı — adım başına 1:

`routine_uyan.png`, `routine_dis.png`, `routine_giyin.png`, `routine_canta.png`, `routine_yuz_yika.png`, `routine_uniforma.png`, `routine_kahvalti.png`, `routine_kapi.png`, `routine_tesekkur.png`, `routine_tabak.png`, `routine_el_yika.png`, `routine_pijama.png`, `routine_kitap.png`, `routine_isik.png`, `routine_ayakkabi.png`, `routine_mont.png`, `routine_anahtar.png`, `routine_kilitle.png`

### 7.5 Restoran senaryosu

`scenario_restoran.png`, `scenario_pizza.png`, `scenario_para_20.png`, `scenario_para_50.png`, `scenario_para_100.png`

### 7.6 Konuşma / duygu

`speech_elma.png`, `speech_susuzluk.png`, `speech_uzgun.png`

### 7.7 Biliş / mantık

Örüntü kırmızı-mavi **uygulamada renkli daire** (PNG yok). Kartlar: `docs/gorsel_ekip/LuLuna_Mantik.docx`, **1024×1024**.

Farklı olanı bul: `cog_elma.png`, `cog_armut.png`, `cog_muz.png`, `cog_araba.png`, `cog_kedi.png`, `cog_kopek.png`, `cog_kus.png`, `cog_masa.png`

Olay sıralama: `cog_seq_tohum.png`, `cog_seq_filiz.png`, `cog_seq_agac.png`, `cog_seq_yumurta.png`, `cog_seq_civciv.png`, `cog_seq_tavuk.png`, `cog_seq_sabah.png`, `cog_seq_ogle.png`, `cog_seq_aksam.png`

---

## 8. Arkadaşınıza net brief (kopyala-yapıştır)

> LuLuna özel eğitim uygulaması için görsel üretiyoruz.  
> **Stil:** sade zemin, yüksek kontrast, az nesne, görselde yazı yok, sayılar tam doğru.  
> **Format:** PNG, 1024×640 (16:10 yatay).  
> **Önce üret:** P0 (15 temel nesne) + P1 (AAC 8 + memory 8 + concept 4).  
> **Sonra:** Matematik sayma 30 (`math_number_recognition_*`) — her görselde `answer` kadar nesne.  
> Tam liste ve İngilizce prompt’lar: projede `tools/image_batch/manifest.json` (930 satır).  
> Teslim: zip + bu listedeki dosya adlarıyla.

---

## 9. Siz (entegrasyon) — arkadaş teslim ettikten sonra

1. Dosyaları `assets/curriculum/images/` (veya modül klasörleri) altına koy  
2. `pubspec.yaml` assets güncelle  
3. `questions.json` / kodda `imageUrl` bağla  
4. İsteğe bağlı: `tools/image_batch/upload_approved.py`

---

## 10. Özet sayılar

| Paket | Adet |
|-------|------|
| P0 temel | 15 |
| P1 AAC+memory+concept | 20 |
| P2 matematik (manifest) | 180 |
| P3 dil (manifest, görsel gereken) | 90 |
| P4 modüller (bu listedeki) | ~70 |
| **İlk teslim önerisi (P0+P1)** | **~35** |
| Tam müfredat batch | **930** |
