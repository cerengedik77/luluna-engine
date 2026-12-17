# MEB OSB Destek Eğitim Programı Eğitsel Değerlendirme Formu -> Dart sabitleri.
# r=True: formun kendi cümlesi; r=False: kısaltılmış/özet ifade.
M = []
def mod(no, name, bolumler): M.append((no, name, bolumler))

mod(1, 'Öğrenmeye Destek', [
 ('Görsel Algı ve Bellek', [
   ('Nesne resimlerini gruplar.', '3/4', True),
   ('Örüntü oluşturur.', '3/4', True),
   ('Resimler arasındaki farkları işaretler.', '3/4', True),
   ('Parça-bütün ilişkisini kurar.', '100', True),
   ('Saklanan resimlerdeki nesnelerin adlarını ve olayları söyler.', '3/4', True)]),
 ('İşitsel Algı ve Bellek', [
   ('Farklı seslere tepki verir.', '3/4', False),
   ('Sesin kaynağını ve kategorisini gösterir/söyler.', '3/4', False),
   ('Söylenen sayı ve kelime dizisini tekrarlar.', '100', False)]),
 ('Dokunsal Algı ve Bellek', [
   ('Nesneleri dokunsal özelliklerine göre gruplar.', '3/4', False),
   ('Dokunduğu nesneleri istenen sırayla söyler.', '3/4', False)]),
 ('Motor Beceriler', [
   ('El-göz koordinasyonu becerilerini gösterir.', '3/4', False),
   ('El becerilerine yönelik çalışmalar yapar.', '3/4', False),
   ('Çizgi çalışmaları yapar.', '100', False)]),
])
mod(2, 'Dil, İletişim ve Oyun', [
 ('Söz Öncesi İletişim Dönemi', [
   ('Çeşitli sesler çıkarır.', '100', False),
   ('Yüz ifadelerine tepki verir.', '100', False),
   ('Jestlere tepki verir.', '100', False),
   ('Basit yönergelere tepki verir.', '100', False),
   ('İletişim işlevlerine uygun jest kullanır.', '100', False),
   ('Nesne ilişkilerini sözel olmayan davranışlarla gösterir.', '100', False),
   ('Ortak dikkat başlatır.', '100', False),
   ('Kendiliğinden taklit eder.', '100', False)]),
 ('Söz Dönemi Alıcı Dil', [
   ('Çeşitli yönergeleri yerine getirir.', '3/4', True),
   ('Kişilerin duyguları, niyetleri inançları gibi zihinsel durumları anlama ve ifade etmeye yönelik soruları yanıtlar', '100', True)]),
 ('Söz Dönemi İfade Edici Dil', [
   ('İlk sözcükleri üretir.', '100', False),
   ('Nesne ve ilişki sözcüklerini kullanır.', '100', False),
   ('Sorulara yanıt verir.', '100', False),
   ('Gelişmiş iletişim işlevlerine uygun sözcükler kullanır.', '100', False),
   ('Kurallı cümle kurar.', '100', False)]),
 ('Sembolik Oyun', [('Sembolik oyun oynar.', '100', False)]),
 ('Sosyal Oyun', [('Ortak oyun oynar.', '100', False)]),
 ('Alternatif İletişim', [('Fotoğraf, nesne veya cihaza dayalı iletişim araçlarını kullanır.', '100', False)]),
])
mod(3, 'Sosyal Beceriler', [
 ('İletişim ve Etkileşim', [
   ('Selamlaşır, vedalaşır.', '100', True),
   ('İletişim kurar.', '100', True),
   ('Sosyal etkileşimi düzenleyen becerileri gerçekleştirir.', '100', True)]),
 ('Duyguları Tanıma, Anlama ve İfade Etme', [
   ('Duyguları tanır.', '100', True),
   ('Kendisinin ve başkalarının duygularına uygun tepki verir.', '100', True)]),
 ('Duygu ve Davranış Yönetimi', [
   ('Başkalarından gelen isteklere uygun tepki verir.', '100', True),
   ('Tercihlerini uygun şekilde ifade eder.', '100', True),
   ('Olumsuz durumlara uygun tepki verir.', '100', True)]),
 ('Sosyal Problem Çözme', [
   ('Günlük yaşamda karşılaştığı sosyal problemleri çözer.', '100', True)]),
])
mod(4, 'Okuma ve Yazma', [
 ('Erken Okuryazarlık', [
   ('Sözcüklerin ses özelliklerini ayırt eder.', '100', True),
   ('Sözcüklerin hece özelliklerini ayırt eder.', '100', True),
   ('Sözcüklerin sesbirim özelliklerini ayırt eder.', '100', True),
   ('Gösterilen yazılı sözcüğü söyler.', '100', True),
   ('Yazının özelliklerini ayırt eder.', '100', True)]),
 ('İlk Okuma ve Yazma', [
   ('Tanıtılan sesi ayırt eder.', '100', True),
   ('Tanıtılan sesi okur.', '100', True),
   ('Tanıtılan sesi dik temel harflerle yazar.', '100', True),
   ('Tanıtılan sesi, hece ve sözcük içinde okur.', '100', True),
   ('Tanıtılan sesi, hece ve sözcük içinde dik temel harflerle yazar.', '100', True),
   ('Sesi, cümle ve metin içinde okur.', '100', True),
   ('Sesi, cümle içinde dik temel harflerle yazar.', '100', True)]),
 ('İşlevsel Okuma ve Yazma', [
   ('Belirlenen sözcüğü okur.', '100', True),
   ('Belirlenen sözcüğü görseli ile eşler.', '100', True),
   ('Günlük yaşamda işlevsel okumayı kullanır.', '100', True)]),
 ('Dil Bilgisi', [
   ('Sözcükteki harf sayısını söyler.', '100', True),
   ('Alfabedeki harfleri sırası ile söyler.', '100', True),
   ('Ünlü harfleri söyler', '100', True),
   ('Ünsüz harfleri söyler.', '100', True),
   ('Hece özelliklerini ayırt eder.', '100', True),
   ('Cümledeki sözcük türlerini ayırt eder.', '100', True),
   ('Yazılarında yazım kurallarına uyar.', '100', True),
   ('Yazılarında noktalama işaretlerine uyar.', '100', True)]),
 ('Okuduğunu Anlama', [
   ('Okuduğu kurgusal metin bulunan bilgi birimlerine yönelik sorulara cevap verir.', '100', True),
   ('Okuduğu bilgi veren metinle ilgili bilgi birimlerine yönelik sorular cevap verir.', '100', True),
   ('Okuduğu metnin ana fikrini konusunu söyler.', '100', True)]),
 ('Dinlediğini Anlama', [
   ('Dinleme kurallarına uyar.', '100', True),
   ('Betimlenen olay resmini gösterir.', '100', True),
   ('Dinleme ve takip becerileri gerektiren yönergeleri söylendiği sıra ile yerine getirir.', '100', True),
   ('Resimleri gösterilen çeşitli türde anlatıları dinledikten sonra ilgili sorulara cevap verir.', '100', True)]),
 ('Yazılı Anlatım', [
   ('Cümle oluşturarak yazar.', '100', True),
   ('Çeşitli türde metinler yazar.', '100', True)]),
])
mod(5, 'Erken Matematik', [
 ('Nesne Nitelikleri ve Ölçmeye Hazırlık', [
   ('İkiden fazla çokluğu miktarlarına göre sıralar.', '3/4', True),
   ('İkiden fazla nesne resmini büyüklüklerine göre sıralar.', '3/4', True),
   ('İkiden fazla nesne resmini uzunluklarına göre sıralar.', '3/4', True),
   ('İkiden fazla nesne resmini kalınlıklarına göre sıralar.', '3/4', True),
   ('İkiden fazla nesne resmini ağırlıklarına göre sıralar.', '3/4', True)]),
 ('Uzamsal İlişkiler', [
   ('Bir nesnenin bir başka nesnenin içinde-dışında olduğunu gösterir/söyler.', '3/4', True),
   ('Bir nesnenin bir başka nesnenin üstünde-altında olduğunu gösterir/söyler.', '3/4', True),
   ('Bir nesnenin bir başka nesnenin önünde-arkasında olduğunu gösterir/söyler.', '3/4', True),
   ('Bir nesnenin bir başka nesnenin sağında-solunda olduğunu gösterir/söyler.', '3/4', True),
   ('Bir nesne dizisinde gösterilen/söylenen nesnenin başta-ortada-sonda olduğunu söyler.', '3/4', True),
   ('Nesneleri/nesne resimlerini uzaklıklarına-yakınlıklarına göre sıralar.', '3/4', True),
   ('Nesneleri/nesne resimlerini yüksekliklerine-alçaklıklarına göre sıralar.', '3/4', True)]),
 ('Sayılar', [
   ('1-10 arası verilen bir sayıdan başlayarak 10’a kadar ileri doğru birer ritmik sayar.', '100', True),
   ('1-10 arası verilen bir sayıdan başlayarak geriye doğru birer ritmik sayar.', '100', True),
   ('Bir grup nesne içinden istenilen sayıda nesneyi sayar ve sayısını söyler.', '100', True),
   ('1-10 arası bir sayıyı ifade etmek için o sayı kadar şekil/çizgi/resim çizer.', '100', True),
   ('Rakamları okur.', '100', True),
   ('0-9 arasında söylenen bir rakamı yazar.', '100', True),
   ('1’den 10’a kadar verilen sayı dizisinde eksik bırakılan sayıyı/sayıları söyler/yazar.', '100', True),
   ('1-10 arasındaki iki sayıyı karşılaştırarak hangisinin büyük/küçük olduğunu söyler.', '100', True)]),
 ('Parça-Bütün İlişkisi', [
   ('Bütün, yarım, çeyrek olan nesne resmini gösterir.', '100', True),
   ('Bir bütünün iki yarımdan oluştuğunu söyler.', '100', True),
   ('Bir bütünün 4 çeyrekten oluştuğunu söyler.', '100', True),
   ('İki çeyreğin bir yarımı oluşturduğunu söyler.', '100', True)]),
 ('Erken Toplama ve Çıkarma', [
   ('Toplamı 10’u geçmeyen toplama işlemi gerektiren sözel problemleri zihinden toplama yaparak çözer.', '3/4', True),
   ('1-10 arasındaki sayılarla çıkarma gerektiren sözel problemleri zihinden çıkarma yaparak çözer.', '3/4', True)]),
 ('Geometri', [('Gösterilen geometrik şeklin adını söyler/gösterir.', '100', True)]),
 ('Ölçme', [
   ('Standart olmayan ölçme araçlarıyla ölçüm yapar.', '100', True),
   ('Farklı sürelere sahip olayları/olay resimlerini sıralar.', '100', True),
   ('Zaman kavramlarını konuşma içinde bağlama uygun kullanır.', '100', True)]),
 ('Veri', [('En çok iki veri grubuna sahip basit tablolarla ilgili sorulan sorulara cevap verir.', '100', True)]),
])
mod(6, 'Matematik (1. Düzey)', [
 ('Sayılar ve İşlemler', [
   ('1-20 arası verilen bir sayıdan başlayarak ileri doğru birer ritmik sayar.', '100', True),
   ('1’den 100’e kadar ileri doğru beşer ritmik sayar.', '100', True),
   ('20’den başlayarak geriye doğru birer ritmik sayar.', '100', True),
   ('1-20 arası bir grup nesne içinden istenen sayıda nesneyi sayarak ayırır.', '100', True),
   ('1’den 20’ye kadar verilen sayı dizisinde eksik bırakılan sayıyı/sayıları yazar.', '100', True),
   ('10-20 arasındaki iki sayıyı karşılaştırarak hangisinin büyük/küçük olduğunu söyler.', '100', True),
   ('Toplamı 20’yi geçmeyen sayılarla yapılan toplama işleminde verilmeyen toplananı yazar.', '3/4', True),
   ('Toplamı 20’yi geçmeyen sayılar ile bir toplama işlemi gerektiren problemleri çözer.', '3/4', True),
   ('20’ye kadar olan sayılarla çıkarma işlemi yapar.', '3/4', True),
   ('1-20 arası sayılar ile bir çıkarma işlemi gerektiren problemleri çözer.', '3/4', True),
   ('Bütün ile yarımı ilişkilendirir.', '100', True)]),
 ('Geometri', [
   ('Günlük hayatta kullanılan basit cisimleri, özelliklerine göre sınıflandırarak geometrik şekillerle ilişkilendirir.', '3/4', True),
   ('Uzamsal (durum, yer, yön) ilişkileri söyler.', '100', True),
   ('Örüntüde eksik bırakılan ögeleri belirleyerek örüntüyü tamamlar.', '3/4', True)]),
 ('Ölçme', [
   ('Bir uzunluğu ölçmek için standart olmayan uygun ölçme aracı ile ölçme yapar.', '100', True),
   ('1, 5, 10, 25, 50 kuruş ve 1, 5, 10, 20, 50 TL değerindeki paraları ayırt eder.', '100', True),
   ('Yarım saatleri okur.', '3/4', True),
   ('Takvim üzerinde günü, haftayı ve ayı belirtir.', '100', True),
   ('Nesneleri kütleleri yönünden sıralar.', '100', True),
   ('En az üç özdeş kaptaki sıvı miktarını sıralar.', '100', True)]),
 ('Veri İşleme', [
   ('En çok iki veri grubuna sahip basit tabloları okur.', '100', True),
   ('Çetele, sıklık tablosu, nesne, şekil ve sütun grafiği oluşturur.', '100', True)]),
])
mod(7, 'Birey ve Çevre', [
 ('Aile ve Evde Hayat', [
   ('Kimlik ve kişisel bilgilerini paylaşır.', '100', True),
   ('Aile bireylerini ve görevlerini ayırt eder.', '100', True),
   ('Evdeki bölümleri, eşyaları ve işlevlerini ayırt eder.', '100', True)]),
 ('Eğitim Merkezinde Hayat', [('Eğitim merkezindeki personeli/bölümleri/kuralları ayırt eder.', '100', True)]),
 ('Vücudumuz ve Sağlıklı Hayat', [
   ('Vücudun bölümlerini ve işlevlerini ayırt eder.', '100', True),
   ('Duyu organlarını ve işlevlerini ayırt eder.', '100', True),
   ('Özel bölgelerini ayırt eder.', '100', True),
   ('İç organları ve işlevlerini ayırt eder.', '3/4', True),
   ('Sağlığa yararlı ve zararlı besin maddelerini ayırt eder.', '3/4', True),
   ('Sağlıklı yaşam için yapılması gerekenleri ayırt eder.', '3/4', True),
   ('Hastalıklara karşı yapılması gerekenleri ayırt eder.', '3/4', True)]),
 ('Güvenli Hayat', [
   ('Güvenlik çemberinde yer alan kişileri ayırt eder.', '100', True),
   ('Uygun olmayan dokunmalardan korunmak için yapılması gerekenleri ayırt eder.', '3/4', True),
   ('Basit kaza ve yaralanmalar ile bu durumlara karşı yapılması gerekenleri ayırt eder.', '3/4', True)]),
 ('Sosyal Çevrede Hayat', [
   ('Yakın çevresindeki kişileri ayırt eder.', '3/4', True),
   ('Meslekleri ayırt eder.', '3/4', True),
   ('Taşıtları türlerine göre ayırt eder.', '3/4', True),
   ('Trafik kurallarını ayırt eder.', '3/4', True),
   ('Alışveriş yerlerini ayırt eder.', '3/4', True),
   ('İletişim araçlarını ayırt eder.', '3/4', True)]),
 ('Doğada Hayat', [
   ('Canlı ve cansız varlıkları özelliklerine göre ayırt eder.', '100', True),
   ('Gök cisimlerini ayırt eder.', '100', True),
   ('Günün bölümlerini ve günün bölümlerinde yapılanları ayırt eder.', '100', True),
   ('Günleri söyler.', '100', True),
   ('Mevsimleri özelliklerine göre ayırt eder.', '100', True),
   ('Ayları söyler.', '100', True),
   ('Yılın bölümlerinin ögelerini söyler.', '100', True),
   ('Günlük yaşamında zaman kavramlarını doğru şekilde kullanır.', '100', True),
   ('Doğa olaylarını açıklar.', '100', True),
   ('Doğal afetleri ayırt eder.', '100', True)]),
 ('Ülkemizde Hayat', [
   ('Ülkemiz hakkında temel bilgileri ayırt eder.', '100', True),
   ('Ülkemizde görülen iklim, bitki örtüsü, yeryüzü şekilleri ve nüfus özelliklerini söyler.', '100', True),
   ('Yerleşim birimleri ile ilgili temel bilgileri söyler.', '100', True),
   ('Atatürk ile ilgili temel bilgileri ayırt eder.', '100', True),
   ('Ulusal ve dini bayramlar ile ilgili temel bilgileri ayırt eder.', '100', True)]),
])
mod(8, 'Öz Bakım Becerileri', [
 ('Kişisel Bakım ve Temizlik', [('Kişisel bakım ve temizlik becerilerini yapar.', '100', False)]),
 ('Tuvalet Kontrolü ve Becerileri', [('Tuvaletini bağımsız olarak yapar.', '100', False)]),
 ('Giyinme ve Soyunma', [
   ('Giysilerini çıkarır ve giyer.', '100', False),
   ('Giysilerdeki kapatma aparatlarını açıp kapatır.', '100', False),
   ('Giysiyi tamamlayan aksesuarları kullanır.', '100', False),
   ('Yer, zaman ve cinsiyete uygun giyinir.', '100', False)]),
 ('Yemek Yeme ve İçme', [
   ('Yeme becerilerini yapar.', '100', False),
   ('İçme becerilerini yapar.', '100', False)]),
 ('Mutfak Becerileri', [
   ('Basit yiyecek hazırlar.', '100', False),
   ('Yemek pişirir.', '100', False),
   ('İçecek hazırlar.', '100', False),
   ('Yemek masasını hazırlar ve toplar.', '100', False)]),
 ('Ev Araç Gereçlerini Kullanma', [
   ('Ev araç-gereçlerini kullanır.', '100', False),
   ('Kişisel elektronik ve elektrikli cihazları kullanır.', '100', False)]),
 ('Giysi Düzeni ve Bakımı', [
   ('Giysilerin düzenini sağlar.', '100', False),
   ('Giysilerin bakımını yapar.', '100', False)]),
 ('Ev Düzeni ve Bakımı', [('Ev içi temizlik ve düzeni sağlar.', '100', False)]),
])
mod(9, 'Günlük Yaşam Becerileri', [
 ('Güvenlik', [
   ('Mahremiyetini korur.', '100', False),
   ('Farklı ortamlardaki risk ve tehlikelere karşı kendini korur.', '100', False),
   ('Acil durumlarda güvenliğini sağlar.', '100', False),
   ('Trafikte kendi güvenliğini sağlar.', '100', False)]),
])
mod(10, 'Toplumsal Yaşam Becerileri', [
 ('Alışveriş', [('Alışveriş yapar.', '100', False)]),
 ('Sosyal Mekânlar', [('Sosyal mekânları kullanır.', '100', False)]),
 ('Kurum ve Kuruluşlar', [('Kurum ve kuruluşları kullanır.', '100', False)]),
 ('Ulaşım ve İletişim', [
   ('Şehir içi ulaşım hizmetlerini kullanır.', '100', False),
   ('Şehirlerarası ulaşım hizmetlerini kullanır.', '100', False),
   ('İletişim hizmetlerini kullanır.', '100', False)]),
 ('Günlük Yaşamı Planlama', [('Günlük yaşamını planlar.', '100', False)]),
])

def q(s): return "'" + s.replace("\\","\\\\").replace("'", "\\'") + "'"
out = ["// OTOMATİK ÜRETİLDİ: tool/gen_meb_form.py. Elle düzenlemeyin.",
"// Kaynak: MEB, Otizm Spektrum Bozukluğu Olan Bireyler İçin Destek Eğitim",
"// Programı Eğitsel Değerlendirme Formu (RAM'larda yayımlanan kopya, 2022).",
"// resmi=true: formdaki cümle; resmi=false: kısaltılmış ifade (resmî metin",
"// için forma bakılmalı).",
"",
"import 'meb_form_models.dart';",
"",
"const mebOsbForm = <MebModule>["]
total=0
for no,name,bols in M:
    out.append(f"  MebModule({no}, {q(name)}, [")
    for bi,(bname,items) in enumerate(bols,1):
        out.append(f"    MebSection({bi}, {q(bname)}, [")
        for si,(t,o,r) in enumerate(items,1):
            total+=1
            crit = 'MebCriterion.threeOfFour' if o=='3/4' else 'MebCriterion.all'
            out.append(f"      MebGoal('{no}.{bi}.{si}', {q(t)}, {crit}, resmi: {'true' if r else 'false'}),")
        out.append("    ]),")
    out.append("  ]),")
out.append("];")
out.append(f"\nconst mebOsbFormGoalCount = {total};")
open('/home/claude/luluna-engine/lib/features/meb_form/domain/meb_osb_form.dart','w').write("\n".join(out)+"\n")
print(total)
