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
## Sonraki sürüm (1.5, build 10) — hazırlananlar
- 20 Ara hata düzeltmeleri (dış inceleme): bildirimlerin eş zamanlı yeniden planlanması (sıra numarası + artıkları temizleme); namaz takibi ve vakit günleri şehrin saat dilimine göre; konum yokken "Konumun Bilinmiyor" uyarısı (İstanbul vakitleri yerine); Dynamic Island ayarı artık çalışıyor; takvimi kaldırırken arka plandaki eşitleme takvimi geri getirmiyor; kıble pusulası doğruluk düşükse kalibrasyon uyarısı ve "kıble yönündesiniz" denmiyor; canlı etkinlik vakit girince "… vakti girdi" gösteriyor ve arka plan yenilemesi vakit saatine göre isteniyor; test bildirimi izin yoksa uyarıyor; Regaib Kandili bildirimi; bağış ürünleri kısmen yüklenirse eksikler yeniden yükleniyor; gizlilik metni (son konum cihazda saklanır) düzeltildi.
- 20 Ara 2. tur: bildirim planlaması artık sırayla çalışıyor (bir planlama bitmeden diğeri başlamıyor, geride kalanlar atlanıyor); konum bilinmiyorsa bildirim, widget ve canlı etkinlik İstanbul vakitleriyle çalışmıyor (widget "Konumun Bilinmiyor" gösteriyor); takvim kaldırılırken arka plan eşitlemesi ayarı yeniden açamıyor; takvim, imsakiye ve tarihler tamamen seçilen şehrin saat dilimine göre; Dynamic Island ayarı genişletilmiş görünümde de geçerli. Canlı etkinliğin kendi kendine bir sonraki vakte geçmesi iOS'ta sunucusuz garanti edilemez (vakit girince "… vakti girdi" gösteriliyor).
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
