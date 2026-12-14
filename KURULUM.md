# Fırsat Takip — GitHub + Supabase + Vercel kurulumu

## Paket içeriği
- `index.html`: Mevcut arayüz ve Supabase bağlantısı; admin/aktif ekip üyesi kontrolü eklendi.
- `supabase-setup.sql`: Tablolar, RLS politikaları, yönetici rolü ve Realtime kurulumu.

## 1) Supabase projesi
1. https://supabase.com/dashboard adresinden mevcut Supabase projenizi açın. Yeni proje oluşturmanız gerekmez.
2. **Authentication → Users** bölümünden kendi yönetici hesabınızı oluşturun (e-posta/şifre).
3. **SQL Editor → New query** bölümünü açın.
4. `supabase-setup.sql` dosyasını açıp içeriğini SQL Editor'e yapıştırın.
5. Bu projede yönetici e-postası `dkbajuhina@gmail.com` olarak ayarlanmıştır. SQL dosyanızdaki yönetici e-postasının bu adres olduğundan emin olun.
6. **Project Settings → API** (bazı arayüzlerde **Data API / API Keys**) bölümünden Project URL ve `Publishable key` değerlerini alın. Eski projelerde `anon` public key de kullanılabilir.

## 2) index.html bağlantı ayarı
Supabase bağlantısı mevcut proje bilgilerinizle `index.html` dosyasına işlendi. Satır şu şekildedir:

```js
const CFG={url:'https://bxkrahkjwbyywhcdwdkv.supabase.co',key:'[Publishable Key index.html dosyasına işlendi]'};
```

- `url` alanına Supabase Project URL değerini,
- `key` alanına Publishable key değerini yazın.

Yalnızca publishable/anon anahtarını kullanın. `service_role` veya `secret` anahtarını HTML'e, GitHub'a ya da Vercel'e kesinlikle koymayın. Veritabanı güvenliği RLS ile sağlanır.

## 3) GitHub
1. GitHub'da yeni ve tercihen **Private** bir repository oluşturun.
2. `index.html`, `supabase-setup.sql` ve `KURULUM.md` dosyalarını repository'nin kök dizinine yükleyin.
3. Değişiklikleri commit edin.

Not: Publishable/anon key tarayıcıda kullanılmak üzere tasarlanmıştır; yine de veritabanı tablolarında RLS açık kalmalıdır. Repository'yi private tutmak ek bir kod gizliliği katmanıdır, RLS'nin yerine geçmez.

## 4) Vercel yayını
1. https://vercel.com/new adresine gidip GitHub hesabınızı bağlayın.
2. Fırsat Takip repository'sini **Import** edin.
3. Framework Preset: **Other**; Build Command ve Output Directory alanlarını boş bırakın. Root Directory repository kökü olsun.
4. **Deploy** seçin. Vercel, kökteki `index.html` dosyasını statik site olarak yayınlar.
5. Sonraki her GitHub commit'i otomatik yeni deployment başlatır.

## 5) Ekip üyesi ekleme / yetki verme
Bu sürümde roller:
- `admin`: Uygulamaya erişir; Supabase SQL Editor üzerinden ekip erişimlerini ve rolleri yönetebilir.
- `member`: Uygulamadaki ortak fırsat/firma/kişi/aksiyon kayıtlarına erişir.

Not: Bu teslimatta uygulama içinde ayrı bir kullanıcı yönetim ekranı yoktur; davet ve rol ataması Supabase Dashboard üzerinden yapılır.

Yeni kullanıcı eklemek için:
1. Supabase **Authentication → Users → Invite user** ile kullanıcıyı davet edin.
2. Kullanıcı auth listesinde oluştuktan sonra SQL Editor'de aşağıdaki sorguyu çalıştırın (e-posta adresini değiştirin):

```sql
insert into public.app_users (id,email,role,active)
select id,email,'member',true
from auth.users
where lower(email)=lower('EKIP_UYESI_EMAIL');
```

Ekip üyesini yönetici yapmak için rolü `admin` olarak değiştirin. Erişimi kapatmak için `active=false` yapın:

```sql
update public.app_users
set active=false
where lower(email)=lower('EKIP_UYESI_EMAIL');
```

Tekrar açmak için `active=true` yapın. Kullanıcıların Auth hesabını silmek yerine erişimi kapatmak kayıtların korunmasını sağlar.

## 6) İlk test
1. Vercel URL'sini açın ve yönetici e-posta/şifresiyle giriş yapın.
2. Yeni bir deneme fırsatı ekleyin.
3. Sayfayı yenileyin; kayıt duruyorsa veritabanı yazma/okuma çalışıyor demektir.
4. İkinci bir davetli kullanıcıyla giriş yapıp aynı kaydı gördüğünü doğrulayın.

## Güvenlik notları
- `docs` ve `app_users` tablolarında RLS etkindir.
- Onaylanmamış veya pasif kullanıcılar uygulama verisini okuyamaz/yazamaz.
- Ekip kayıtları bu sürümde tüm aktif üyeler arasında ortaktır; kullanıcı bazlı özel kayıt ayrımı yoktur.
- HTML içindeki Publishable/anon key gizli değildir. Güvenlik, Auth + RLS + `app_users` üyelik kontrolüyle sağlanır.
- Bu paket, mevcut Supabase projenizin URL ve Publishable Key bilgileriyle yapılandırılmıştır. SQL kurulumu ve yönetici hesabı Supabase projenizde tamamlanmalıdır.
