# Namaz Vakti 1.5 (11) — 22 Aralık 2026

App Store'da onaylı 1.4 sürümünün yerine yüklenmeye aday yeni kaynak paketidir. Mevcut App Store sürümü ve Apple hesabı bu çalışma sırasında değiştirilmedi. Önceki 1.5 (10) kaynakları korunmuştur.

## Değişiklikler
1. Konum izni reddedildiğinde otomatik konum kapatılır ve açık durum mesajı gösterilir. Konum ölçümleri doğrulanır; güncelleme hataları bildirilir.
2. Saat dilimi ve koordinatlar geçerli olmayan yerler etkinleştirilmez. Eski geçerli şehir güvenli şekilde tutulur; geçersiz eski kayıt için şehir seçimi gerekir. Sınırda saat dilimi değişimi 3 km kuralına takılmaz.
3. Bildirim planlamasında geçersiz istekler temizlenir; mevcut geçerli istekler kimliğine göre güncellenir, topluca silinmez. Planlama hatası görünür, test sonucu iOS isteği kabul ettikten sonra gösterilir. Yalnızca vakit sonu hatırlatması seçildiğinde önceliklidir.
4. Takvim silme başarısızsa başarı mesajı gösterilmez; senkronizasyon durur ve yeniden silme imkânı korunur. Takvim işlemleri ana iş parçacığından ayrıldı.
5. Şehir seçilmeden örnek vakitlerden namaz işaretleme ve kayıt yapma engellendi.
6. Kıblede yer doğrulanmadan kesin onay veya titreşim verilmez; eski sensör verisi temizlenir, arka plandan dönüşte sensör yeniden başlatılır. Konum izni olmadan WMM2025 yaklaşık yön desteği korunur.
7. Canlı Etkinlik ve Dynamic Island süresi bitince eski vakit yerine güncelleme uyarısı gösterir; arka planda mevcut etkinlik güncellenir, yalnızca ön planda yeni etkinlik başlatılır.
8. Şehir/cami aramasında eski veya iptal edilmiş sonuçlar kullanılmaz; ağ hataları ve yeniden deneme görüntülenir.
9. Destek ücretleri yalnızca StoreKit gerçek mağaza fiyatlarından gelir. Fiyat yokken satın alma kapalıdır; tekrar yükleme seçeneği vardır.
Ek: Şehre özgü ICS etkinlik kimlikleri, satır katlama, UTC tarih gösterimi ve Apple hizmetleriyle uyumlu uygulama içi gizlilik metni.

## Bu pakette yapılan doğrulamalar
- 27 Swift kaynak dosyasında yorumlar ve string interpolation dikkate alınarak dengeli ayraç kontrolü.
- 12 plist/entitlement/privacy manifest dosyası, XcodeGen YAML, tüm string catalog JSON'ları.
- 547 çeviri anahtarı (21 yeni, TR/DE/EN); Xcode kaynak referansları.
- 1.5 / 11 sürümü; imzalama ve App Group tanımları, ürün ve paket kimlikleri korundu.
- 34 XCTest test tanımı (4 yeni regresyon testi). Bunlar bu Linux ortamında çalıştırılmamıştır.
- Xcode SDK derlemesi ve fiziksel iPhone testi henüz yapılmadı; bu nedenle App Store'a yüklemeden önce aşağıdaki kontroller gereklidir.

## Xcode / cihazda son kontrol
1. ZIP dosyasını Masaüstüne çıkar ve NamazVakti.xcodeproj dosyasını aç. Var olan Team ve Bundle Identifier değerlerini değiştirme.
2. Xcode > Product > Clean Build Folder, ardından iPhone hedefinde Build/Run. Product > Test ile XCTest'leri çalıştır.
3. Konum iznini reddet; şehir seçilmeden işaretleme yapılamadığını, Berlin ve İstanbul arasında saat diliminin doğru değiştiğini kontrol et.
4. Bildirim iznini kapat/aç; test bildirimini ve vakit sonu uyarısını dene. Takvimi ekle; takvim izni kaldırıldığında silme uyarısını ve izin verildikten sonra gerçek silmeyi kontrol et.
5. Kıbleyi elle şehir seçerek ve GPS ile dene; uygulamayı arka plana alıp geri dön. Dynamic Island'da vakit değişiminde güncelleme uyarısını kontrol et. Apple'ın arka plan çalıştırma ve bildirim teslim zamanları garanti edilmez.
6. İnterneti kapatıp cami aramasını ve App Store fiyatlarını dene; yeniden açıp tekrar yükle. Xcode StoreKit test ortamında destek ürünlerini kontrol et.
7. Product > Archive. App Store Connect yeni sürüm alanında 1.5 ve build 11 seç. Build 11 daha önce yüklenmişse Apple'ın kabul edeceği daha yüksek bir build numarası seç. Onaylı 1.4 sürümü yeni sürüm yayınlanana dek kullanıcılar için kalır.
