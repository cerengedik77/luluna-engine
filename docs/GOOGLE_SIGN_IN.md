# Google ile giriş — Play Store kurulumu

Uygulama tarafı hazır (`GoogleSignInButton`, Supabase `signInWithIdToken`).
Buton yalnızca `GOOGLE_WEB_CLIENT_ID` doluysa görünür.

Paket adı: `com.luluna.app`

---

## 1) Google Cloud Console

1. [Google Cloud Console](https://console.cloud.google.com/) → proje seç / oluştur.
2. **APIs & Services → OAuth consent screen**
   - User type: **External**
   - App name: LuLuna
   - Support email: senin mailin
   - Scopes: `email`, `profile`, `openid` (varsayılan yeterli)
   - Test kullanıcıları (Production’a alana kadar): kendi Gmail’in
3. **Credentials → Create credentials → OAuth client ID**

### A) Web client (zorunlu — hem Supabase hem Flutter)

- Application type: **Web application**
- Name: `LuLuna Web`
- Authorized redirect URIs (Supabase):
  - `https://uaaqazohcyfjhvdyfrxd.supabase.co/auth/v1/callback`
- Oluşan **Client ID** → `GOOGLE_WEB_CLIENT_ID`
- **Client Secret** → Supabase Google provider’a yapıştırılacak

### B) Android client (zorunlu — cihazda Google hesabı seçici)

- Application type: **Android**
- Package name: `com.luluna.app`
- SHA-1: aşağıdakiler (hepsini ayrı client veya aynı client’a ekle)

| Ortam | SHA-1 |
|--------|--------|
| Debug (yerel test) | `D3:9D:D0:3C:B5:DF:1E:91:13:B6:47:A6:CF:0E:68:10:0F:1C:E8:71` |
| Release upload key | `key.properties` ile imzaladıktan sonra `keytool -list -v` |
| Play App Signing | Play Console → Setup → App signing → **App signing key certificate** SHA-1 |

Play’e yükledikten sonra **mutlaka** App Signing SHA-1’i de Android OAuth client’a ekle; yoksa mağaza APK’sında Google girişi fail olur.

---

## 2) Supabase Dashboard

1. **Authentication → Providers → Google → Enable**
2. Client ID = Web client ID  
3. Client Secret = Web client secret  
4. Kaydet

---

## 3) Uygulama config

`config/store.json` (ve geliştirme için `config/gemini.json`):

```json
{
  "ENABLE_TEACHER": "false",
  "SUPABASE_URL": "https://….supabase.co",
  "SUPABASE_ANON_KEY": "…",
  "GOOGLE_WEB_CLIENT_ID": "123456789-xxxx.apps.googleusercontent.com",
  "GOOGLE_IOS_CLIENT_ID": ""
}
```

Derleme:

```bash
flutter run --dart-define-from-file=config/store.json
flutter build appbundle --release --dart-define-from-file=config/store.json
```

`GOOGLE_WEB_CLIENT_ID` doluysa giriş ekranında **Google ile devam et** görünür.

---

## 4) Doğrulama

1. Veli giriş ekranı → **Google ile devam et**
2. Hesap seç → Supabase oturumu açılır → `profiles` satırı oluşur
3. Çocuk profili / veli paneli akışı e-posta girişi ile aynı

---

## Sık hatalar

| Belirti | Çözüm |
|---------|--------|
| Buton yok | `GOOGLE_WEB_CLIENT_ID` boş veya dart-define dosyası kullanılmıyor |
| `ApiException: 10` | Android SHA-1 / paket adı yanlış veya eksik |
| `idToken null` | Web client ID Flutter’a verilmemiş (`serverClientId`) |
| Supabase reject | Provider kapalı veya Web Client Secret yanlış |
| Sadece Play APK’da bozulur | Play App Signing SHA-1 eklenmemiş |
