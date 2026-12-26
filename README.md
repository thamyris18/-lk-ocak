# Stone Age Village: Tribe Sim

(eski adı İlk Ocak)

Telefonda oynanan, izometrik bir taş devri köy kurma oyunu. Oyun Buz Çağı'nda başlar: mamut, yünlü gergedan, mağara ayısı ve kurtlar dolaşır. Köylüler odun keser, taş kırar, meyve toplar, tarla eker, avlanır, balık tutar, çömlek, alet ve giysi yapar. Gelişim ağacıyla Eski Taş Çağı'ndan Bakır Çağı'na ilerlenir; Orta Taş Çağı'nda iklim ısınır, keçi, koyun ve yaban domuzu gelir, mamutlar zamanla çekilir.

Gece-gündüz, dört mevsim ve hava olayları (yağmur, kuraklık, sert kış) var. Kurtlar, mağara ayıları ve yabancı kabile akınları köyü tehdit eder; avcılar ve köpekler savaşır, diğerleri sığınır, çitler tehlikeyi durdurur. Giysisiz köylüler kışın üşür ve hastalanabilir; şifacı iyileştirir, totem mutluluk verir. Her köylünün yaşı, becerileri ve mutluluğu vardır.

## Oyna

Telefonda (yatay tut) ya da bilgisayarda: https://thamyris18.github.io/-lk-ocak/oyun/

Oyun Godot 4 motoruyla yapıldı (`godot/` klasörü), web'e dışa aktarılıp GitHub Pages'te yayınlanıyor. Kurulum gerekmez.

- Bir parmakla sürükle: haritada gez. İki parmakla (ya da fare tekerleğiyle) yakınlaş.
- Bir köylüye, ağaca ya da binaya dokun: ne yaptığını gör. Kartın altındaki düğmelerle köylüyü takip et, bir yere gönder ya da işini değiştir; binayı önceliğe al, taşı ya da yık; kaynakları öncelikli topla.
- **İnşa**: kulübe, tarla, depo, patika ve çit (art arda dokunarak çiz), av kulübesi, balıkçı kulübesi, çömlekçi; gelişimle alet atölyesi, dikimevi, kurutma çardağı, şifacı, totem, ağıl
- **İşçiler**: köylülere iş ver.
- **Gelişim**: bilgi puanıyla yeni teknolojiler ve çağlar.
- **Kabile**: kabilenin durumu, kış hazırlığı, otomatik iş kuralları ve olay günlüğü (bir kayda dokununca kamera oraya gider).
- Sol üstteki küçük haritaya dokunarak hızlıca gezin. Çok yürünen yerlerde kendiliğinden patika izi oluşur.

Oyun her 10 saniyede bir tarayıcıya kaydedilir.

## Kod nasıl düzenlendi

| Dosya | Ne yapar |
| --- | --- |
| `godot/scripts/game.gd` | Simülasyon: dünya üretimi, köylü yapay zekâsı, yol bulma, mevsim ve hava, av, hayvanlar, ayı, akınlar, köpekler, gelişim ağacı, komutlar, kış tahmini, otomatik kurallar, kayıt |
| `godot/scripts/ground.gd` | Zemin karoları (16×16 parçalar hâlinde) |
| `godot/scripts/world_view.gd` | Ağaçlar, binalar, köylüler, hayvanlar; derinlik sırasıyla çizim |
| `godot/scripts/ui.gd` | Arayüz: kaynak şeridi, paneller, bilgi kartı, küçük harita |
| `godot/scripts/main.gd` | Kamera, dokunma, kayıt/yükleme, deneme kipi (`#demo`) |
| `godot/tests/sim_test.gd` | Ekransız simülasyon testi |

## Eski HTML sürümü (donduruldu)

Oyun önce tek dosyalık bir HTML sürümü olarak yazıldı (`index.html`). Godot sürümü bütün özelliklerine yetiştiği için HTML sürümü artık güncellenmiyor; olduğu gibi duruyor. Bir tarayıcıda açılarak hâlâ oynanabilir.

## Fikirler

Sıradaki özellikler için beyin fırtınası tahtası Claude'da duruyor.

## Görseller

Görseller ChatGPT/Codex ile çizildi ([istekler](docs/gorsel-istekleri.md)). Orijinal sayfalar `assets/kaynak/` içinde. `tools/sprite_paketle.py` bunları keser ve `assets/atlas.png` sprite sayfasını üretir. Eski HTML sürümünde bu sayfa `index.html` içine gömülüdür. Godot sürümünün sayfaları `godot/assets/` içinde (`tools/godot_zemin.py`, `tools/godot_yeni_sprite.py`).
