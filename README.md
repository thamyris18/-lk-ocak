# İlk Ocak

Telefonda oynanan, izometrik bir taş devri köy kurma oyunu. Köylüler odun keser, taş kırar, meyve toplar, tarla eker, avlanır, balık tutar ve çömlek yapar. Gece-gündüz, dört mevsim ve hava olayları (yağmur, kuraklık, sert kış) var. Geceleri kurt sürüleri gelebilir; avcılar savaşır, diğerleri ateşe ve kulübelere sığınır, çitler kurtları durdurur. Her köylünün yaşı, becerileri ve mutluluğu vardır.

## Nasıl oynanır

`index.html` dosyasını bir tarayıcıda aç. Kurulum gerekmez, tek dosyadır.

- Bir parmakla sürükle: haritada gez
- İki parmakla (ya da fare tekerleğiyle) yakınlaş
- Bir köylüye, ağaca ya da binaya dokun: ne yaptığını gör
- **İnşa et**: kulübe, tarla, depo, çit (art arda dokunarak çiz), av kulübesi, balıkçı kulübesi, çömlekçi
- **İşçiler**: köylülere iş ver (oduncu, taşçı, toplayıcı, çiftçi, avcı, balıkçı, çömlekçi). + düğmesi o işte en becerikli köylüyü seçer.

Oyun tarayıcıya her 10 saniyede bir kaydedilir.

## Kod nasıl düzenlendi

Her şey `index.html` içinde:

| Bölüm | Ne yapar |
| --- | --- |
| `genWorld` | Haritayı tohumdan üretir: göller, kıyılar, ormanlar, kayalar, çalılar |
| `decide`, `updateV` | Köylü yapay zekâsı: rolüne göre iş seçer, gider, çalışır, taşır |
| `updateWolves`, `spawnWolves` | Kurt sürüleri: gece gelir, köylü kovalar, ateşten ve çitten kaçınır, sabah gider |
| `setWeather` | Hava olayları ve etkileri |
| `lvl`, `mult`, `xpAdd` | Köylü becerileri, mutluluk ve yaşın iş hızına etkisi |
| `astar` | Yol bulma: suyun ve binaların etrafından dolaşır |
| `assignRoles` | İşçiler panelindeki sayılara göre köylülere rol dağıtır |
| `newDay` | Günlük hesap: yemek ve odun tüketimi, yiyecek bozulması, mutluluk, doğum, yaşlılık, ölüm, mevsim ve hava |
| `render` ve `draw*` | İzometrik çizim. Görseller `spr()` ile sprite sayfasından çizilir; sayfa yüklenemezse kodla çizilen yedek şekiller kullanılır |
| `ser`, `load` | Kayıt ve yükleme (`localStorage`) |

## Fikirler

Sıradaki özellikler için beyin fırtınası tahtası Claude'da duruyor. Sırada: düşman kabileler, yeni çağa geçiş, hayvan evcilleştirme.

## Görseller

Görseller ChatGPT/Codex ile çizildi ([istekler](docs/gorsel-istekleri.md)). Orijinal sayfalar `assets/kaynak/` içinde. `tools/sprite_paketle.py` bunları keser ve `assets/atlas.png` sprite sayfasını üretir. Oyun tek dosya kalsın diye bu sayfa `index.html` içine gömülüdür.
