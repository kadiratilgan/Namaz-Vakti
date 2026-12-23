# Namaz Vakti – Buradan devam

Bu klasör, App Store'da yayında olan **Namaz Vakti** iPhone uygulamasının tüm kaynak kodudur
(yayında 1.4, build 9 — 19 Ara 2026). Sonraki sürüm 1.5, build numarası 13 olarak hazırlanmıştır (henüz yayımlanmadı).
Başka bir yapay zekâ aracıyla (Claude Code, Codex, Cursor vb.) devam ederken bu dosyayı ilk olarak okut.

## 1.5 Build 13 (23 Ara 2026)
- Kaynak: kullanıcının beş renk temalı güncel Build 12 ZIP dosyası. Kıble pusulası ve konum kaynakları kullanıcının istediği gibi aynen bırakıldı; önceki kıble incelemesindeki sorunlar bu pakette düzeltilmedi.
- Renk teması değişiminde Ayarlar sekmesinin ve kaydırma durumunun korunması için renk değişimi kök ekranı yeniden oluşturmuyor. Ortak UI bileşenleri tema değişimini izliyor.
- iOS simge isteği tek seferde bir tane; başarısızlık veya desteklenmeme durumunda açık bilgi ve yeniden deneme (desteklenen cihazlarda). Açılışta/aktifleşmede uyum kontrolü.
- Widget zaman çizelgesi temayı kaydediyor; canlı etkinliğin içerik durumuna tema eklenip mevcut etkinliğe güncelleme gönderiliyor. iOS güncellemelerin gösterim zamanını yönetir.
- Widget yazılarının kontrastı artırıldı. Firuze ve Kum açık widget arka planı hafif koyulaştırıldı; açık widget altın/açıklama tonları ve koyu Bordo açıklama tonu iyileştirildi. Logolar, uygulama paletleri ve ürünler korunuyor.
- 2 XCTest ve 1 UI regresyon testi eklendi. Kaynak/yapılandırma kontrolleri ve sayısal kontrast denetimi yapıldı; Xcode, XCTest ve gerçek iPhone üzerinde test henüz yapılmadı.
- Önce Xcode Run, renk geçişlerini ve ana ekran/kilit ekranını cihazda dene, Product > Test; ardından 1.5 (13) Archive.

## 1.5 Build 12 (22 Ara 2026) — önceki tarihsel notlar (kullanıcı daha sonra pusula tasarımını değiştirdi)
- Kıble ekranı yalnızca Kâbe'ye dönülmesi gereken açıyı gösteren tek dinamik oka dönüştürüldü. Kuzey yalnızca hesaplama referansıdır.
- Cihazın gerçek ve güncel GPS konumu kıble için öncelikli; izin yoksa seçili şehir ve WMM2025 manyetik sapma düzeltmesi kullanılır. Namaz vakti şehri değiştirilmez.
- GPS kesilmesi geçerli pusula verisini silmez; son ölçüm 30 saniye sonra yaklaşık olarak işaretlenir ve sensör yeniden başlatılabilir. Eski, düşük hassasiyetli veya doğrulanmamış konumla kesin yön onayı verilmez.
- 25°–90° arası pozitif sensör hata payında yaklaşık ok gösterilir; negatif, geçersiz veya 90° üstü ölçümlerde güvenilir yön gösterilmez.
- Build 11'in namaz vakti ve bildirim düzenlemeleri korunmuştur. Üç eski test doğru XCTest sınıfına taşındı. Yeni kıble regresyon testleri eklendi.
- Fiziksel sensör kalibrasyonu ve Xcode testleri bu ortamda çalıştırılamadı; iPhone üzerinde test gerekli.

## 1.5 Build 11 tarihsel notları (22 Ara 2026)
- Build 10 kaynaklarının incelenmesiyle bildirilen 9 sorun için düzeltmeler: konum/izin ve saat dilimi doğrulaması, bildirim planlama ve test sonucu, takvim silme ve yeniden deneme, örnek şehirde takip engeli, kıble sensör güncelliği ve konum doğrulaması, eski Live Activity içeriği, iptal edilen harita aramaları ve gerçek StoreKit fiyatları.
- Ek olarak, .ics dosya kimlikleri şehre özgü hale getirildi ve gizlilik metni Apple konum/harita hizmetleriyle uyumlu hale getirildi.
- App Store'daki 1.4 sürümü değişmedi. Bundle ID, Team, App Group ve ürün kimlikleri değiştirilmedi.
- Bu paket Linux ortamında kaynak ve yapılandırma kontrollerinden geçirildi. Xcode derlemesi, XCTest ve gerçek iPhone testi henüz çalıştırılmadı. Apple'ın arka plan yenilemesi ve bildirim teslimi garanti değildir.
- Xcode ile aç, önce cihazda Run ve Product > Test yap; ardından 1.5 (11) için Archive.

## 1.5 Build 10 tarihsel notları (20 Ara 2026)
- Gece yarısı sınırları, yüksek enlem tahmini ve dakika düzeltmeleri; bildirim öncelikleri ve erteleme; konum/kıble yarış durumları düzeltildi. Tahmini vakitler işaretlenir; resmî cami takvimiyle birebir doğrulama değildir.
- iOS uygulaması, widget ve test kaynakları SDK tip kontrolünden geçti. Gerçek Adhan ile 54.379 gün/yöntem örneği ve 20 ayrı regresyon/planlayıcı kontrolü başarılı. Fiziksel iPhone testi kullanıcı tarafından Xcode Run ile yapılacak.
- Sürüm 1.5, build 10 korunmuştur. Bu son düzeltmelerin GitHub'a gönderilmesi ve App Store yayın işlemi henüz yapılmadı.

## Proje
- SwiftUI, iOS 17+. Xcode projesi: `NamazVakti.xcodeproj` (çift tıkla açılır).
- `project.yml` XcodeGen tanımıdır; `NamazVakti.xcodeproj` ondan üretilir (GitHub Actions › "Generate Xcode project").
  Apple Watch uygulaması iPhone uygulamasına gömülmez (mağazada yok).
- GitHub deposu (son yerel düzeltmeler henüz gönderilmedi): https://github.com/kadiratilgan/Namaz-Vakti
- App Store: App ID 6842069547 · Bundle ID com.kadiratilgan.namazvakti · Team 4T6TNR635C
  · App Group group.com.kadiratilgan.namazvakti. Mağaza ana dili İngilizce (tr, de de var).
- Bağış ürünleri (tüketilebilir, onaylı): `…tip.coffee` Küçük Destek 4,99 €, `…tip.meal` Orta Destek 13,99 €,
  `…tip.develop` Süper Destek 29,99 € (EN Small/Medium/Super Tip, DE Kleines/Mittleres/Großes Trinkgeld).
- AB DSA: tüccar (trader) olarak doğrulandı.

## Klasörler
- `App/` – uygulama (Vakitler, Takvim, Kıble, Ayarlar ekranları; servisler: bildirim, konum, takvim, bağış/StoreKit)
- `Shared/` – vakit hesaplama (Adhan kütüphanesi), tema, ayarlar, çeviriler (`Localizable.xcstrings`: TR/EN/DE)
- `Widgets/` – ana ekran ve kilit ekranı widget'ları, canlı etkinlik (Dynamic Island)
- `Watch/`, `WatchWidgets/` – Apple Watch uygulaması (şu an mağazada yok, plan dışı)
- `Tests/`, `UITests/` – testler
- `AppStore-Ekranlar/` – mağazadaki güncel ekran görüntüleri (tr/, en/, de/ — 1206×2622)
  ve bağış ürünü inceleme görseli (Destek-inceleme.png)
- `ROADMAP.md` – yapılanlar ve sıradaki işler

## Yayın adımları (kısaca)
1. project.yml + Xcode projesinde MARKETING_VERSION / CURRENT_PROJECT_VERSION'ı artır (iki haneli sürüm: 1.5 …).
2. Xcode › Product › Archive → Organizer › Distribute App › App Store Connect.
3. App Store Connect'te sürümü aç, Yenilikler (TR/EN/DE), build'i bağla — **build'in sürümünü de kontrol et**
   (App Store Connect'te 1.2 sürümüne ait fazladan bir build 8 var).
4. Submit for Review.

## Kurallar
- Her değişiklik bu klasöre (~/Desktop/Namaz Vakti Projem) ve GitHub'a kaydedilir; klasörde yalnızca güncel dosyalar.
- Arayüz metinleri Türkçe yazılır, `Localizable.xcstrings`'e EN ve DE çevirisi eklenir. Başlıklar Türkçede
  her kelimenin baş harfi büyük; açıklamalar normal cümle.
