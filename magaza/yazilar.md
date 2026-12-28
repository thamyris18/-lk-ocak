# Google Play sayfası

## Uygulama adı (en çok 30 harf; Türkiye dahil her ülkede aynı)
Stone Age Village: Tribe Sim

## Kısa ve tam açıklama
Her dil ayrı dosyada: `magaza/diller/<dil>.txt` (ilk satır kısa açıklama, `---` altı tam açıklama). Dosyalar: tr, en, de, fr, es, pt, it, pl, ru, id, ja, ko, zh, ar. Mağazada varsayılan dil İngilizce (en-US) seçilir; Türkiye için Türkçe (tr-TR), öteki dilleri "Çevirileri yönet" ile ekle. Resimler: Türkçe `magaza/ekran-1..8.jpg`, öteki diller `magaza/<dil>/ekran-1..8.jpg`; her dilin sayfasına kendi sekizi yüklenir.

## Bölüm ve etiketler
Oyun › Strateji (ya da Simülasyon). Dil: 14 dil. Reklam: yok. Uygulama içi satın alma: VAR (tam sürüm, tek ürün). Uygulamanın kendisi **ücretsiz** işaretlenir.

## Deneme ve tam sürüm (27 Aralık, kullanıcı kararı)
Oyun ücretsiz iner; ilk çağ (Eski Taş) denemedir. Orta Taş Çağı'na geçerken tek ödeme istenir, aynı köy sürer.
Play Console'da kurulacak ürün (Para kazanma › Ürünler › tek seferlik ürünler; önce ödeme profili gerekir, ürün ancak içinde ödeme olan bir paket yüklendikten sonra eklenebilir):
- **Ürün kimliği:** `tam_surum` (oyundaki `satin.gd` `URUN` ile harfi harfine aynı; sonradan değiştirilemez)
- **Ad:** Tam sürüm / Full version. **Açıklama:** Bütün çağlar ve oyun kipleri. Tek ödeme. / All ages and game modes. One payment.
- **Tür:** satın al (kiralama değil), tüketilmez. Fiyatı kullanıcı belirler; ürün "etkin" yapılmazsa oyunda fiyat görünmez.
- **Deneme alımı:** Ayarlar › Lisans testi'ne kendi Google adresini ekle, oyunu iç test bağlantısından kur: ödeme ekranı açılır, para çekilmez.
- Uygulama bir kez ücretsiz yayınlanınca indirme ücretine çevrilemez; tam sürümün fiyatı ise her zaman değişebilir.

## Gizlilik politikası
https://thamyris18.github.io/-lk-ocak/gizlilik.html

## Form yanıtları
- **Uygulama erişimi:** Giriş ya da hesap yok. İkinci çağdan sonrası tek seferlik satın almayla açılır. Google bunu "kısıtlı erişim: Evet" sayar; inceleme kodu ve kullanım yolu (Menü › Tam sürüm › üstteki resme 7 dokunuş › kod) forma yazılır. Kod bu depoda durmaz (1.10.1 ve sonrası).
- **Reklamlar:** Hayır.
- **Veri güvenliği:** Veri toplanıyor ya da paylaşılıyor mu? Geliştirici hiçbir şey toplamaz, ama pakette Google'ın ödeme kitaplığı ve onun internet izni var. Temkinli yanıt: **Finansal bilgiler › Satın alma geçmişi**: toplanıyor, paylaşılmıyor, amaç "uygulama işlevi", aktarımda şifreli. Öteki bütün türler: hayır. (Google'ın bu kitaplık için kesin bir yanıtı bulunamadı; formu doldururken Google'ın güncel yardım metnine bak.)
- **Hedef yaş:** 13–15, 16–17, 18 ve üzeri. (13 altı seçilirse Google'ın ek aile kuralları başlar.)
- **İçerik derecelendirme (Oyun):** Şiddet var: çizim tarzında, kansız dövüş (akıncılar) ve hayvan avı. Cinsellik, küfür, uyuşturucu, kumar, oyuncular arası sohbet, konum paylaşımı: yok. Dijital satın alma: VAR (tam sürüm; rastgele ödül yok).
- **Haber, sağlık, finans, devlet uygulaması:** Hayır.
- **Reklam kimliği (Advertising ID):** Kullanılmıyor.

- **Yapay zekâ beyanı:** Play mağaza sayfası kaydedilirken sorar. Oyunun çizimlerinin bir bölümü yapay zekâ aracıyla üretildi: "yapay zekâyla oluşturulmuş veya düzenlenmiş" seçilir, simge, öne çıkan görsel ve bütün ekran resimleri etiketlenir. Oyunun içinde yapay zekâyla içerik üreten bir özellik yok.
- **Tacirlik:** Evet, satıcı durumu bu uygulama için geçerli (içinde satış var).
- **Form faktörü:** Yalnız telefon ve tablet. "PC'de Google Play Games" oyunlarda kendiliğinden açık gelir, kapatılır (fare ve klavyeyle Play sürümü denenmedi).

## Yükleme sırası
1. Paketi imzala (imzasız `.aab` gelir): anahtarın bulunduğu bilgisayarda `jarsigner -keystore <anahtar> -signedjar stone-age-village.aab stone-age-village-<sürüm>-imzasiz.aab <takma ad>`; parolayı ekranda sorar. Play uygulama imzalama açık kalır, bu yalnız yükleme anahtarıdır; sonraki bütün paketler aynı anahtarla imzalanır.
2. Play Console › Uygulama oluştur (ücretsiz, oyun) › İç test › paketi yükle.
3. `tam_surum` ürününü ekle ve etkinleştir; lisans testi listesini doldur; telefonda satın almayı dene.
4. Uygulama içeriği formları ve mağaza sayfası (14 dil).
5. Kapalı test: kişisel hesapta en az 12 kişi, kesintisiz 14 gün. Kontrol paneli bu oyun için istiyorsa yapılır, istemiyorsa doğrudan üretime geçilir.

## Kapalı testte sorulacak üç soru
1. İlk on dakikada takıldığın, ne yapacağını bilemediğin yer oldu mu?
2. Telefonun ısındı mı, oyun takıldı ya da kapandı mı? (Telefon modeli)
3. Seni oyuna geri getiren ya da soğutan şey ne oldu?

## Sürüm notu (ilk sürüm)
İlk sürüm. Köyünü kurduğun için teşekkürler!
