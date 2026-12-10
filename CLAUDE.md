# İlk Ocak: Claude için notlar

Kullanıcıyla Türkçe konuş. **Ana oyun Godot sürümü** (`godot/`). Eski tek dosyalık HTML sürümü (`index.html`) kullanıcıyla anlaşılarak donduruldu: ona yeni özellik ekleme, artifact'ını yeniden yayınlama. Yeni işlerin hepsi Godot'da yapılır.

## Godot sürümü

Kullanıcıyla Godot'ya geçmeye karar verdik (2.5D kalıyor, telefondan web linkiyle deneniyor). Oyun yalnızca **yatay** oynanır: taban 844×390; dik tutulunca "yan çevir" ekranı çıkar ve oyun durur, Android'de ilk dokunuşta tam ekran + yatay kilit (`export_presets.cfg` içindeki `head_include`). Dikey düzen yapılmayacak.

- Proje: `godot/` (Godot 4.4.1, GDScript). `scripts/game.gd` simülasyon, `ground.gd` zemin, `world_view.gd` nesne çizimi, `ui.gd` arayüz, `main.gd` kamera/giriş/kayıt.
- Deneme kipi: oyun adresinin sonuna `#demo` eklenirse kayıt yapılmaz; yeni binalar, hayvanlar ve bir ayı ocağın yanına konur (görsel kontrol için).
- Simülasyon testi (ekransız): `godot --headless --path godot --script res://tests/sim_test.gd`
- Zemin karoları `tools/godot_zemin.py` ile `assets/atlas.png`'den üretilir.
- 3. aşama görselleri (yeni binalar, mamut, gergedan, ayı, domuz, keçi, koyun, köpek, akıncı) `assets/kaynak/8..12-*.webp` içinde; `tools/godot_yeni_sprite.py` bunları kesip `godot/assets/atlas2.png/json` üretir. `world_view.gd` iki sayfayı birlikte kullanır. Yeni çizim istekleri için: `docs/chatgpt-yeni-gorseller.md` (örnek resimler `docs/referans/`).
- Web dışa aktarma: `godot --headless --path godot --export-release Web ../docs/oyun/index.html`. Şablon: tek iş parçacıklı (`web_nothreads`), böylece GitHub Pages'te özel başlık gerekmez.
- Yayın: GitHub Pages, `main` dalı `docs/` klasörü. Oyun adresi: https://thamyris18.github.io/-lk-ocak/oyun/
- Bulut oturumunda Godot yoksa: `Godot_v4.4.1-stable_linux.x86_64.zip` ve export şablonlarından `web_nothreads_release.zip` GitHub sürümlerinden indirilir, `~/.local/share/godot/export_templates/4.4.1.stable/` içine konur.
- Zorluk (`Game.diff`: Huzurlu/Normal/Zor), hedefler (`GOALS`, her biri +2 bilgi), öğretici "İlk kış" (`Game.tut`, adımlar `ui.gd` içinde `TUT`) ve tempo (`struggling()`: köy zor durumdaysa akın/ayı/kurt bekler; akın boyu nüfus, çağ ve savunmayla büyür). Ses ve müzik kullanıcı isteğiyle en sona bırakıldı.
- 2. kademe: seçimli olaylar (`Game.event`, `make_event`/`resolve_event`; olay varken simülasyon durur), göçmenler (prestije bağlı), tüccar (`trader`, bakır cevheri `st.cu` yalnızca tüccarda; Bakır Çağı 6, anıt 4 ister), duvarlar (`WALLS`: çit, kazık, taş), gözetleme kulesi + bekçi rolü, taş anıt (serbest oyunda zafer), senaryolar (`SCEN`, toplam hedefle açılır), başarımlar (`ACH`). Oyunlar arası kayıt: `user://ilk-ocak-meta.json` (hedefler, başarımlar, kazanılan senaryolar). Dönüş özeti ve ekran kenarı okları `ui.gd`.
- 3. kademe: zırh/silah (`deri_zirh`: dikişçi giysiden sonra 2 deriden zırh `st.ar` diker; `bakir_silah`, `bakir_zirh` bakır ister; akıncılar buna göre güçlenir), bina yükseltme (`UPG`: kulübe → uzun ev 5 kişi, depo → ambar; `b.lv`, `b.up`, `b.uprog`), toprak verimi (`b.fert`, hasatta düşer, karttan "Dinlendir" `b.rest`, `gubre` ile ağıl yakını güçlenir), Cilalı Taş gelişimleri (`yerlesik`, `ambar`, `gubre`), yük hayvanları (`yuk`, `pack`), kişilikler (`TRAITS`, `v.tr`) ve yas (ölümde 3 gün mutluluk -5), günlük meydan okuma (`scen == "gunluk"`, tarihten tohum `daily_seed_for`, hedef `DAILY`), çağ koşusu (`scen == "kosu"`, 40 gün; miras puanı `meta.legacy`, avantajlar `PERKS`). Tech `cu` alanı bakır ister.
- Deneme adresleri: `#demo`, `#demoev` (olay penceresi), `#demowin` (zafer ekranı), `#demoanit` (kamera anıtta), `#demokosu` (yeni oyun paneli, koşu avantajları), `#demolost` (süre doldu ekranı).
- Görünüm: telefonda bina yerleştirme iki adımlı (dokun: hayalet + yeşil/kırmızı kare, aynı kareye tekrar dokun ya da "Kur"); farede üstüne gelince hayalet, tıkla kur (`main.single_mode`, `mouse_hover`). Bildirimler sol sütunda küçük harita altında; önemsizler (`ui.MINOR`) yalnızca günlüğe. Köylü başında rol işareti (`Game.ROLE_COL`, İşçiler panelinde aynı renk). Gece kısa (`is_night` %22), oyun sabah başlar. Aynalanan sprite'ta eksi genişlik sol kenarı sabit bırakır; `spr` bunu hesaba katar.
- Denge (B grubu): kurt sıklığı ve sürü boyu zorluğa bağlı (Huzurlu'da ilk yıl kurt yok, `wolf_dmg()`), depo sınırı `scap()` (odun/taş/yiyecek; 100 + depo başına 80, ambar 200; dolunca toplama yavaşlar), kulübe 18 odun, başlangıç odunu 40, akın boyu `raid_size()`, akın yağmalayamadan ya da üçte biri ölünce püskürtülmüş sayılır (`raid_stole`), kalabalık köy biraz daha çok yer.
- Menü (sağ üst "Menü"): Devam, Yeni kabile, Kayıt yuvaları (3 yuva, `main.slot_save/slot_load`, `user://` içinde), İstatistik (`Game.hist` günlük [gün, nüfus, yiyecek, odun, taş], `stats.dc` ölüm nedenleri, `ui.Graph`), Ayarlar (`main.cfg`, `user://ilk-ocak-ayar.json`: arayüz boyutu, kenar okları, arka planda duraklat, bildirim süzgeci, gece karanlığı). Ses ayarı yok (ses sonraya bırakıldı).
- Hata düzeltme testi: `godot --headless --path godot --script res://tests/fix_test.gd` (oyun testinde bulunan hataların düzeltmeleri; hepsi OK olmalı).
- Performans testi: `godot --headless --path godot --script res://tests/perf_test.gd` (80 köylü; adım başına ~1 ms olmalı).
- Ekran: telefonda taban 844×390. Bilgisayar/tablette (pencere yüksekliği ≥560) taban yüksekliği `pencere/1.3` olur (en çok 820), arayüz dev görünmez (`main._fit_ui`). Adrese `perf` eklenirse (`#demoperf`) konsola kare hızı, çizim süresi ve çizim komutu sayısı yazılır.
- Çizim hızı: gölgeler arkadaki tek katmanda yumuşak dokuyla, su dalgaları tek komutta çizilir; dünya saniyede 30 kez yeniden çizilir; uzaktayken küçük ayrıntılar atlanır. Yeni çizim kodunda `draw_set_transform` ve tek tek `draw_circle` kullanmaktan kaçın (çizim komutlarını böler).
- Harita 128×128 kare (`Game.N`). Zemin 16×16 parçalara bölünür, ekran dışı parçalar çizilmez.
- Taşıma sırası: 1) temel (dünya, köylüler, kulübe/tarla/depo, mevsimler) ✓ 2) av, balık, çömlek, kurtlar, hava ✓ 3) gelişim ağacı, alet/giysi, hastalık, buzul çağı hayvanları, ayı, akınlar, köpekler ✓ 4) komutlar (takip, gönder, iş ver, öncelik, taşı, yık), patika ve çiğnenen yollar, küçük harita, olay günlüğü, kış tahmini, otomatik kurallar, Kabile paneli ✓ Godot, HTML sürümüne yetişti ve ana oyun oldu.

## Çalışma düzeni

- Değişiklikten sonra: `chk.sh` benzeri ekransız açılış (hata çıktısı olmasın), simülasyon testi, web dışa aktarma, Playwright ile 844×390 ekran görüntüsü (konsol hatası olmasın). Sonra commit, push; GitHub Pages yayınını bekle.
- Kökteki `docs/index.html` oyuna (`docs/oyun/`) yönlendirir.
- Eski HTML sürümü notu (donduruldu): görseller `tools/sprite_paketle.py` ile `assets/atlas.*` sayfasına paketlenip `index.html` içine gömülüydü; claude.ai artifact'ı son hâlinde (v9) bırakıldı.
