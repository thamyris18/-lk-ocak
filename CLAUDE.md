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

## Godot sürümü (geçiş başladı)

Kullanıcıyla Godot'ya geçmeye karar verdik (2.5D kalıyor, telefondan web linkiyle deneniyor). Oyun yalnızca **yatay** oynanır: taban 844×390; dik tutulunca "yan çevir" ekranı çıkar ve oyun durur, Android'de ilk dokunuşta tam ekran + yatay kilit (`export_presets.cfg` içindeki `head_include`). Dikey düzen yapılmayacak.

- Proje: `godot/` (Godot 4.4.1, GDScript). `scripts/game.gd` simülasyon, `ground.gd` zemin, `world_view.gd` nesne çizimi, `ui.gd` arayüz, `main.gd` kamera/giriş/kayıt.
- Deneme kipi: oyun adresinin sonuna `#demo` eklenirse kayıt yapılmaz; yeni binalar, hayvanlar ve bir ayı ocağın yanına konur (görsel kontrol için).
- Simülasyon testi (ekransız): `godot --headless --path godot --script res://tests/sim_test.gd`
- Zemin karoları `tools/godot_zemin.py` ile `assets/atlas.png`'den üretilir.
- 3. aşama görselleri (yeni binalar, mamut, gergedan, ayı, domuz, keçi, koyun, köpek, akıncı) `assets/kaynak/8..12-*.webp` içinde; `tools/godot_yeni_sprite.py` bunları kesip `godot/assets/atlas2.png/json` üretir. `world_view.gd` iki sayfayı birlikte kullanır. Yeni çizim istekleri için: `docs/chatgpt-yeni-gorseller.md` (örnek resimler `docs/referans/`).
- Web dışa aktarma: `godot --headless --path godot --export-release Web ../docs/oyun/index.html`. Şablon: tek iş parçacıklı (`web_nothreads`), böylece GitHub Pages'te özel başlık gerekmez.
- Yayın: GitHub Pages, `main` dalı `docs/` klasörü. Oyun adresi: https://thamyris18.github.io/-lk-ocak/oyun/
- Bulut oturumunda Godot yoksa: `Godot_v4.4.1-stable_linux.x86_64.zip` ve export şablonlarından `web_nothreads_release.zip` GitHub sürümlerinden indirilir, `~/.local/share/godot/export_templates/4.4.1.stable/` içine konur.
- Harita 128×128 kare (`Game.N`). Zemin 16×16 parçalara bölünür, ekran dışı parçalar çizilmez.
- Taşıma sırası: 1) temel (dünya, köylüler, kulübe/tarla/depo, mevsimler) ✓ 2) av, balık, çömlek, kurtlar, hava ✓ 3) gelişim ağacı, alet/giysi, hastalık, buzul çağı hayvanları, ayı, akınlar, köpekler ✓ 4) komutlar (takip, gönder, iş ver, öncelik, taşı, yık), patika ve çiğnenen yollar, küçük harita, olay günlüğü, kış tahmini, otomatik kurallar, Kabile paneli ✓ HTML sürümü, Godot ona yetişene kadar ana oyun olarak kalır.

## Çalışma düzeni

- Oyun ayrıca bir claude.ai artifact'ı olarak yayınlanıyor; güncellemeden sonra yeniden yayınla.
- Görseller: `assets/kaynak/` içindeki ChatGPT çizimleri `tools/sprite_paketle.py` ile `assets/atlas.*` sayfasına paketlenir; `atlas.webp` base64 olarak `index.html` içindeki `ATLAS_SRC` satırına gömülür.
- Değişiklikten sonra oyunu tarayıcıda (Playwright) dene: konsol hatası olmasın, telefon boyutunda ekran görüntüsüne bak.
