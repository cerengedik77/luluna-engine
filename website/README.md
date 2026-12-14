# LuLuna web (statik)

Netlify’e `website` klasörünü yayınla.

```bash
# Netlify CLI
cd website
npx netlify deploy --prod --dir .
```

Veya Netlify UI: Site settings → Build → Publish directory = `website`

Sayfalar:
- `index.html` — tanıtım
- `privacy.html` — gizlilik (`https://siteniz.netlify.app/privacy.html`)

Özel alan adı bağlarsanız uygulama içi `PRIVACY_POLICY_URL` ile eşleyin.
