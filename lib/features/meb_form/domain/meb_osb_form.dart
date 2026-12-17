// OTOMATİK ÜRETİLDİ: tool/gen_meb_form.py. Elle düzenlemeyin.
// Kaynak: MEB, Otizm Spektrum Bozukluğu Olan Bireyler İçin Destek Eğitim
// Programı Eğitsel Değerlendirme Formu (RAM'larda yayımlanan kopya, 2022).
// resmi=true: formdaki cümle; resmi=false: kısaltılmış ifade (resmî metin
// için forma bakılmalı).

import 'meb_form_models.dart';

const mebOsbForm = <MebModule>[
  MebModule(1, 'Öğrenmeye Destek', [
    MebSection(1, 'Görsel Algı ve Bellek', [
      MebGoal('1.1.1', 'Nesne resimlerini gruplar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('1.1.2', 'Örüntü oluşturur.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('1.1.3', 'Resimler arasındaki farkları işaretler.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('1.1.4', 'Parça-bütün ilişkisini kurar.', MebCriterion.all, resmi: true),
      MebGoal('1.1.5', 'Saklanan resimlerdeki nesnelerin adlarını ve olayları söyler.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(2, 'İşitsel Algı ve Bellek', [
      MebGoal('1.2.1', 'Farklı seslere tepki verir.', MebCriterion.threeOfFour, resmi: false),
      MebGoal('1.2.2', 'Sesin kaynağını ve kategorisini gösterir/söyler.', MebCriterion.threeOfFour, resmi: false),
      MebGoal('1.2.3', 'Söylenen sayı ve kelime dizisini tekrarlar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(3, 'Dokunsal Algı ve Bellek', [
      MebGoal('1.3.1', 'Nesneleri dokunsal özelliklerine göre gruplar.', MebCriterion.threeOfFour, resmi: false),
      MebGoal('1.3.2', 'Dokunduğu nesneleri istenen sırayla söyler.', MebCriterion.threeOfFour, resmi: false),
    ]),
    MebSection(4, 'Motor Beceriler', [
      MebGoal('1.4.1', 'El-göz koordinasyonu becerilerini gösterir.', MebCriterion.threeOfFour, resmi: false),
      MebGoal('1.4.2', 'El becerilerine yönelik çalışmalar yapar.', MebCriterion.threeOfFour, resmi: false),
      MebGoal('1.4.3', 'Çizgi çalışmaları yapar.', MebCriterion.all, resmi: false),
    ]),
  ]),
  MebModule(2, 'Dil, İletişim ve Oyun', [
    MebSection(1, 'Söz Öncesi İletişim Dönemi', [
      MebGoal('2.1.1', 'Çeşitli sesler çıkarır.', MebCriterion.all, resmi: false),
      MebGoal('2.1.2', 'Yüz ifadelerine tepki verir.', MebCriterion.all, resmi: false),
      MebGoal('2.1.3', 'Jestlere tepki verir.', MebCriterion.all, resmi: false),
      MebGoal('2.1.4', 'Basit yönergelere tepki verir.', MebCriterion.all, resmi: false),
      MebGoal('2.1.5', 'İletişim işlevlerine uygun jest kullanır.', MebCriterion.all, resmi: false),
      MebGoal('2.1.6', 'Nesne ilişkilerini sözel olmayan davranışlarla gösterir.', MebCriterion.all, resmi: false),
      MebGoal('2.1.7', 'Ortak dikkat başlatır.', MebCriterion.all, resmi: false),
      MebGoal('2.1.8', 'Kendiliğinden taklit eder.', MebCriterion.all, resmi: false),
    ]),
    MebSection(2, 'Söz Dönemi Alıcı Dil', [
      MebGoal('2.2.1', 'Çeşitli yönergeleri yerine getirir.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('2.2.2', 'Kişilerin duyguları, niyetleri inançları gibi zihinsel durumları anlama ve ifade etmeye yönelik soruları yanıtlar', MebCriterion.all, resmi: true),
    ]),
    MebSection(3, 'Söz Dönemi İfade Edici Dil', [
      MebGoal('2.3.1', 'İlk sözcükleri üretir.', MebCriterion.all, resmi: false),
      MebGoal('2.3.2', 'Nesne ve ilişki sözcüklerini kullanır.', MebCriterion.all, resmi: false),
      MebGoal('2.3.3', 'Sorulara yanıt verir.', MebCriterion.all, resmi: false),
      MebGoal('2.3.4', 'Gelişmiş iletişim işlevlerine uygun sözcükler kullanır.', MebCriterion.all, resmi: false),
      MebGoal('2.3.5', 'Kurallı cümle kurar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(4, 'Sembolik Oyun', [
      MebGoal('2.4.1', 'Sembolik oyun oynar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(5, 'Sosyal Oyun', [
      MebGoal('2.5.1', 'Ortak oyun oynar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(6, 'Alternatif İletişim', [
      MebGoal('2.6.1', 'Fotoğraf, nesne veya cihaza dayalı iletişim araçlarını kullanır.', MebCriterion.all, resmi: false),
    ]),
  ]),
  MebModule(3, 'Sosyal Beceriler', [
    MebSection(1, 'İletişim ve Etkileşim', [
      MebGoal('3.1.1', 'Selamlaşır, vedalaşır.', MebCriterion.all, resmi: true),
      MebGoal('3.1.2', 'İletişim kurar.', MebCriterion.all, resmi: true),
      MebGoal('3.1.3', 'Sosyal etkileşimi düzenleyen becerileri gerçekleştirir.', MebCriterion.all, resmi: true),
    ]),
    MebSection(2, 'Duyguları Tanıma, Anlama ve İfade Etme', [
      MebGoal('3.2.1', 'Duyguları tanır.', MebCriterion.all, resmi: true),
      MebGoal('3.2.2', 'Kendisinin ve başkalarının duygularına uygun tepki verir.', MebCriterion.all, resmi: true),
    ]),
    MebSection(3, 'Duygu ve Davranış Yönetimi', [
      MebGoal('3.3.1', 'Başkalarından gelen isteklere uygun tepki verir.', MebCriterion.all, resmi: true),
      MebGoal('3.3.2', 'Tercihlerini uygun şekilde ifade eder.', MebCriterion.all, resmi: true),
      MebGoal('3.3.3', 'Olumsuz durumlara uygun tepki verir.', MebCriterion.all, resmi: true),
    ]),
    MebSection(4, 'Sosyal Problem Çözme', [
      MebGoal('3.4.1', 'Günlük yaşamda karşılaştığı sosyal problemleri çözer.', MebCriterion.all, resmi: true),
    ]),
  ]),
  MebModule(4, 'Okuma ve Yazma', [
    MebSection(1, 'Erken Okuryazarlık', [
      MebGoal('4.1.1', 'Sözcüklerin ses özelliklerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('4.1.2', 'Sözcüklerin hece özelliklerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('4.1.3', 'Sözcüklerin sesbirim özelliklerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('4.1.4', 'Gösterilen yazılı sözcüğü söyler.', MebCriterion.all, resmi: true),
      MebGoal('4.1.5', 'Yazının özelliklerini ayırt eder.', MebCriterion.all, resmi: true),
    ]),
    MebSection(2, 'İlk Okuma ve Yazma', [
      MebGoal('4.2.1', 'Tanıtılan sesi ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('4.2.2', 'Tanıtılan sesi okur.', MebCriterion.all, resmi: true),
      MebGoal('4.2.3', 'Tanıtılan sesi dik temel harflerle yazar.', MebCriterion.all, resmi: true),
      MebGoal('4.2.4', 'Tanıtılan sesi, hece ve sözcük içinde okur.', MebCriterion.all, resmi: true),
      MebGoal('4.2.5', 'Tanıtılan sesi, hece ve sözcük içinde dik temel harflerle yazar.', MebCriterion.all, resmi: true),
      MebGoal('4.2.6', 'Sesi, cümle ve metin içinde okur.', MebCriterion.all, resmi: true),
      MebGoal('4.2.7', 'Sesi, cümle içinde dik temel harflerle yazar.', MebCriterion.all, resmi: true),
    ]),
    MebSection(3, 'İşlevsel Okuma ve Yazma', [
      MebGoal('4.3.1', 'Belirlenen sözcüğü okur.', MebCriterion.all, resmi: true),
      MebGoal('4.3.2', 'Belirlenen sözcüğü görseli ile eşler.', MebCriterion.all, resmi: true),
      MebGoal('4.3.3', 'Günlük yaşamda işlevsel okumayı kullanır.', MebCriterion.all, resmi: true),
    ]),
    MebSection(4, 'Dil Bilgisi', [
      MebGoal('4.4.1', 'Sözcükteki harf sayısını söyler.', MebCriterion.all, resmi: true),
      MebGoal('4.4.2', 'Alfabedeki harfleri sırası ile söyler.', MebCriterion.all, resmi: true),
      MebGoal('4.4.3', 'Ünlü harfleri söyler', MebCriterion.all, resmi: true),
      MebGoal('4.4.4', 'Ünsüz harfleri söyler.', MebCriterion.all, resmi: true),
      MebGoal('4.4.5', 'Hece özelliklerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('4.4.6', 'Cümledeki sözcük türlerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('4.4.7', 'Yazılarında yazım kurallarına uyar.', MebCriterion.all, resmi: true),
      MebGoal('4.4.8', 'Yazılarında noktalama işaretlerine uyar.', MebCriterion.all, resmi: true),
    ]),
    MebSection(5, 'Okuduğunu Anlama', [
      MebGoal('4.5.1', 'Okuduğu kurgusal metin bulunan bilgi birimlerine yönelik sorulara cevap verir.', MebCriterion.all, resmi: true),
      MebGoal('4.5.2', 'Okuduğu bilgi veren metinle ilgili bilgi birimlerine yönelik sorular cevap verir.', MebCriterion.all, resmi: true),
      MebGoal('4.5.3', 'Okuduğu metnin ana fikrini konusunu söyler.', MebCriterion.all, resmi: true),
    ]),
    MebSection(6, 'Dinlediğini Anlama', [
      MebGoal('4.6.1', 'Dinleme kurallarına uyar.', MebCriterion.all, resmi: true),
      MebGoal('4.6.2', 'Betimlenen olay resmini gösterir.', MebCriterion.all, resmi: true),
      MebGoal('4.6.3', 'Dinleme ve takip becerileri gerektiren yönergeleri söylendiği sıra ile yerine getirir.', MebCriterion.all, resmi: true),
      MebGoal('4.6.4', 'Resimleri gösterilen çeşitli türde anlatıları dinledikten sonra ilgili sorulara cevap verir.', MebCriterion.all, resmi: true),
    ]),
    MebSection(7, 'Yazılı Anlatım', [
      MebGoal('4.7.1', 'Cümle oluşturarak yazar.', MebCriterion.all, resmi: true),
      MebGoal('4.7.2', 'Çeşitli türde metinler yazar.', MebCriterion.all, resmi: true),
    ]),
  ]),
  MebModule(5, 'Erken Matematik', [
    MebSection(1, 'Nesne Nitelikleri ve Ölçmeye Hazırlık', [
      MebGoal('5.1.1', 'İkiden fazla çokluğu miktarlarına göre sıralar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.1.2', 'İkiden fazla nesne resmini büyüklüklerine göre sıralar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.1.3', 'İkiden fazla nesne resmini uzunluklarına göre sıralar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.1.4', 'İkiden fazla nesne resmini kalınlıklarına göre sıralar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.1.5', 'İkiden fazla nesne resmini ağırlıklarına göre sıralar.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(2, 'Uzamsal İlişkiler', [
      MebGoal('5.2.1', 'Bir nesnenin bir başka nesnenin içinde-dışında olduğunu gösterir/söyler.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.2.2', 'Bir nesnenin bir başka nesnenin üstünde-altında olduğunu gösterir/söyler.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.2.3', 'Bir nesnenin bir başka nesnenin önünde-arkasında olduğunu gösterir/söyler.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.2.4', 'Bir nesnenin bir başka nesnenin sağında-solunda olduğunu gösterir/söyler.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.2.5', 'Bir nesne dizisinde gösterilen/söylenen nesnenin başta-ortada-sonda olduğunu söyler.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.2.6', 'Nesneleri/nesne resimlerini uzaklıklarına-yakınlıklarına göre sıralar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.2.7', 'Nesneleri/nesne resimlerini yüksekliklerine-alçaklıklarına göre sıralar.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(3, 'Sayılar', [
      MebGoal('5.3.1', '1-10 arası verilen bir sayıdan başlayarak 10’a kadar ileri doğru birer ritmik sayar.', MebCriterion.all, resmi: true),
      MebGoal('5.3.2', '1-10 arası verilen bir sayıdan başlayarak geriye doğru birer ritmik sayar.', MebCriterion.all, resmi: true),
      MebGoal('5.3.3', 'Bir grup nesne içinden istenilen sayıda nesneyi sayar ve sayısını söyler.', MebCriterion.all, resmi: true),
      MebGoal('5.3.4', '1-10 arası bir sayıyı ifade etmek için o sayı kadar şekil/çizgi/resim çizer.', MebCriterion.all, resmi: true),
      MebGoal('5.3.5', 'Rakamları okur.', MebCriterion.all, resmi: true),
      MebGoal('5.3.6', '0-9 arasında söylenen bir rakamı yazar.', MebCriterion.all, resmi: true),
      MebGoal('5.3.7', '1’den 10’a kadar verilen sayı dizisinde eksik bırakılan sayıyı/sayıları söyler/yazar.', MebCriterion.all, resmi: true),
      MebGoal('5.3.8', '1-10 arasındaki iki sayıyı karşılaştırarak hangisinin büyük/küçük olduğunu söyler.', MebCriterion.all, resmi: true),
    ]),
    MebSection(4, 'Parça-Bütün İlişkisi', [
      MebGoal('5.4.1', 'Bütün, yarım, çeyrek olan nesne resmini gösterir.', MebCriterion.all, resmi: true),
      MebGoal('5.4.2', 'Bir bütünün iki yarımdan oluştuğunu söyler.', MebCriterion.all, resmi: true),
      MebGoal('5.4.3', 'Bir bütünün 4 çeyrekten oluştuğunu söyler.', MebCriterion.all, resmi: true),
      MebGoal('5.4.4', 'İki çeyreğin bir yarımı oluşturduğunu söyler.', MebCriterion.all, resmi: true),
    ]),
    MebSection(5, 'Erken Toplama ve Çıkarma', [
      MebGoal('5.5.1', 'Toplamı 10’u geçmeyen toplama işlemi gerektiren sözel problemleri zihinden toplama yaparak çözer.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('5.5.2', '1-10 arasındaki sayılarla çıkarma gerektiren sözel problemleri zihinden çıkarma yaparak çözer.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(6, 'Geometri', [
      MebGoal('5.6.1', 'Gösterilen geometrik şeklin adını söyler/gösterir.', MebCriterion.all, resmi: true),
    ]),
    MebSection(7, 'Ölçme', [
      MebGoal('5.7.1', 'Standart olmayan ölçme araçlarıyla ölçüm yapar.', MebCriterion.all, resmi: true),
      MebGoal('5.7.2', 'Farklı sürelere sahip olayları/olay resimlerini sıralar.', MebCriterion.all, resmi: true),
      MebGoal('5.7.3', 'Zaman kavramlarını konuşma içinde bağlama uygun kullanır.', MebCriterion.all, resmi: true),
    ]),
    MebSection(8, 'Veri', [
      MebGoal('5.8.1', 'En çok iki veri grubuna sahip basit tablolarla ilgili sorulan sorulara cevap verir.', MebCriterion.all, resmi: true),
    ]),
  ]),
  MebModule(6, 'Matematik (1. Düzey)', [
    MebSection(1, 'Sayılar ve İşlemler', [
      MebGoal('6.1.1', '1-20 arası verilen bir sayıdan başlayarak ileri doğru birer ritmik sayar.', MebCriterion.all, resmi: true),
      MebGoal('6.1.2', '1’den 100’e kadar ileri doğru beşer ritmik sayar.', MebCriterion.all, resmi: true),
      MebGoal('6.1.3', '20’den başlayarak geriye doğru birer ritmik sayar.', MebCriterion.all, resmi: true),
      MebGoal('6.1.4', '1-20 arası bir grup nesne içinden istenen sayıda nesneyi sayarak ayırır.', MebCriterion.all, resmi: true),
      MebGoal('6.1.5', '1’den 20’ye kadar verilen sayı dizisinde eksik bırakılan sayıyı/sayıları yazar.', MebCriterion.all, resmi: true),
      MebGoal('6.1.6', '10-20 arasındaki iki sayıyı karşılaştırarak hangisinin büyük/küçük olduğunu söyler.', MebCriterion.all, resmi: true),
      MebGoal('6.1.7', 'Toplamı 20’yi geçmeyen sayılarla yapılan toplama işleminde verilmeyen toplananı yazar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('6.1.8', 'Toplamı 20’yi geçmeyen sayılar ile bir toplama işlemi gerektiren problemleri çözer.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('6.1.9', '20’ye kadar olan sayılarla çıkarma işlemi yapar.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('6.1.10', '1-20 arası sayılar ile bir çıkarma işlemi gerektiren problemleri çözer.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('6.1.11', 'Bütün ile yarımı ilişkilendirir.', MebCriterion.all, resmi: true),
    ]),
    MebSection(2, 'Geometri', [
      MebGoal('6.2.1', 'Günlük hayatta kullanılan basit cisimleri, özelliklerine göre sınıflandırarak geometrik şekillerle ilişkilendirir.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('6.2.2', 'Uzamsal (durum, yer, yön) ilişkileri söyler.', MebCriterion.all, resmi: true),
      MebGoal('6.2.3', 'Örüntüde eksik bırakılan ögeleri belirleyerek örüntüyü tamamlar.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(3, 'Ölçme', [
      MebGoal('6.3.1', 'Bir uzunluğu ölçmek için standart olmayan uygun ölçme aracı ile ölçme yapar.', MebCriterion.all, resmi: true),
      MebGoal('6.3.2', '1, 5, 10, 25, 50 kuruş ve 1, 5, 10, 20, 50 TL değerindeki paraları ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('6.3.3', 'Yarım saatleri okur.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('6.3.4', 'Takvim üzerinde günü, haftayı ve ayı belirtir.', MebCriterion.all, resmi: true),
      MebGoal('6.3.5', 'Nesneleri kütleleri yönünden sıralar.', MebCriterion.all, resmi: true),
      MebGoal('6.3.6', 'En az üç özdeş kaptaki sıvı miktarını sıralar.', MebCriterion.all, resmi: true),
    ]),
    MebSection(4, 'Veri İşleme', [
      MebGoal('6.4.1', 'En çok iki veri grubuna sahip basit tabloları okur.', MebCriterion.all, resmi: true),
      MebGoal('6.4.2', 'Çetele, sıklık tablosu, nesne, şekil ve sütun grafiği oluşturur.', MebCriterion.all, resmi: true),
    ]),
  ]),
  MebModule(7, 'Birey ve Çevre', [
    MebSection(1, 'Aile ve Evde Hayat', [
      MebGoal('7.1.1', 'Kimlik ve kişisel bilgilerini paylaşır.', MebCriterion.all, resmi: true),
      MebGoal('7.1.2', 'Aile bireylerini ve görevlerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.1.3', 'Evdeki bölümleri, eşyaları ve işlevlerini ayırt eder.', MebCriterion.all, resmi: true),
    ]),
    MebSection(2, 'Eğitim Merkezinde Hayat', [
      MebGoal('7.2.1', 'Eğitim merkezindeki personeli/bölümleri/kuralları ayırt eder.', MebCriterion.all, resmi: true),
    ]),
    MebSection(3, 'Vücudumuz ve Sağlıklı Hayat', [
      MebGoal('7.3.1', 'Vücudun bölümlerini ve işlevlerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.3.2', 'Duyu organlarını ve işlevlerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.3.3', 'Özel bölgelerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.3.4', 'İç organları ve işlevlerini ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.3.5', 'Sağlığa yararlı ve zararlı besin maddelerini ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.3.6', 'Sağlıklı yaşam için yapılması gerekenleri ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.3.7', 'Hastalıklara karşı yapılması gerekenleri ayırt eder.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(4, 'Güvenli Hayat', [
      MebGoal('7.4.1', 'Güvenlik çemberinde yer alan kişileri ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.4.2', 'Uygun olmayan dokunmalardan korunmak için yapılması gerekenleri ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.4.3', 'Basit kaza ve yaralanmalar ile bu durumlara karşı yapılması gerekenleri ayırt eder.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(5, 'Sosyal Çevrede Hayat', [
      MebGoal('7.5.1', 'Yakın çevresindeki kişileri ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.5.2', 'Meslekleri ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.5.3', 'Taşıtları türlerine göre ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.5.4', 'Trafik kurallarını ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.5.5', 'Alışveriş yerlerini ayırt eder.', MebCriterion.threeOfFour, resmi: true),
      MebGoal('7.5.6', 'İletişim araçlarını ayırt eder.', MebCriterion.threeOfFour, resmi: true),
    ]),
    MebSection(6, 'Doğada Hayat', [
      MebGoal('7.6.1', 'Canlı ve cansız varlıkları özelliklerine göre ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.6.2', 'Gök cisimlerini ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.6.3', 'Günün bölümlerini ve günün bölümlerinde yapılanları ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.6.4', 'Günleri söyler.', MebCriterion.all, resmi: true),
      MebGoal('7.6.5', 'Mevsimleri özelliklerine göre ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.6.6', 'Ayları söyler.', MebCriterion.all, resmi: true),
      MebGoal('7.6.7', 'Yılın bölümlerinin ögelerini söyler.', MebCriterion.all, resmi: true),
      MebGoal('7.6.8', 'Günlük yaşamında zaman kavramlarını doğru şekilde kullanır.', MebCriterion.all, resmi: true),
      MebGoal('7.6.9', 'Doğa olaylarını açıklar.', MebCriterion.all, resmi: true),
      MebGoal('7.6.10', 'Doğal afetleri ayırt eder.', MebCriterion.all, resmi: true),
    ]),
    MebSection(7, 'Ülkemizde Hayat', [
      MebGoal('7.7.1', 'Ülkemiz hakkında temel bilgileri ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.7.2', 'Ülkemizde görülen iklim, bitki örtüsü, yeryüzü şekilleri ve nüfus özelliklerini söyler.', MebCriterion.all, resmi: true),
      MebGoal('7.7.3', 'Yerleşim birimleri ile ilgili temel bilgileri söyler.', MebCriterion.all, resmi: true),
      MebGoal('7.7.4', 'Atatürk ile ilgili temel bilgileri ayırt eder.', MebCriterion.all, resmi: true),
      MebGoal('7.7.5', 'Ulusal ve dini bayramlar ile ilgili temel bilgileri ayırt eder.', MebCriterion.all, resmi: true),
    ]),
  ]),
  MebModule(8, 'Öz Bakım Becerileri', [
    MebSection(1, 'Kişisel Bakım ve Temizlik', [
      MebGoal('8.1.1', 'Kişisel bakım ve temizlik becerilerini yapar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(2, 'Tuvalet Kontrolü ve Becerileri', [
      MebGoal('8.2.1', 'Tuvaletini bağımsız olarak yapar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(3, 'Giyinme ve Soyunma', [
      MebGoal('8.3.1', 'Giysilerini çıkarır ve giyer.', MebCriterion.all, resmi: false),
      MebGoal('8.3.2', 'Giysilerdeki kapatma aparatlarını açıp kapatır.', MebCriterion.all, resmi: false),
      MebGoal('8.3.3', 'Giysiyi tamamlayan aksesuarları kullanır.', MebCriterion.all, resmi: false),
      MebGoal('8.3.4', 'Yer, zaman ve cinsiyete uygun giyinir.', MebCriterion.all, resmi: false),
    ]),
    MebSection(4, 'Yemek Yeme ve İçme', [
      MebGoal('8.4.1', 'Yeme becerilerini yapar.', MebCriterion.all, resmi: false),
      MebGoal('8.4.2', 'İçme becerilerini yapar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(5, 'Mutfak Becerileri', [
      MebGoal('8.5.1', 'Basit yiyecek hazırlar.', MebCriterion.all, resmi: false),
      MebGoal('8.5.2', 'Yemek pişirir.', MebCriterion.all, resmi: false),
      MebGoal('8.5.3', 'İçecek hazırlar.', MebCriterion.all, resmi: false),
      MebGoal('8.5.4', 'Yemek masasını hazırlar ve toplar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(6, 'Ev Araç Gereçlerini Kullanma', [
      MebGoal('8.6.1', 'Ev araç-gereçlerini kullanır.', MebCriterion.all, resmi: false),
      MebGoal('8.6.2', 'Kişisel elektronik ve elektrikli cihazları kullanır.', MebCriterion.all, resmi: false),
    ]),
    MebSection(7, 'Giysi Düzeni ve Bakımı', [
      MebGoal('8.7.1', 'Giysilerin düzenini sağlar.', MebCriterion.all, resmi: false),
      MebGoal('8.7.2', 'Giysilerin bakımını yapar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(8, 'Ev Düzeni ve Bakımı', [
      MebGoal('8.8.1', 'Ev içi temizlik ve düzeni sağlar.', MebCriterion.all, resmi: false),
    ]),
  ]),
  MebModule(9, 'Günlük Yaşam Becerileri', [
    MebSection(1, 'Güvenlik', [
      MebGoal('9.1.1', 'Mahremiyetini korur.', MebCriterion.all, resmi: false),
      MebGoal('9.1.2', 'Farklı ortamlardaki risk ve tehlikelere karşı kendini korur.', MebCriterion.all, resmi: false),
      MebGoal('9.1.3', 'Acil durumlarda güvenliğini sağlar.', MebCriterion.all, resmi: false),
      MebGoal('9.1.4', 'Trafikte kendi güvenliğini sağlar.', MebCriterion.all, resmi: false),
    ]),
  ]),
  MebModule(10, 'Toplumsal Yaşam Becerileri', [
    MebSection(1, 'Alışveriş', [
      MebGoal('10.1.1', 'Alışveriş yapar.', MebCriterion.all, resmi: false),
    ]),
    MebSection(2, 'Sosyal Mekânlar', [
      MebGoal('10.2.1', 'Sosyal mekânları kullanır.', MebCriterion.all, resmi: false),
    ]),
    MebSection(3, 'Kurum ve Kuruluşlar', [
      MebGoal('10.3.1', 'Kurum ve kuruluşları kullanır.', MebCriterion.all, resmi: false),
    ]),
    MebSection(4, 'Ulaşım ve İletişim', [
      MebGoal('10.4.1', 'Şehir içi ulaşım hizmetlerini kullanır.', MebCriterion.all, resmi: false),
      MebGoal('10.4.2', 'Şehirlerarası ulaşım hizmetlerini kullanır.', MebCriterion.all, resmi: false),
      MebGoal('10.4.3', 'İletişim hizmetlerini kullanır.', MebCriterion.all, resmi: false),
    ]),
    MebSection(5, 'Günlük Yaşamı Planlama', [
      MebGoal('10.5.1', 'Günlük yaşamını planlar.', MebCriterion.all, resmi: false),
    ]),
  ]),
];

const mebOsbFormGoalCount = 188;
