# İlk Ocak: Claude için notlar

Kullanıcıyla Türkçe konuş. Oyun tek dosya: `index.html` (kendi yazdığımız küçük bir motor, dış kütüphane yok).

## Motor geçişi uyarısı (önemli)

Kullanıcıyla anlaştık: oyun belli bir aşamaya gelene kadar bu küçük motorla devam ediyoruz, sonra Godot gibi hazır bir motora geçiyoruz. Kullanıcı, o aşamaya gelince **uyarılmak** istiyor.

Her oturumda iş yaparken aşağıdaki işaretleri kontrol et. Biri görünürse, işin sonunda kullanıcıya açıkça söyle: "Motor geçişini konuşma zamanı gelmiş olabilir", hangi işaret olduğunu ve neden olduğunu anlat.

1. **Performans**: telefonda kasma, saniyede kare sayısının düşmesi, köylü sayısının yüzlere çıkması.
2. **Mağaza**: kullanıcı App Store / Google Play'e çıkmak, ses, bildirim ya da uygulama içi satın alma istiyor.
3. **Ses ve animasyon**: müzik, ses efektleri, karmaşık animasyonlar istenmeye başladı.
4. **Kod büyüklüğü**: `index.html` içindeki oyun kodu (görsel verisi hariç) yaklaşık 2000 satırı geçti, ya da bir değişiklik başka yerleri sık sık bozuyor.
5. **Gerçek 3D**: kamerayı döndürmek ya da 3D modeller isteniyor.

Ara adım: oyun eğlenceli hâle gelince önce kodu dosyalara bölmek ve telefona kurulabilir hâle getirmek (ör. Capacitor) önerilebilir.

## Çalışma düzeni

- Oyun ayrıca bir claude.ai artifact'ı olarak yayınlanıyor; güncellemeden sonra yeniden yayınla.
- Görseller: `assets/kaynak/` içindeki ChatGPT çizimleri `tools/sprite_paketle.py` ile `assets/atlas.*` sayfasına paketlenir; `atlas.webp` base64 olarak `index.html` içindeki `ATLAS_SRC` satırına gömülür.
- Değişiklikten sonra oyunu tarayıcıda (Playwright) dene: konsol hatası olmasın, telefon boyutunda ekran görüntüsüne bak.
