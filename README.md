# MnavMirror — iPhone yansıtma uygulaması (GitHub'da .ipa derler)

Bu repo, iPhone ekranını araç head unit'ine yollayan uygulamayı içerir. GitHub Actions
(bulut Mac) **imzasız bir .ipa** derler; sen indirip Sideloadly/AltStore ile kendi Apple ID'nle
imzalayıp kurarsın.

## .ipa'yı alma adımları
1. GitHub'da **yeni boş repo** aç (private olabilir).
2. Bu klasörün içindekilerin **tamamını** repoya yükle (sürükle-bırak ya da git push).
   Önemli: `.github/workflows/ios-ipa.yml` dosyası da gitsin (gizli klasör, atlama).
3. Yükleme biter bitmez **Actions** sekmesine git → "build-ipa" çalışması başlar (yoksa
   "Run workflow" de). ~3-5 dk.
4. Çalışma bitince en altta **Artifacts → `MnavMirror-unsigned-ipa`**'yı indir. İçinde
   `MnavMirror-unsigned.ipa` var.
5. Bu imzasız .ipa'yı **Sideloadly/AltStore** ile iPhone'una kur (kendi Apple ID'nle imzalar).

## Kullanım (kurulduktan sonra)
- iPhone: Kişisel Erişim Noktası aç, araca USB ile tak, head unit alıcısını çalıştır.
- Hızlı test: uygulamayı aç → "Uygulama-içi testi başlat".
- Tam ekran: Denetim Merkezi → Ekran Kaydı'na basılı tut → MnavMirror'ı seç → Yayını Başlat.

## İçerik
- `project.yml` — XcodeGen projesi (ana uygulama + ReplayKit yayın uzantısı).
- `.github/workflows/ios-ipa.yml` — derleme akışı.
- `App/`, `Shared/`, `BroadcastExtension/` — Swift kaynakları.

## Not
İlk derleme denemesinde küçük bir hata çıkarsa Actions log'unu bana getir; düzeltirim.
Derleme imzasızdır (CODE_SIGNING_ALLOWED=NO); imza sideload aracında yapılır.
