# İlk Ocak

Telefonda oynanan, izometrik bir taş devri köy kurma oyunu. Oyun Buz Çağı'nda başlar: mamut, yünlü gergedan, mağara ayısı ve kurtlar dolaşır. Köylüler odun keser, taş kırar, meyve toplar, tarla eker, avlanır, balık tutar, çömlek, alet ve giysi yapar. Gelişim ağacıyla Eski Taş Çağı'ndan Bakır Çağı'na ilerlenir; Orta Taş Çağı'nda iklim ısınır, keçi, koyun ve yaban domuzu gelir, mamutlar zamanla çekilir.

Gece-gündüz, dört mevsim ve hava olayları (yağmur, kuraklık, sert kış) var. Kurtlar, mağara ayıları ve yabancı kabile akınları köyü tehdit eder; avcılar ve köpekler savaşır, diğerleri sığınır, çitler tehlikeyi durdurur. Giysisiz köylüler kışın üşür ve hastalanabilir; şifacı iyileştirir, totem mutluluk verir. Her köylünün yaşı, becerileri ve mutluluğu vardır.

## Godot sürümü

Oyun Godot motoruna taşınıyor (`godot/` klasörü). Telefonda dene: https://thamyris18.github.io/-lk-ocak/oyun/ . Şimdilik temel sistemler var; diğer özellikler aşama aşama taşınıyor. O zamana kadar ana oyun `index.html`.

## Nasıl oynanır

`index.html` dosyasını bir tarayıcıda aç. Kurulum gerekmez, tek dosyadır.

- Bir parmakla sürükle: haritada gez
- İki parmakla (ya da fare tekerleğiyle) yakınlaş
- Bir köylüye, ağaca ya da binaya dokun: ne yaptığını gör. Kartın altındaki düğmelerle köylüyü takip et, bir yere gönder ya da işini değiştir; binayı taşı, yık ya da önceliğe al; kaynakları öncelikli topla.
- **İnşa et**: kulübe, tarla, depo, patika ve çit (art arda dokunarak çiz), av kulübesi, balıkçı kulübesi, çömlekçi; gelişimle alet atölyesi, dikimevi, kurutma çardağı, şifacı, totem, ağıl
- **İşçiler**: köylülere iş ver. + düğmesi o işte en becerikli köylüyü seçer. Altta otomatik kurallar var (örneğin odun 40'ın altına düşünce oduncu ekle).
- **Gelişim**: bilgi puanıyla yeni teknolojiler ve çağlar
- Gün kutusuna dokun: kış tahmini ve kabilenin durumu. **Menü**: olay günlüğü (bir kayda dokununca kamera oraya gider), küçük harita, yeni oyun
- Sol üstteki küçük haritaya dokunarak hızlıca gezin. Çok yürünen yerlerde kendiliğinden patika izi oluşur.

Oyun tarayıcıya her 10 saniyede bir kaydedilir.

## Kod nasıl düzenlendi

Her şey `index.html` içinde:

| Bölüm | Ne yapar |
| --- | --- |
| `genWorld` | Haritayı tohumdan üretir: göller, kıyılar, ormanlar, kayalar, çalılar |
| `decide`, `updateV` | Köylü yapay zekâsı: rolüne göre iş seçer, gider, çalışır, taşır |
| `updateWolves`, `spawnWolves` | Kurt sürüleri: gece gelir, köylü kovalar, ateşten ve çitten kaçınır, sabah gider |
| `setWeather` | Hava olayları ve etkileri |
| `TECH`, `research` | Gelişim ağacı, bilgi puanı ve çağlar |
| `updateWild`, `WILDP` | Yabani hayvanlar: mamut, gergedan, yaban domuzu, keçi, koyun; ağıldaki hayvanlar |
| `updateBears`, `updateRaiders`, `updateDogs` | Mağara ayısı, kabile akınları (çit kırma, yağma), köpekler |
| `tryCraft`, `tryHeal`, `tryHerd` | Alet ve giysi yapımı, şifacı, çoban |
| `forecast`, `autoTick` | Kış tahmini ve otomatik iş kuralları |
| `demolish`, `moveBld`, `modeTap` | Yıkma, taşıma ve köylüyü bir yere gönderme |
| `drawMini`, `jumpTo` | Küçük harita ve kamera |
| `lvl`, `mult`, `xpAdd` | Köylü becerileri, mutluluk ve yaşın iş hızına etkisi |
| `astar` | Yol bulma: suyun ve binaların etrafından dolaşır |
| `assignRoles` | İşçiler panelindeki sayılara göre köylülere rol dağıtır |
| `newDay` | Günlük hesap: yemek ve odun tüketimi, yiyecek bozulması, mutluluk, doğum, yaşlılık, ölüm, mevsim ve hava |
| `render` ve `draw*` | İzometrik çizim. Görseller `spr()` ile sprite sayfasından çizilir; sayfa yüklenemezse kodla çizilen yedek şekiller kullanılır |
| `ser`, `load` | Kayıt ve yükleme (`localStorage`) |

## Fikirler

Sıradaki özellikler için beyin fırtınası tahtası Claude'da duruyor.

## Görseller

Görseller ChatGPT/Codex ile çizildi ([istekler](docs/gorsel-istekleri.md)). Orijinal sayfalar `assets/kaynak/` içinde. `tools/sprite_paketle.py` bunları keser ve `assets/atlas.png` sprite sayfasını üretir. Oyun tek dosya kalsın diye bu sayfa `index.html` içine gömülüdür.
