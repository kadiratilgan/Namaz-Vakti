# Namaz Vakti 1.5 (13) — Renk teması iyileştirmeleri

## Değişiklikler
- Renk seçimi Ayarlar ekranının kimliğini değiştirmiyor ve tab seçimi korunuyor. Yeniden çizim için ortam tema verisi güncellenir.
- Simge değişikliği devam ederken ikinci seçim engellenir. Gerçek simge ile kaydedilen tema açılış/aktifleşmede karşılaştırılır. Başarısızsa tema korunur; yeniden deneme düğmesi gösterilir. Apple simge değişikliğini kendi sistemi üzerinden yürütür.
- Widget'lar zaman çizelgesine kaydedilen renk temasını kullanır. Canlı etkinlik içeriğinde renk kimliği taşınır; tema değiştiğinde mevcut etkinlik güncellenir (eski içerik durumuyla uyumlu).
- Widget metinleri için ayrı renkler ve gerektiğinde koyu arka plan düzeltmesi; geçen vakitler düşük opaklık yerine okunabilir ikincil renkle işaretlenir. Vurgu satırında dolgu yerine ince çerçeve.
- Kullanıcının ikon görselleri, uygulama ana renk paleti, pusula/yön ve konum kodu, StoreKit ürün dosyası, imzalama ve paket kimlikleri değiştirilmedi. Kıble doğruluğu konusunda önceki raporda bildirilen sorunlar kullanıcı talebiyle bu sürüm kapsamı dışında tutuldu.

## Kontroller
- 27 Swift kaynak dosyası: ayraç ve proje referans kontrolü; plist, varlık JSON'ları, Xcode ve XcodeGen sürüm 1.5 / build 13 kontrolü.
- 4 yeni metin Türkçe, İngilizce, Almanca olarak eklendi. Önceki çeviriler aynen korundu.
- 90 sayısal widget kontrast kombinasyonu: en az 4,5:1. Değerlendirme sRGB ham renkleri ve varsayımsal +27 RGB parlaklıkla yapıldı; iOS gerçek ekran görüntüsü ölçümü değildir.
- Bordo: açık min 5.33:1 / koyu min 4.79:1
- Zümrüt: açık min 4.71:1 / koyu min 6.94:1
- Gece Mavisi: açık min 5.81:1 / koyu min 6.29:1
- Firuze: açık min 4.82:1 / koyu min 8.16:1
- Kum: açık min 4.63:1 / koyu min 7.52:1

## Cihazda doğrulama (Xcode)
1. ZIP dosyasını aç ve klasörü Masaüstü'ne taşı. NamazVakti.xcodeproj ile Run.
2. Ayarlar > Renk Teması: her beş rengi sırayla seç; Ayarlar sekmesinde kalma, ikon ve widget görünümünü kontrol et. Sistem simge bildirimi çıkarsa kapat.
3. Uygulamayı kapatıp aç; seçim kalıcılığını ve mevcut simgenin uyumunu doğrula.
4. Bir Live Activity başlat; renk değiştirip kilit ekranı ve Dynamic Island görünümünü kontrol et. iOS widget yenilemelerini geciktirebilir.
5. Açık/koyu mod ve küçük/orta/büyük widget'ları incele. Xcode Product > Test (2 yeni birim testi ve 1 yeni UI testi). UI testi yalnızca uygulama içi akışı doğrular; sistem simge diyaloğu otomatik UI testinde devre dışı.
6. Başarılıysa Product > Archive. App Store için 1.5 (13).

Bu ortamda Xcode, iOS SDK ve fiziksel iPhone bulunmadığından derleme veya XCTest çalıştırılmamıştır. Önce cihazda doğrulanmalıdır. GitHub/App Store'a yükleme yapılmadı.
