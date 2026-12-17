# Metrik dayanakları (pilot sürümü)

Ayrıntılı araştırma: https://claude.ai/artifact/7DpKGV5rT4WL678hJPPeTj

## Seviye: yaş değil, beceri düzeyi
- Giriş değerlendirmesi (`lib/features/placement`): yetişkinle, ipucusuz ve geri bildirimsiz.
  Her alanda kolay 2 soru → ikisi doğruysa orta 2 → ikisi doğruysa zor 2.
- Başlangıç düzeyi: Temel (kolayda hiç doğru yok) · Kolay · Orta · Zor.
- Üst seviyeler kilitli; kayıtlı seviyede son 10 denemede %80 doğru ya da öğretmen onayı ile açılır.
- Ön koşul listesi (4 madde) ürün önerisidir; akademik ortakla gözden geçirilecek.
- Dayanak: MEB OSB Destek Eğitim Programı (0–99 yaş; ön değerlendirme), Özel Eğitim Kurumları
  Yönetmeliği md. 3(c) BEP performansa göre, md. 3(i) takvim yaşı + gelişim özellikleri.

## Raporlanan metrikler (öğretmen paneli → "BEP Hedefleri")
| Metrik | Dayanak |
|---|---|
| Bağımsız doğru yüzdesi | Ölçüt bağımlı test, BEP ölçüt alanı |
| İpucu düzeyi (jestsel, sözel, görsel, model, fiziksel) | MEB programı ipucu türleri |
| İpucu beklemeden doğru | Sabit bekleme süreli öğretim |
| Ölçüt (öğretmen girer, varsayılan %80 × 3 oturum) ve ulaşma tarihi | BEP ölçüt alanı, Performans Kayıt Formu |
| Ölçüte kadar oturum | ABA "trials to criterion" |
| Aşama: edinim → akıcılık → kalıcılık → genelleme | Öğretim hiyerarşisi, MEB yoklama oturumu ve genelleme |
| Tepki türü (eşleme, ayırt etme, sıralama, söyleme…) | MEB hedef davranış yazımı |

## Raporlanmayanlar (iç sinyal)
Aşırı yüklenme skoru, rastgele dokunma, hareketsizlik, ekran süresi: yalnızca mola ve
sadeleştirme kararı için. Öğretmen ve veli ekranında metrik olarak gösterilmez.

## MEB eşlemesi
`mebBySkill` (skill_map.dart) ve `docs/BEP_ESLESTIRME.csv`. Modül/bölüm adları program metninden;
oyunun hangi bölüme düştüğü öneridir, BEP ekibi onaylar. Doğrulanmış hedef: 3.2.1 Duyguları tanır.

## MEB OSB Eğitsel Değerlendirme Formu (RAM)
- Kaynak: MEB "Otizm Spektrum Bozukluğu Olan Bireyler İçin Destek Eğitim Programı Eğitsel
  Değerlendirme Formu" (RAM'larda "Performans Belirleme Formu"). 10 modül, 188 hedef,
  ölçüt 3/4 ya da %100, sonuç "+/−", 5 değerlendirme turu, modül önerileri.
- Veri: `lib/features/meb_form/domain/meb_osb_form.dart` (`tool/gen_meb_form.py` ile üretilir).
  `resmi: false` olan hedefler kısaltılmış ifadedir; resmî metin forma göre düzeltilmeli.
- Otomatik "+/−": `mebGoalsByCategory` ile tablette ölçülen hedefler; son 4 ilk denemeden
  ölçüt kadarı bağımsız doğruysa "+". İpucuyla doğru "+" sayılmaz (MEB performans kaydı kuralı).
- Öncelik: öğretmen işareti > uygulama verisi > aile gözlemi (giriş değerlendirmesi).
- Raporlar (PDF): RAM için Eğitsel Performans Özeti (yapabildikleri, kazanılmamış hedefler,
  modül önerileri, turlar) ve Dönem Sonu Bireysel Performans Raporu (hedef × ay +/−).
- Yardım kodları: B, Sİ, MO, FY (MEB performans kayıt tablosu); Jİ, Gİ (2026 programının
  jest ve görsel ipucu türleri için uygulama kısaltması).
