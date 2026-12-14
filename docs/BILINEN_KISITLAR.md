# LuLuna — Bilinen kısıtlar (1 sayfa)

Sürüm: `1.0.1+2` · Güncellendi: 3 Ekim 2026

Bu liste ürün sınırlarını özetler. Uygulama içi: `/info/limitations`.

## Aile girişi
- Mail velinindir. Çocuk ayrı hesap açmaz; veli kodu ile panele dönülür.

## Çevrimdışı / senkron
- Bulut yokken etkinlikler cihazda saklanır ve gönderim kuyruğuna alınır.
- İnternet gelince kuyruk boşaltılır; girişte geçmiş buluttan geri yüklenir.
- Aile PIN’i yalnızca bu cihazdadır (buluta yazılmaz).

## Ses & mikrofon
- Mikrofon yoksa veya izin verilmezse örnek kelimelerle ilerlenir; **klinik konuşma değerlendirmesi değildir**.
- Ses kapalıysa sesli okuma / AAC susar.

## Yapay zeka & görseller
- API anahtarı yoksa içerik sınırlı veya örnektir.
- Geliştirme derlemelerinde görseller çoğunlukla örnektir.

## Ağ
- Çevrimdışıysa çocuk/veli panellerinde uyarı görünür.
- Canlı kriz izleme veya harici kamera bu sürümde yoktur.

## Yayın imza
- `android/key.properties` yoksa yayın **debug imza** ile derlenir (yerel test).
- Mağaza yayını için gerçek yükleme anahtarı gerekir (`docs/RELEASE_SIGNING.md`).

## Mağaza / gizlilik
- Gizlilik URL varsayılanı: https://luluna.netlify.app/privacy.html  
- TR mağaza metni taslağı: `docs/STORE_LISTING_TR.md`
