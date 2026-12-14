# Şifremi unuttum (Supabase)

## Uygulama akışı

1. Giriş → **Şifremi unuttum** → e-posta
2. Supabase mail + redirect
3. Link → `/auth/reset-password` → yeni şifre → giriş

## Supabase Redirect URLs

- `com.luluna.app://login-callback/`
- Web: `http://localhost:5000/auth/reset-password`

Web test:

```bash
flutter run -d chrome --web-port=5000 --dart-define-from-file=config/store.json
```

## Luluna markalı sıfırlama maili

Koddan mail metni değiştirilemez; **Supabase Dashboard**’dan ayarlanır:

**Authentication → Email Templates → Reset password**

### Subject (konu)

```text
Luluna — Şifre sıfırlama bağlantınız
```

### Body (HTML — yapıştır)

`{{ .ConfirmationURL }}` satırını olduğu gibi bırak.

```html
<h2 style="color:#26408A;font-family:Arial,sans-serif;">Luluna şifre sıfırlama</h2>
<p style="font-family:Arial,sans-serif;color:#191C1D;line-height:1.5;">
  Merhaba,
</p>
<p style="font-family:Arial,sans-serif;color:#191C1D;line-height:1.5;">
  Luluna hesabınız için şifre sıfırlama isteği aldık.
  Şifrenizi yenilemek için aşağıdaki düğmeye tıklayın:
</p>
<p style="margin:28px 0;">
  <a href="{{ .ConfirmationURL }}"
     style="background:#26408A;color:#ffffff;padding:12px 22px;border-radius:12px;
            text-decoration:none;font-family:Arial,sans-serif;font-weight:bold;">
    Şifremi sıfırla
  </a>
</p>
<p style="font-family:Arial,sans-serif;color:#40484A;font-size:14px;line-height:1.5;">
  Bu isteği siz yapmadıysanız bu e-postayı yok sayabilirsiniz.
  Bağlantı kısa süre sonra geçersiz olur.
</p>
<p style="font-family:Arial,sans-serif;color:#70797A;font-size:12px;">
  Luluna — özel eğitim destekli öğrenme
</p>
```

### Gönderen adı (opsiyonel)

**Project Settings → Authentication → SMTP** ile özel SMTP bağlarsanız
gönderen adı `Luluna` / `Luluna Destek` olabilir. Varsayılan Supabase
göndericisi `noreply@mail.app.supabase.co` gibi görünür; SMTP ile
`noreply@sizin-domain.com` daha güvenilir durur.

## Notlar

- Google hesaplarında şifre yoktur.
- Web’de auth **implicit**, mobilde **PKCE**.
- Eski maillerdeki linkler yeniden kullanılamaz.
