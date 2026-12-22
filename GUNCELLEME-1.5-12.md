# Namaz Vakti 1.5 (12) — Kıble pusulası düzeltmesi

Bu paket Build 11'den oluşturulmuştur. App Store'daki 1.4 ve önceki Build 11 paketi değiştirilmemiştir.

## Kıble
- Tek, belirgin bir ok artık Kâbe'ye doğru gereken **telefonun üst kenarına göre** dönüşü gösterir. Kuzey harfleri, kuzey oku ve telefonun kuzeye göre yönünü gösteren merkez etiketi kaldırıldı.
- Kıble açısı Adhan'ın Kâbe'ye büyük daire üzerindeki başlangıç yönünden gelir. İşaretli saat yönünde dönüş: (kıble açısı − gerçek telefon yönü + 180) mod 360 − 180.
- Konum izni varsa cihazın taze GPS konumu kıble için öncelikli kullanılır. GPS konumu namaz vakitleri için elle seçilmiş şehri değiştirmez. Konum yoksa seçilen şehir ve doğrulanmış WMM2025 manyetik sapma modeli kullanılır.
- Konum/GPS hatası tek başına geçerli manyetik pusula ölçümünü silmez. 30 saniye boyunca yeni ölçüm gelmezse eski ölçüm yaklaşık olarak kalır; hassas onay kapatılır ve sensör yeniden başlatılır. Yeni ölçüm geldiğinde normal durum geri gelir.
- 25°–90° arasında pozitif hata payı ile ok yaklaşık yön olarak gösterilir. Negatif, geçersiz veya 90° üstü ölçümde yön gösterilmez. Konum veya sensör belirsizse kesin onay/titreşim verilmez.
- Build 11'de yanlış XCTest sınıfına eklenmiş üç test doğru sınıfa alındı. Dört yeni regresyon testi eklendi.
- Önceki sürümdeki vakitler, bildirimler, takvim, harita araması ve satın alma düzeltmeleri ile imza ayarları korunmuştur.

## Kontrol
- 27 Swift kaynak dosyasında yapısal ayraç kontrolü ve 12 plist/entitlement/privacy dosyası, XcodeGen ve Xcode referanslarından sürüm 1.5 / build 12 doğrulaması.
- 555 çeviri anahtarı (8 yeni, üç dilde); 38 XCTest test tanımı.
- Bağımsız Python hesapları: altı şehrin coğrafi Kâbe açısı; 33.360 telefon yönü / manyetik sapma örneği ile işaretli dönüş ve dairesel sınır kontrolü. Bu Swift XCTest çalıştırması değildir.
- Xcode SDK derlemesi ve fiziksel iPhone sensör testi bu ortamda yapılamadı.

## iPhone'da kontrol
1. Xcode > Run ile 1.5 (12) sürümünü yükle.
2. Telefonu ekran yukarı gelecek şekilde yatay tut. Mıknatıslı kılıfı, metal yüzeyi ve mıknatısları uzaklaştır.
3. Kıble ekranını aç. Büyük okun Kâbe'yi gösterdiğini ve telefonu döndürdüğünde okun ters yönde döndüğünü kontrol et. Oku ekranın üstüne getir.
4. Örnek: Freiburg merkezinin coğrafi kıble açısı yaklaşık 125° (güneydoğu), Berlin 137°, İstanbul 152°. Bunlar şehir merkezleri için referans değerleridir; cihazın gerçek konumu değişince açı değişir.
5. Konum izni yokken şehir seçerek ve konum izni varken otomatik GPS ile ayrı ayrı test et. Fiziksel sensör kalibrasyonu gerektiğinde telefonu havada 8 çizerek hareket ettir.
6. 30 saniye sabit tut; ok kaybolmadan son ölçüm uyarısını ve tekrar dönünce güncellenmeyi kontrol et. İzin iptali, GPS kesintisi ve yeniden açılışta da test et.
7. App Store'a yüklemeden önce Product > Test ve cihaz testi başarılı olmalı.
