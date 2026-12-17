/// KVKK aydınlatma metni (6698 sayılı Kanun m.10 ve Aydınlatma Yükümlülüğü
/// Tebliği). Uygulamanın bu sürümde gerçekten yaptığını anlatır; özellik
/// değişirse metin ve [version] birlikte güncellenmelidir.
abstract final class KvkkText {
  /// Metin değişince artar; rıza ekranı yeniden gösterilir.
  static const version = 'kvkk-2026-12-18b';

  static const contactEmail = 'iletisim.luluna@gmail.com';

  /// (başlık, gövde) çiftleri.
  static const sections = <(String, String)>[
    (
      '1. Veri sorumlusu',
      'Veri sorumlusu LuLuna girişimidir (Düzce Teknopark ICEBERG '
          'programında yer alan, henüz pilot aşamasındaki bir girişim). '
          'Başvuru ve sorularınız için: $contactEmail. Pilot uygulamayı '
          'yürüten kurum (örneğin vakıf veya okul) kendi öğrencileri için '
          'ayrıca veri sorumlusu olabilir; bu durumda kurum sizi ayrıca '
          'bilgilendirir.',
    ),
    (
      '2. Hangi verileri işliyoruz',
      'Veli/öğretmen hesabı: ad, e-posta, rol, giriş kayıtları.\n'
          'Çocuk profili: ad, yaş grubu, ilgi alanları, iletişim düzeyi, '
          'eğitim ortamı, ses ve görsel hassasiyeti, sizin yazdığınız '
          'tetikleyiciler ve sakinleştiriciler.\n'
          'Öğrenme verisi: her etkinlikteki cevap, doğru/yanlış, cevap süresi, '
          'kullanılan ipucu düzeyi, giriş değerlendirmesi sonucu, öğretmenin '
          'MEB değerlendirme formuna koyduğu işaretler, ödevler ve RAM raporu '
          'bitiş tarihi (girilirse).\n'
          'Cihaz: bildirim tercihleri ve uygulamanın çalışması için gereken '
          'teknik kayıtlar. Dokunma ve duraksama zamanları yalnızca cihazda '
          'tutulur.',
    ),
    (
      '3. Özel nitelikli veri',
      'Çocuğun gelişim ve davranış bilgileri, hassasiyetleri ve özel eğitim '
          'ihtiyacına dair bilgiler sağlık verisi sayılabilir; bu nedenle '
          'özel nitelikli kişisel veri olarak ve yalnızca açık rızanızla '
          'işlenir. Tanı, sağlık raporu veya RAM raporunun kendisini '
          'uygulamaya yüklemenizi istemiyoruz; uygulama tanı koymaz, '
          'ürettiği göstergeler eğitsel gözlemdir.',
    ),
    (
      '4. Amaçlar',
      'Çocuğa seviyesine uygun etkinlik sunmak; ilerlemesini veliye ve '
          'davet kodu verdiğiniz öğretmene göstermek; öğretmenin ödev '
          'vermesini, MEB formuna göre değerlendirme yapmasını ve rapor '
          'almasını sağlamak; hatırlatma bildirimleri göndermek; hataları '
          'gidermek. Verileriniz reklam, profilleme amaçlı pazarlama veya '
          'satış için kullanılmaz.',
    ),
    (
      '5. Hukuki sebepler',
      'Hesap ve uygulamanın çalışması için gereken veriler: sözleşmenin '
          'kurulması ve ifası (KVKK m.5/2-c). Özel nitelikli veriler ve '
          'yurt dışına aktarım: açık rızanız (m.6 ve m.9). 18 yaşından küçük '
          'çocuklar için rızayı veli veya yasal temsilci verir.',
    ),
    (
      '6. Kimlere aktarılır',
      'Davet kodunu paylaştığınız öğretmen, yalnızca o çocuğun verisini '
          'görür. Veriler, barındırma hizmeti aldığımız Supabase Inc. '
          'altyapısında, Almanya (Frankfurt, AB) bölgesindeki sunucularda '
          'saklanır; bu, Türkiye dışına aktarım demektir ve açık rızanıza '
          'dayanır. Konuşma egzersizlerinde ses tanıma telefonun kendi '
          'hizmetiyle yapılır (Android’de Google, iOS’ta Apple); bu hizmet '
          'sesi işlemek için kendi sunucularına gönderebilir. LuLuna ses '
          'kaydı saklamaz. Yasal zorunluluk halinde yetkili kamu kurumlarına aktarım yapılabilir.',
    ),
    (
      '7. Toplama yöntemi',
      'Verileri sizin doldurduğunuz formlardan ve çocuğun uygulamayı '
          'kullanırken verdiği cevaplardan, otomatik yolla topluyoruz.',
    ),
    (
      '8. Saklama ve güvenlik',
      'Veriler aktarım sırasında (HTTPS) ve sunucuda şifreli tutulur; her '
          'kullanıcı yalnızca kendi verisine ve bağlı olduğu çocuğa erişebilir '
          '(satır düzeyinde erişim kuralları). Hesabınızı sildiğinizde '
          'buluttaki verileriniz silinir; cihazdaki kopya uygulama '
          'kaldırılınca silinir. Hiçbir sistem yüzde yüz güvenli değildir; '
          'bir ihlal olursa Kurul’a ve size yasal süre içinde bildiririz.',
    ),
    (
      '9. Haklarınız (KVKK m.11)',
      'Verinizin işlenip işlenmediğini öğrenme, bilgi isteme, amacını ve '
          'kimlere aktarıldığını öğrenme, düzeltilmesini veya silinmesini '
          'isteme, otomatik analiz sonucu aleyhinize bir sonuca itiraz etme, '
          'zararınızın giderilmesini isteme ve açık rızanızı her zaman geri '
          'çekme haklarınız vardır. Başvurunuzu $contactEmail adresine '
          'yazabilirsiniz; en geç 30 gün içinde ücretsiz yanıt veririz. Hesap '
          'silme, Profil → Hesap ve Veri bölümünden de yapılabilir.',
    ),
  ];

  /// Açık rıza metni (aydınlatmanın sonunda, standart biçimde).
  static const consentSection = (
    '10. Açık rıza metni',
    'Yukarıdaki aydınlatma metnini okudum. Kendi kişisel verilerimin ve '
        'velisi/yasal temsilcisi olduğum çocuğun gelişim, davranış ve '
        'hassasiyet bilgileri dahil kişisel verilerinin belirtilen amaçlarla '
        'işlenmesine, davet kodu verdiğim öğretmenle paylaşılmasına ve '
        'Almanya’daki (AB) sunucularda saklanmasına özgür irademle açık rıza '
        'veriyorum. Rızamı dilediğim zaman $contactEmail adresine yazarak '
        'veya hesabımı silerek geri çekebileceğimi biliyorum.',
  );

  /// Öğretmen hesabı için açık rıza.
  static const teacherConsentSection = (
    '10. Öğretmen taahhüdü ve açık rıza',
    'Yukarıdaki aydınlatma metnini okudum. Hesap verilerimin belirtilen '
        'amaçlarla işlenmesine ve Almanya’daki (AB) sunucularda saklanmasına '
        'açık rıza veriyorum. Veli davet koduyla bana bağlanan öğrencilerin '
        'verilerine yalnızca eğitim amacıyla erişeceğimi ve bu verileri '
        'uygulama dışına çıkarmayacağımı kabul ediyorum.',
  );

  /// Tek onay kutusunun metni.
  static const acceptParent =
      'Aydınlatma Metni’ni okudum, Açık Rıza Metni’ni kabul ediyorum.';
  static const acceptTeacher =
      'Aydınlatma Metni’ni okudum, Öğretmen Taahhüdü ve Açık Rıza Metni’ni '
      'kabul ediyorum.';
}
