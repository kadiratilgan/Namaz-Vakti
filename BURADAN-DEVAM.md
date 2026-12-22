# Namaz Vakti – Buradan devam

Bu klasör, App Store'da yayında olan **Namaz Vakti** iPhone uygulamasının tüm kaynak kodudur
(yayında 1.4, build 9 — 19 Ara 2026). Sonraki sürüm 1.5, build numarası 11 olarak hazırlanmıştır (henüz yayımlanmadı).
Başka bir yapay zekâ aracıyla (Claude Code, Codex, Cursor vb.) devam ederken bu dosyayı ilk olarak okut.

## 1.5 Build 11 (22 Ara 2026)
- Build 10 kaynaklarının incelenmesiyle bildirilen 9 sorun için düzeltmeler: konum/izin ve saat dilimi doğrulaması, bildirim planlama ve test sonucu, takvim silme ve yeniden deneme, örnek şehirde takip engeli, kıble sensör güncelliği ve konum doğrulaması, eski Live Activity içeriği, iptal edilen harita aramaları ve gerçek StoreKit fiyatları.
- Ek olarak, .ics dosya kimlikleri şehre özgü hale getirildi ve gizlilik metni Apple konum/harita hizmetleriyle uyumlu hale getirildi.
- App Store'daki 1.4 sürümü değişmedi. Bundle ID, Team, App Group ve ürün kimlikleri değiştirilmedi.
- 22 Ara: kullanıcı Xcode'da çalıştırdı, iPhone'da test etti ve 1.5 (11) için Archive yaptı. Apple'ın arka plan yenilemesi ve bildirim teslimi garanti değildir.
- Sırada: Organizer › Distribute App ile App Store Connect'e yükleme, ASC'de 1.5 sürümü + Yenilikler (TR/EN/DE), build 11'i bağlama (sürümünü kontrol et), Submit for Review.

## 1.5 Build 10 tarihsel notları (20 Ara 2026)
- Gece yarısı sınırları, yüksek enlem tahmini ve dakika düzeltmeleri; bildirim öncelikleri ve erteleme; konum/kıble yarış durumları düzeltildi. Tahmini vakitler işaretlenir; resmî cami takvimiyle birebir doğrulama değildir.
- iOS uygulaması, widget ve test kaynakları SDK tip kontrolünden geçti. Gerçek Adhan ile 54.379 gün/yöntem örneği ve 20 ayrı regresyon/planlayıcı kontrolü başarılı. Fiziksel iPhone testi kullanıcı tarafından Xcode Run ile yapılacak.
- Sürüm 1.5, build 10 korunmuştur. Bu son düzeltmelerin GitHub'a gönderilmesi ve App Store yayın işlemi henüz yapılmadı.

## Proje
- SwiftUI, iOS 17+. Xcode projesi: `NamazVakti.xcodeproj` (çift tıkla açılır).
- `project.yml` XcodeGen tanımıdır; `NamazVakti.xcodeproj` ondan üretilir (GitHub Actions › "Generate Xcode project").
  Apple Watch uygulaması iPhone uygulamasına gömülmez (mağazada yok).
- GitHub deposu (1.5 build 11 kodu gönderildi, 22 Ara): https://github.com/kadiratilgan/Namaz-Vakti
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
