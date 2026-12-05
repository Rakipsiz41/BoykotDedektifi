# Boykot Dedektifi

Filistin boykotu için hazırlanmış, çevrimdışı çalışabilen bir iOS uygulaması. Marka listesi
[boykot.co](https://www.boykot.co) üzerindeki halka açık sayfalardan üretilir; uygulama bu listeyi
indirir, cihazda saklar ve internet yokken yerleşik kopyayı kullanır. İsteğe bağlı olarak barkod
tarayıp ürünün Open Food Facts verisindeki markasını boykot listesiyle eşleştirebilir.

- **Hedef cihaz:** iPhone SE (1. nesil) ve iOS 15 çalıştıran diğer iPhone'lar
- **Dil:** Türkçe
- **Teknoloji:** Swift, SwiftUI
- **Dağıtım:** GitHub Actions ile imzasız IPA; isteğe bağlı olarak `zsign` ile imzalı IPA

> Bu uygulama boykot.co ile resmî olarak bağlantılı değildir. Liste sürekli değişebilir; önemli
> kararlardan önce kaynak sayfayı kontrol edin.

## Özellikler

- 900'den fazla marka ve 25 kategori içeren yerleşik başlangıç listesi
- Türkçe karakterlere duyarlı olmayan arama: `şok`, `sok`, `ŞOK` aynı sonucu verir
- Marka adı, açıklama ve kategori içinde arama
- Kategoriye göre filtreleme
- Kamera ile barkod tarama; barkod Open Food Facts üzerinden sorgulanır ve marka listede varsa gösterilir
- Barkod kamerası çalışmıyorsa elle barkod girme
- Marka detayı, kategori etiketleri, kısa açıklama ve boykot.co kaynak bağlantısı
- Paylaşım sayfası
- Wi-Fi'ye bağlanınca, uygulama öne gelince, elle veya zamanlanmış olarak güncelleme
- `BGAppRefreshTask` ile arka planda fırsat buldukça güncelleme
- ETag destekli koşullu indirme; değişmeyen liste tekrar indirilmez
- İndirilen liste bozuksa yerleşik listeye güvenli geri dönüş
- Analitik, reklam, hesap veya izleme yok

## Güncelleme nasıl çalışır?

Uygulama listeyi şu durumlarda kontrol eder:

1. **İlk açılışta** — cihazda indirilmiş liste yoksa veya güncelleme zamanı geldiyse
2. **Uygulama öne geldiğinde** — ayarlanan aralık dolmuşsa
3. **Wi-Fi'ye bağlanınca** — "Wi-Fi'ye bağlanınca güncelle" açıksa
4. **Arka planda** — iOS `BGAppRefreshTask` için izin verdiğinde
5. **Elle** — Ara ekranındaki yenile düğmesi, aşağı çekerek yenileme veya Ayarlar > Şimdi Güncelle

Zamanlama seçenekleri: günlük, 3 günde bir, haftalık, aylık veya asla.

### iOS'un arka plan kısıtları

iOS, her Wi-Fi bağlantısında veya her zamanlanmış saatte uygulamanın çalışacağını **garanti etmez**.
`BGAppRefreshTask` için çalışma zamanını iOS belirler; düşük pil, arka planda uygulama kullanımı ve
sistem yükü buna etki eder. Bu nedenle:

- Uygulama açıldığında ve öne geldiğinde güncelleme kontrol edilir.
- Wi-Fi'ye bağlanınca (uygulama çalışırken) kontrol edilir.
- Arka plan yenilemesi "en iyi çaba" esaslıdır; kesin bir saat garantisi yoktur.
- Ayarlar ekranındaki **Şimdi Güncelle** her zaman kullanılabilir.

## Veri kaynağı

`tools/scrape_boykot.py`, boykot.co'nun halka açık kategori sayfalarını rate-limit'e uyarak okur ve
`data/brands.json` dosyasını üretir. Aynı dosya uygulamanın paketine `BoykotDedektifi/Resources/brands.json`
olarak kopyalanır. Uygulama çalışırken HTML kazımaz; yalnızca bu JSON dosyasını indirir.

> **Önemli:** boykot.co sitesinde "izin alınmadan veya kaynak gösterilmeden başka bir platformda
> yayınlanamaz" ifadesi yer alır. Bu depoyu veya uygulamayı üçüncü kişilerle dağıtmadan önce
> boykot.co'dan izin almanız ya da yalnızca kişisel kullanımda tutmanız önerilir. Uygulama her marka
> için kaynak bağlantısını gösterir; yine de veri lisansı konusunda nihai sorumluluk dağıtıcıya aittir.
> Ayrıntılar için [NOTICE.md](NOTICE.md) dosyasına bakın.

JSON şeması:

```json
{
  "schemaVersion": 1,
  "datasetVersion": "2026-12-04-e4272cb4",
  "contentHash": "...",
  "generatedAt": "2026-12-04T14:28:07Z",
  "source": { "name": "boykot.co", "url": "https://www.boykot.co" },
  "categories": [{ "id": "kahve-3", "name": "Kahve", "brandCount": 16 }],
  "brands": [
    {
      "id": "marka",
      "name": "Marka",
      "primaryCategoryID": "kahve-3",
      "categoryIDs": ["kahve-3"],
      "description": "Kısa açıklama.",
      "status": "boycott",
      "sourceURL": "https://www.boykot.co/d/marka",
      "categoryNames": ["Kahve"]
    }
  ]
}
```

CI, uygulamanın indireceği adresi depo bilgilerinden üretir:

```text
https://raw.githubusercontent.com/<kullanıcı>/<depo>/<varsayılan-branş>/data/brands.json
```

Bu adresin çalışması için depo **public** olmalıdır. Depo private ise raw adres kimlik doğrulaması
ister; bu durumda veriyi herkese açık bir yerde yayınlayın veya uygulamadaki **Ayarlar > Gelişmiş**
bölümünden erişilebilir bir `https` adresi girin.

### Veriyi elle güncelleme

```bash
pip install -r tools/requirements.txt
python tools/scrape_boykot.py \
  --output data/brands.json \
  --seed BoykotDedektifi/Resources/brands.json
```

Scraper, beklenenden az kategori/marka okursa veya bir kategori sayfası başarısız olursa mevcut
dosyayı **ezmez**; güvenlik kontrolü nedeniyle hata verir.

### Barkod sorguları

Barkod tarama isteğe bağlıdır ve yalnızca kullanıcı tarama başlattığında çalışır. Barkod numarası
[Open Food Facts](https://world.openfoodfacts.org) API'sine gönderilir; ürün adı ve marka bilgisi
alınır, ardından yerel boykot listesiyle eşleştirilir. Kamera görüntüsü yüklenmez veya kaydedilmez.
Open Food Facts verileri ODbL lisansı altındadır. Barkod bulunamazsa veya eşleşme yoksa bu, markanın
"temiz" olduğu anlamına gelmez; listeyi ve kaynak sayfayı kontrol edin.

## Gereksinimler

- macOS ve Xcode 26 (iOS 15 dağıtım hedefi desteklenir)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
- Python 3.12+ (yalnızca veri güncellemek için)
- iPhone SE (1. nesil) için iOS 15.0 dağıtım hedefi

## Yerel derleme

```bash
git clone <depo-url>
cd Boykot

brew install xcodegen
xcodegen generate
open BoykotDedektifi.xcodeproj
```

Xcode'da:

1. `BoykotDedektifi` target'ını seçin.
2. **Signing & Capabilities** bölümünde kendi Apple ID / takımınızı seçin.
3. Gerekirse `PRODUCT_BUNDLE_IDENTIFIER` değerini kendi App ID'nizle değiştirin.
4. Bir iPhone veya simulator seçip çalıştırın.

`project.yml` içindeki `BOYKOT_DATA_URL` varsayılan olarak **boştur**. Bu durumda otomatik güncelleme
sessizce atlanır; uygulama yerleşik listeyle çalışmaya devam eder. Yerel derlemede gerçek adresi iki
şekilde verebilirsiniz:

- Xcode'da target ayarlarına `BOYKOT_DATA_URL` adında bir User-Defined Setting ekleyin.
- Ya da uygulamayı açıp **Ayarlar > Gelişmiş** bölümüne `https` veri adresini girin.

`OWNER`, `REPO` veya `$(...)` içeren şablon değerleri geçersiz sayılır. CI, bu değeri derleme
sırasında otomatik olarak gerçek depo adresiyle değiştirir.

### Testler

```bash
xcodebuild test \
  -project BoykotDedektifi.xcodeproj \
  -scheme BoykotDedektifi \
  -destination 'platform=iOS Simulator,name=iPhone SE (3rd generation)'
```

Testler; JSON çözümleme, şema doğrulama, Türkçe arama, kategori filtresi ve güncelleme politikasını
kapsar. iPhone SE (1. nesil) simülatörü güncel iOS sürümlerinde bulunmadığı için testlerde mevcut bir
iPhone simülatörü kullanılır; dağıtım hedefi yine iOS 15'tir.

## GitHub Actions

### 1. İmzasız IPA — `.github/workflows/build-ipa.yml`

Tetikleyiciler: `main`/`master` push, pull request, `v*` etiketi ve elle çalıştırma.

Yaptıkları:

- XcodeGen ile projeyi üretir
- Mevcut bir iPhone simulatoründe testleri çalıştırır
- Release uygulamayı imzasız olarak derler
- `Payload/BoykotDedektifi.app` paketini `BoykotDedektifi-unsigned.ipa` olarak sıkıştırır
- IPA'yı artifact olarak yükler
- Etiket (`v*`) push edildiyse IPA'yı GitHub Release'e ekler

Artifact'a GitHub'da **Actions > Build unsigned IPA > ilgili çalışma > Artifacts** yolundan ulaşılır.

### 2. Veri güncelleme — `.github/workflows/update-data.yml`

Her gün 03:17 UTC'de ve elle çalıştırılabilir. Scraper'ı çalıştırır, değişiklik varsa
`data/brands.json` ve `BoykotDedektifi/Resources/brands.json` dosyalarını commit'ler. Bu commit yeni
bir imzasız IPA derlemesini tetikler.

### 3. İmzalı IPA — `.github/workflows/sign-ipa.yml`

Elle çalıştırılır. GitHub deposuna şu **Actions secret** değerlerini ekleyin:

| Secret | İçerik |
| --- | --- |
| `BUILD_CERTIFICATE_BASE64` | `.p12` sertifikasının base64 hali |
| `P12_PASSWORD` | `.p12` dosyasının parolası |
| `PROVISIONING_PROFILE_BASE64` | `.mobileprovision` dosyasının base64 hali |

macOS'ta base64'e çevirmek için:

```bash
base64 -i sertifika.p12 | pbcopy
base64 -i profil.mobileprovision | pbcopy
```

Workflow çalıştırılırken:

- `bundle_id`: profilinizdeki App ID ile **aynı** olmalı (varsayılan `com.boykot.dedektifi`).
- `release_tag`: boş bırakılırsa yalnızca artifact üretilir; doldurulursa imzalı IPA bu etiketle
  GitHub Release'e eklenir.

Workflow, uygulamayı bu paket kimliğiyle derler; `BGTaskSchedulerPermittedIdentifiers` değeri de
otomatik olarak `<bundle_id>.refresh` olur. Ardından `zsign` ile imzalar ve paket kimliğini doğrular.

> Ücretsiz Apple ID profilleri genellikle 7 gün geçerlidir. Profil süresi dolunca uygulama açılmaz;
> yeni profil ile yeniden imzalamanız gerekir. Ücretli Apple Developer hesabıyla süre 1 yıla çıkar.

## İmzalama alternatifleri

İmzasız IPA'yı GitHub'dan indirip şu araçlarla kendi Apple ID'nizle imzalayabilirsiniz:

- **Sideloadly** (Windows/macOS)
- **AltStore / SideStore**
- **Xcode** ile doğrudan cihaza çalıştırma

Bu yöntemlerde de ücretsiz hesap 7 gün sınırına tabidir. Uygulama App Store dağıtımı için
tasarlanmamıştır; boykot listesi içeren uygulamalar mağaza kuralları açısından değerlendirmeye tabi
olabilir.

## Proje yapısı

```text
.github/workflows/       CI: derleme, veri güncelleme, imzalama
BoykotDedektifi/
  App/                   Uygulama girişi ve AppState
  Models/                Veri modelleri, arama indeksi, ayarlar, hatalar
  Resources/             Info.plist, yerleşik brands.json, asset catalog
  Services/              Ağ, önbellek, indirme, barkod sorgusu, arka plan yenileme, koordinasyon
  Utilities/             Türkçe metin, tarih, tema, ikon eşlemesi, barkod eşleştirme
  Views/                 SwiftUI ekranları (arama, kategori, barkod, ayarlar) ve bileşenler
BoykotDedektifiTests/    Birim testleri
data/brands.json         Üretilen güncel veri seti
tools/scrape_boykot.py   boykot.co veri üreticisi
tools/generate_icon.py   Uygulama ikonu üreticisi (Pillow)
project.yml              XcodeGen proje tanımı
```

## Gizlilik

- Hesap, reklam veya analitik SDK'sı yoktur.
- Boykot listesi yalnızca yapılandırılmış `https` adresinden indirilir.
- Barkod özelliğini kullanırsanız yalnızca barkod numarası Open Food Facts'e gönderilir; kamera
  görüntüsü cihazdan çıkmaz.
- Arama sorguları ve hangi markaları aradığınız cihaz dışına gönderilmez.
- İndirilen liste Application Support dizininde saklanır ve yedeklemeden hariç tutulur.

## Sorun giderme

**Veri indirilemiyor / 404:** Raw GitHub adresi yanlış olabilir, depo private olabilir veya branş adı
farklı olabilir. Ayarlar > Gelişmiş'ten erişilebilir bir `https` JSON adresi girin.

**Arka plan güncellemesi çalışmıyor:** iOS zamanlamayı garanti etmez. Uygulamayı açıp elle
güncelleyin. Düşük Güç Modu ve arka plan yenileme kısıtları da etkiler.

**`BGTaskScheduler` hatası:** `BGTaskSchedulerPermittedIdentifiers` ile paket kimliği uyuşmuyor
olabilir. İmzalı sürümde `bundle_id` değerinin profille aynı olduğundan emin olun; workflow bunu
derleme sırasında ayarlar.

**İmza hatası:** Sertifika, profil ve `bundle_id` birbiriyle eşleşmelidir. Profilin süresi dolmuş
olabilir. `.p12` parolasını doğru girdiğinizden emin olun.

**Kamera açılmıyor:** Kamera iznini iOS Ayarlar > Boykot Dedektifi bölümünden açın. Simülatörde
kamera bulunmaz; barkodu elle girerek test edebilirsiniz.

**Barkod eşleşmiyor:** Open Food Facts'te ürünün marka alanı eksik olabilir. Barkodun doğru
okunduğundan emin olun ve sonucu kesin bilgi olarak değerlendirmeyin.

**Testler simulator bulamıyor:** Xcode > Settings > Platforms bölümünden bir iOS simulator runtime
kurun veya CI'daki simulator seçim adımını güncelleyin.

## Sorumluluk reddi

Bu uygulama bağımsız bir açık kaynak projesidir; boykot.co, Apple veya herhangi bir marka ile resmî
bağlantısı yoktur. Veriler boykot.co'nun halka açık sayfalarından derlenir ve doğrulukları garanti
edilmez. Marka adları ve açıklamalar ilgili hak sahiplerine aittir. Boykot kararlarınızı verirken
kaynak sayfayı ve güncel bilgileri teyit edin.

Veri, marka ve üçüncü taraf lisans bilgileri için [NOTICE.md](NOTICE.md) dosyasına bakın. Uygulama
kodu ve veri seti farklı lisans koşullarına tabidir; veri setini yeniden dağıtmadan önce kaynak
sitenin koşullarını kontrol edin.
