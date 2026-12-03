# Namaz Vakti – Yol haritası

## 1.0 (yayında, 3 Aralık 2026)
App Store id 6842069547, build 1.0.0 (3). Apple Watch uygulaması 1.0'a dahil değil.

## 1.1 (sıradaki güncelleme)
1. **Geliştiriciye destek butonu**
   - App Store Connect'te 3 tüketilebilir ürün: `com.kadiratilgan.namazvakti.tip.coffee` (4,99 €), `.meal` (9,99 €), `.develop` (19,99 €)
   - DSA durumu "trader" olarak güncellenecek
   - `SupportCard.isEnabled = true` (App/Services/TipStore.swift)
   - Ürünler build ile birlikte incelemeye gönderilecek
2. **İngilizce ve Almanca mağaza ekran görüntüleri** (4 sekme, 1206×2622)
3. **iPhone Duo uyumu**
   - Duo simülatöründe iç (7,6") ve dış ekranı test et
   - Gerekirse yatay mod ve geniş ekran düzeni (ör. Vakitler + Takvim yan yana)

## Notlar
- Mac'teki proje: watch uygulaması "Embed Watch Content" aşamasından çıkarıldı; project.yml'de de watch bağımlılığı yok.
- Apple Watch: şimdilik plan dışı.
