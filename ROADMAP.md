# Namaz Vakti – Yol haritası

## 1.0 (yayında, 3 Aralık 2026)
App Store id 6842069547, build 1.0.0 (3). Apple Watch uygulaması 1.0'a dahil değil.

## 1.1 (6 Aralık 2026 incelemeye gönderildi, build 1.1.0 (4))
Yeni ikon (bordo / koyuda gri), ikonla uyumlu widgetlar, 4 kilit ekranı widgetı, halkalı ana ekran kartı,
rozetten hesaplama yöntemi, şehir arama düzeltmesi, destek bölümü (Kahve 4,99 / Pizza 13,99 / Uygulamayı geliştir 29,99 €).
DSA: uygulama "trader" olarak beyan edildi (15 Ara 2026).

### Plan notları
1. **Geliştiriciye destek butonu**
   - App Store Connect'te 3 tüketilebilir ürün: `com.kadiratilgan.namazvakti.tip.coffee` (4,99 €), `.meal` Orta Destek (13,99 €), `.develop` Süper Destek (29,99 €); coffee = Küçük Destek
   - Bağış adları (Küçük/Orta/Süper Destek, EN Tip, DE Trinkgeld) + yeni inceleme görseli (AppStore-Ekranlar/Destek-inceleme.png) yüklendi. 15 Ara: Süper ve Küçük Destek incelemeye gönderildi. Süper/Küçük onaylandı (17 Ara); Orta Destek 1.3 ile gönderildi
   - `SupportCard.isEnabled = true` (App/Services/TipStore.swift)
   - Ürünler build ile birlikte incelemeye gönderilecek
2. **Tasarlanmış mağaza görselleri** (TR/DE/EN): marka renkli arka plan, başlık, iPhone çerçevesi; 4–5 görsel, 1206×2622
## Sonraki sürüm (1.5, build 13) — hazırlananlar
- 23 Ara: 1.5 (build 13) App Store Connect'te oluşturuldu (sürüm id fe7205ce…), Yenilikler + açıklamalar (renk temaları, namaz takibi, Ramazan sayacı) TR/EN/DE güncellendi, inceleme notu 1.5'e göre yazıldı, build 13 bağlandı; kullanıcı incelemeye gönderdi → Waiting for Review.
- 23 Ara tema: renk teması değişince bazı ekran parçaları (ör. Namaz Takibi çubukları) eski temanın renginde kalıyordu. Tüm ekranlar seçili temayı izleyip anında yeniden çiziliyor.
- 23 Ara yakındaki camiler: arama 6 yerine 14 dilde (İspanyolca, İtalyanca, Portekizce, Arnavutça, Rusça, Yunanca, Bengalce, Çince eklendi); isim eşleştirmesi büyük/küçük harf ve aksandan bağımsız; adında cami kelimesi geçmeyen yerler (ör. "Eyüp Sultan") en az 3 farklı dil aramasında çıkıyorsa kabul ediliyor.
- 23 Ara bildirim: Ramazan'da akşam vakti girince "Akşam" ve "İftar (Ramazan)" bildirimleri aynı saniyede iki kez geliyordu. Ayrı iftar bildirimi ve ayarı kaldırıldı; iftarı normal akşam vakti bildirimi bildiriyor.
- 23 Ara açılış sarsıntısı: her açılışta Vakitler ekranında bir anlığına "Konum güncelleniyor…" kartı çıkıp kayboluyor, tüm ekranı aşağı-yukarı kaydırıyordu (ekran kaydında görüldü). Bu ara adım artık kart olarak gösterilmiyor; sadece gerçek konum sorunları gösteriliyor.
- 23 Ara: Kullanıcının beş renkli Build 12 projesi temel alındı. Kıble kodu ve ayarları değiştirilmedi.
- Ayarlar sekmesi renk geçişinde korunur; ikon değişimi seri ve yeniden denenebilir; widget ve mevcut Live Activity için tema durumuyla güncelleme gönderilir.
- Widget kontrastı artırıldı; ikon görselleri ve uygulamanın beş ana renk paleti değişmedi. TR/EN/DE durum metinleri, iki birim testi ve bir UI testi eklendi. Xcode ve iPhone testi bekliyor.

## 1.5, build 12 — tarihsel notlar
- 23 Ara widget: sıradaki vakit satırı tüm widgetlarda altın sarısı (koyu modda bordoydu).
- 23 Ara widget koyu mod: bordo yazılar pembemsi görünüyordu; logodaki bordoya yaklaştırıldı (şehir/alt yazı 0xC9677F→0xC44660, sıradaki vakit 0xD9718A→0xCB4E67). Logodaki koyu bordo siyah zeminde okunmadığı için okunabilir en koyu ton seçildi.
- 23 Ara widget: şehir adının yanındaki konum simgesi kaldırıldı (sadece süstü; otomatik/elle konumdan bağımsız hep görünüyordu). Artık üç widgetta da aynı başlık, şehir adına daha çok yer.
- 23 Ara widget açık mod: bordo logodaki bordoya göre ölçülerek ayarlandı (yukarıdan aşağı 0x6C1021→0x460F1C); Zümrüt/Gece/Firuze aynı yöntemle. Kum değişmedi.
- 23 Ara widget: koyu arka plan saf siyah (iOS'un üstten parlaklığıyla logodaki siyaha denk geliyor; ölçüm: logo ~26→10, widget önce ~37→13); 6 vakitli kare widgetta üstteki geri sayım kaldırıldı, sadece vakitler.
- 23 Ara açılış ekranı: iOS'un açılış ekranı (LaunchBackground) uygulama çalışmadan gösterildiği için temaya göre değiştirilemez; bordo yerine nötr renk yapıldı (açık #F4F2F0, koyu #101010), böylece hangi tema seçiliyse bordo görünmeden o temanın ekranı açılır. Ayarlar'da Tema / Renk Teması / Saat biçimi ayrı kartlarda.
- 23 Ara RENK TEMALARI: Ayarlar › Görünüm › Renk Teması: Bordo (varsayılan), Zümrüt, Gece Mavisi, Firuze, Kum. Seçilen tema uygulama renklerini, widgetları ve ana ekran simgesini (alternatif simge; iOS kısa bir uyarı gösterir) birlikte değiştirir. Firuze'de mercan (#FFB08A) ve Kum'da altın (#F2CF7E) okunabilirlik için açıldı. Simgeler mevcut logonun renkleri değiştirilerek üretildi (AppIcon-Zumrut/Gece/Firuze/Kum). Kullanıcı cihazda denedi ve beğendi (23 Ara).
- 23 Ara widget arka planı (açık mod) logodaki bordoya yaklaştırıldı: daha koyu ve doygun 0x6E1229→0x2A040E (iOS'un eklediği açık tonu dengeler).
- 23 Ara widget arka planı (koyu mod) logodaki siyaha yaklaştırıldı: 0x1C1C1C→0x070707 yerine 0x0A0A0A→0x000000.
- 23 Ara widget: orta boy 6 vakitli widgetın üstündeki süre artık canlı geri sayım (diğer widgetlarla aynı saniyede); önceden widget güncellendiği andaki sabit "x sa y dk sonra" yazısıydı, geride kalıyor ve kesiliyordu.
- 23 Ara kıble uyarıları sadeleşti: 15° hata payına kadar uyarı yok, 15–25° tek satır "Yaklaşık yön", 25° üstü kalibrasyon uyarısı; "Pusulayı yeniden başlat" yalnızca pusula hiç veri vermiyorsa.
- 23 Ara kıble: build 12'deki tek oklu kadran yerine 1.4'teki pusula geri geldi (K/D/G/B kadranı telefonla döner, altın ok ve Kâbe simgesi kıbleyi gösterir). Kadran kalibrasyon gerekirken de sensörü izler; manyetik yön WMM2025 sapmasıyla düzeltilir, GPS varsa kıble cihaz konumundan hesaplanır. 3° içinde "Kıble yönündesiniz" ve titreşim (kalibrasyon gerekirken değil). Uyarılar korundu.
- 20 Ara son kapsamlı düzeltme: vakitler gerçek zaman damgalarına göre (gece yarısını aşan yatsı dahil), vakit takibi doğru güne göre; dakika düzeltmeleri vakit sırasını koruyacak şekilde sınırlanır. Kutup koşullarında en yakın geçerli enlemle tahmini vakitler gösterilir ve arayüz/widget/takvim/imsakiye/bildirimlerde belirtilir; yerel caminin takvimi esas alınmalıdır. Bildirim kapasitesi öncelikleri, kısa vakitlerin çıkış uyarısı, geçerli erteleme ve test bildirimlerinin korunması; manuel konumu eski GPS isteğiyle ezmeme ve gerçek kuzey yokken yanıltıcı kıble oku göstermeme düzeltildi. Konum bilinmeden takvim dışa aktarımı kapalı; Apple konum çözümleme açıklamaları güncellendi. TR/EN/DE çevirileri ve dört XCTest regresyonu eklendi. 1.872 aylık örnek, 33.215 yüksek enlem günlük örneği ve 19.292 ek mezhep/yüksek enlem kombinasyonu sıralama hatası olmadan geçti; 8 önceki ve 12 yeni planlayıcı kontrolü başarılı. iOS uygulaması, widget ve XCTest kaynakları SDK tip kontrolünden geçti; fiziksel iPhone testi henüz yapılmadı (kullanıcı Xcode ile yükleyecek).
- 20 Ara 3. tur: Hicri takvim ve Ramazan tarihleri seçilen şehrin saat diliminde; Hicri düzeltme 24 saat yerine takvim günü olarak uygulanıyor. Yıllık ay adları ve namaz takibi hafta günleri doğru saat diliminde biçimlendiriliyor. Bildirim ve widget günleri şehrin gece yarısından hesaplanıyor; önceki günün henüz geçmemiş yatsı bitiş hatırlatması da korunuyor. Tek seferlik bildirimlerin tetikleme zamanı UTC olarak sabitleniyor. Bu senaryolar için regresyon testleri eklendi. Sürüm 1.5, build 10 olarak hazırlandı (henüz yayımlanmadı).
- 20 Ara hata düzeltmeleri (dış inceleme): bildirimlerin eş zamanlı yeniden planlanması (sıra numarası + artıkları temizleme); namaz takibi ve vakit günleri şehrin saat dilimine göre; konum yokken "Konumun Bilinmiyor" uyarısı (İstanbul vakitleri yerine); Dynamic Island ayarı artık çalışıyor; takvimi kaldırırken arka plandaki eşitleme takvimi geri getirmiyor; kıble pusulası doğruluk düşükse kalibrasyon uyarısı ve "kıble yönündesiniz" denmiyor; canlı etkinlik vakit girince "… vakti girdi" gösteriyor ve arka plan yenilemesi vakit saatine göre isteniyor; test bildirimi izin yoksa uyarıyor; Regaib Kandili bildirimi; bağış ürünleri kısmen yüklenirse eksikler yeniden yükleniyor; gizlilik metni (son konum cihazda saklanır) düzeltildi.
- 20 Ara 2. tur: bildirim planlaması artık sırayla çalışıyor (bir planlama bitmeden diğeri başlamıyor, geride kalanlar atlanıyor); konum bilinmiyorsa bildirim, widget ve canlı etkinlik İstanbul vakitleriyle çalışmıyor (widget "Konumun Bilinmiyor" gösteriyor); takvim kaldırılırken arka plan eşitlemesi ayarı yeniden açamıyor; takvim, imsakiye ve tarihler tamamen seçilen şehrin saat dilimine göre; Dynamic Island ayarı genişletilmiş görünümde de geçerli. Canlı etkinliğin kendi kendine bir sonraki vakte geçmesi iOS'ta sunucusuz garanti edilemez (vakit girince "… vakti girdi" gösteriliyor).
- 21 Ara kıble: konum izni yokken (elle şehir) pusula manyetik kuzeyle çalışıyor; ok 25° hassasiyete kadar gösteriliyor (önce 10°). Derlendi (No Issues), iPhone'a yüklendi; kıble cihazda henüz denenmedi.
- Küçük widget sadeleştirildi: arka plandaki cami silüeti kaldırıldı; konum · kalan süre (altın) · ilerleme · sıradaki vakit (simge + saat).

## 1.4 (build 9) — onaylandı, App Store’da yayında (19 Ara 2026)
- İlk açılışta konum izni penceresi, karşılama ekranındaki "Konuma izin ver" düğmesine basılmadan kendiliğinden açılıyordu (açılışta refreshAll → requestOnce). Düzeltildi: açılışta konum yalnızca izin zaten verilmişse güncellenir (LocationService.refreshIfAuthorized).
- Takvim › Ramazan: Ramazan boyunca üstte iftara / imsaka kalan süre kartı (ilerleme çubuklu). Bayram arifesi akşamı gizlenir. Debug derlemede (Xcode Run) her zaman görünür, test için; App Store derlemesinde yalnızca Ramazan'da.

## 1.3 (build 8) — onaylandı, App Store’da yayında (17 Ara 2026)
- Bildirimler: önce 7 günün "vakit girdi" bildirimleri planlanır (uygulama açılmasa da bir hafta gelir), sonra hatırlatmalar; son bildirimden sonra "uygulamayı aç" notu
- Kılındı işaretlenen vaktin "vakit çıkmadan" uyarısı iptal edilir
- Yeni kullanıcı varsayılanı: her vakit 15 dk kala + vakit girdi; "çıkmadan" kapalı
- "Titreşim" seçeneği kaldırıldı → "Sessiz" (iPhone sessiz bildirimi titretmez); geliştirici notu kaldırıldı
- Cuma hatırlatma açıklaması gerçek ayarı gösteriyor
- Takvim/İmsakiye: farklı saat dilimindeki elle seçilmiş şehirde gün kayması düzeltildi
- Bağış: ürünler yüklenmemişse yeniden dener, internet yoksa uyarır; işlem dinleyicisi açılışta
- İlk açılışta hesaplama yöntemi ülkeye göre (eski kullanıcılar Diyanet'te kalır)
- Eski/kullanılmayan kod temizlendi (künye, eski ayar anahtarları)
- ASC: 1.3 sürümü oluşturuldu (id 8a85e04a…), ana dil İngilizce, Yenilikler TR/EN/DE, inceleme notu, yeni EN ekran görüntüleri ✓
- Build 8 yüklendi ve 1.3'e bağlandı; 1.3 + Orta Destek aynı taslak gönderimde (ed8c90cd), durum Ready for Review
- 17 Ara: Süper ve Küçük Destek adları onaylandı. 1.3 + Orta Destek gönderildi; yanlışlıkla eski 1.2 (8) build bağlandığı için Apple ITMS-90062 ile geri çevirdi. Doğru build 1.3 (8) (id 7c52367a…) bağlandı, 20:14'te yeniden gönderildi; 17 Ara akşamı 1.3 ve Orta Destek ONAYLANDI.
- NOT: ASC'de 1.2 sürümüne ait fazladan bir build 8 var (13 Ara). Build bağlarken sürüm (preReleaseVersion) da kontrol edilmeli; sonraki build numarası 9 olmalı.

## 1.2 (build 7) — onaylandı, App Store’da yayında (14 Ara 2026)
- Destek butonları: Küçük Destek (4,99 €), Orta Destek (13,99 €), Süper Destek (29,99 €) – ürün kimlikleri aynı
- Tüm arayüz yazılarında kelime başları büyük (Manuel Konum gibi); TR ve EN, Almanca olduğu gibi
- Ayarlar'da sürüm kısa gösterilir (1.2)
- Ana ekran: logo kaldırıldı, konum tam genişlikte; bugünün vakitleri kompakt liste
- Namaz Takibi: vakit girince daireye dokunarak işaretleme, bugün X/5, son 7 gün, seri (cihazda saklanır)
- Kıble kadranı koyu modda bordo; ayar ekranları uygulama renklerinde; açılış hızlandırıldı (vakit önbelleği)
- Yayın öncesi: App Store Connect'te bağış ürünlerinin adları güncellenecek (TR Küçük/Orta/Süper Destek, EN Small/Medium/Super Tip, DE Kleines/Mittleres/Großes Trinkgeld)

## Sonraki sürümler
- Planlanmış özellik yok. (iPhone Duo desteği düşünülmüyor — 18 Ara 2026; Android sonraya bırakıldı.)

## Reklam
- Apple Ads: 31 ülke (Avrupa + Türkiye), 5 €/gün, 30 gün, CPT ≤ 0,60 €, 20 anahtar kelime (TR/DE/EN)
- Fikir: Instagram videosu, cami afişi (QR), Ramazan 2027 kampanyası

## Sürüm numaraları
- Bundan sonra iki haneli: 1.2, 1.3, … (1.2.0 gibi üç haneli değil). project.yml'de MARKETING_VERSION "1.2" hazır.
- Uygulama içinde sürüm kısa gösteriliyor ("1.2", build numarası yok) — 1.2 ile gelecek.

## Notlar
- Mac'teki proje: watch uygulaması "Embed Watch Content" aşamasından çıkarıldı; project.yml'de de watch bağımlılığı yok.
- Apple Watch: şimdilik plan dışı.

### 21 Aralık 2026 — Kıble pusulası son güvenilirlik düzeltmesi (1.5 / 10)
- Gerçek kuzey için konum izni zaten varsa kıble ekranı açıkken ayrı Core Location yöneticisi konumu günceller; ekran kapanınca durur. Manuel şehir, konum izni ve namaz vakti akışı birbirine karışmaz. Yeni bir konum izni penceresi tetiklenmez.
- Konum izni yoksa seçilen şehrin koordinatları ile çevrimdışı NOAA/NCEI ve BGS WMM2025 (2025–2030) manyetik sapması düzeltilir. Şehrin gerçekten bulunulan şehir olması gerekir; tahmini yön olarak açıkça işaretlenir. Model süresi dolarsa veya manyetik alan güvensiz ise yanıltıcı ok yerine açıklama ve coğrafi kıble açısı gösterilir. Model 2030 öncesi yenilenmelidir. Kaynak: https://www.ncei.noaa.gov/products/world-magnetic-model ; test değerleri: https://www.ncei.noaa.gov/sites/g/files/anmtlf171/files/2025-02/WMM2025testvalues.pdf .
- 0–10° hata payı normal; 10–25° yaklaşık; 25° üzeri veya geçersiz ölçümde kalibrasyon. Manyetik düzeltme her zaman yaklaşık. Yeşil/altın doğrulama ve titreşim yalnızca gerçek kuzey, hedefe yakınlık ve düşük toplam belirsizlikte; kesin yön iddiası yerine “Kıbleye yakınsınız”. Cihazda pusula yoksa ayrı mesaj.
- TR/DE/EN çevirileri, 5 XCTest regresyon yöntemi ve WMM2025 resmi referans değerleri eklendi. Gerçek Swift kodu üstünde 61 yerel mantık kontrolü (12 resmi model örneği dahil) geçti. iOS uygulaması ve XCTest SDK tip kontrolü başarılı. Fiziksel iPhone sensörü, konum izinleri, arayüz ve imzalı Xcode build/Archive henüz denenmedi. Build numarası ve diğer özellikler değiştirilmedi.
