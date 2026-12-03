# İlk Ocak

Telefonda oynanan, izometrik bir taş devri köy kurma oyunu. Köylüler odun keser, taş kırar, meyve toplar, tarla eker, avlanır ve balık tutar. Gece-gündüz ve dört mevsim var; kışı atlatmak için yiyecek ve odun biriktirmek gerekiyor.

## Nasıl oynanır

`index.html` dosyasını bir tarayıcıda aç. Kurulum gerekmez, tek dosyadır.

- Bir parmakla sürükle: haritada gez
- İki parmakla (ya da fare tekerleğiyle) yakınlaş
- Bir köylüye, ağaca ya da binaya dokun: ne yaptığını gör
- **İnşa et**: kulübe, tarla, depo, av kulübesi, balıkçı kulübesi
- **İşçiler**: köylülere iş ver (oduncu, taşçı, toplayıcı, çiftçi, avcı, balıkçı)

Oyun tarayıcıya her 10 saniyede bir kaydedilir.

## Kod nasıl düzenlendi

Her şey `index.html` içinde:

| Bölüm | Ne yapar |
| --- | --- |
| `genWorld` | Haritayı tohumdan üretir: göller, kıyılar, ormanlar, kayalar, çalılar |
| `decide`, `updateV` | Köylü yapay zekâsı: rolüne göre iş seçer, gider, çalışır, taşır |
| `astar` | Yol bulma: suyun ve binaların etrafından dolaşır |
| `assignRoles` | İşçiler panelindeki sayılara göre köylülere rol dağıtır |
| `newDay` | Günlük hesap: yemek ve odun tüketimi, doğum, ölüm, mevsim değişimi |
| `render` ve `draw*` | İzometrik çizim; tüm grafikler kodla çizilir, dışarıdan görsel yok |
| `ser`, `load` | Kayıt ve yükleme (`localStorage`) |

## Fikirler

Sıradaki özellikler için beyin fırtınası tahtası Claude'da duruyor: kurt saldırıları, yeni çağa geçiş, hayvan evcilleştirme, mevsim olayları ve daha fazlası.
