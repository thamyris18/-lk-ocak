# İlk Ocak: ChatGPT için piksel sanat istekleri

Bu notu ChatGPT'ye (görsel üretimi açık) adım adım ver. Her görseli ayrı iste; hepsi aynı tarzda olsun diye önce **Ortak tarz** bölümünü yapıştır.

## Ortak tarz (her istekten önce yapıştır)

> Taş devri köy kurma oyunu için piksel sanat sprite istiyorum. Kurallar:
> - İzometrik görünüm, 2:1 oran (zemin karesi 64×32 piksel)
> - Sınırlı palet, en fazla 24 renk; sıcak toprak tonları, orman yeşilleri, ateş turuncusu (#f0a63a)
> - Net piksel kenarları, kenar yumuşatma (anti-aliasing) yok, bulanıklık yok
> - Işık sol üstten gelsin, gölge sağ alta düşsün
> - Arka plan tamamen şeffaf (PNG)
> - Her nesnenin tabanı karenin ortasında dursun
> - Metin, logo, filigran yok
> - Gerçek bir oyunu taklit etme, özgün tasarım olsun

## 1. Zemin kareleri (64×32)

> Ortak tarza uygun 4 zemin karesi: çimen, kum (kıyı), toprak (köy merkezi), su. Her biri için ilkbahar, yaz, sonbahar ve kış (karlı) olmak üzere 4 mevsim sürümü. Tek bir sprite sayfasında 4×4 ızgara olarak ver.

## 2. Doğa nesneleri (64×64)

> Çam ağacı, yapraklı ağaç (4 mevsim), kesilmiş kütük, büyük kaya, yarı kırılmış kaya, meyveli çalı, meyvesi toplanmış çalı. Tek sprite sayfasında.

## 3. Binalar (96×96)

Her biri için hem bitmiş hâli hem de iskeleli inşaat hâli:

> - Ocak: taş halka içinde ateş, 4 kare animasyon
> - Kulübe: deri çadır, ahşap direkler
> - Depo: odun ve taş yığını
> - Tarla: boş, filizlenmiş, olgun buğday (3 aşama)
> - Çit: tek direk, sağa-sola ve yukarı-aşağı bağlanan çit parçaları
> - Av kulübesi: ahşap kulübe, boynuz süsü, kuruyan deri
> - Balıkçı kulübesi: kulübe ve asılı balıklar
> - Çömlekçi: kulübe, kubbe biçiminde kil fırını, önünde çömlekler

## 4. Köylüler (32×48, 8 yön isteğe bağlı)

> Taş devri köylüsü, deri tunik. Animasyonlar: yürüme (4 kare), çalışma/vurma (4 kare), balık tutma (2 kare), taşıma (elinde odun / taş / meyve / et / balık / tahıl / kil). Ayrıca çocuk (daha küçük), yaşlı (beyaz saçlı) ve mızraklı avcı sürümleri.

## 5. Hayvanlar (48×32)

> - Geyik: otlama ve yürüme, 4'er kare
> - Kurt: gri, yürüme, koşma ve saldırı, 4'er kare. Gece için parlayan sarı gözlü bir sürüm.

## 6. Hava ve arayüz

> - Yağmur damlası, kar tanesi ve kuru toz parçacıkları (8×8)
> - Arayüz simgeleri (24×24): odun, taş, yiyecek, çömlek, nüfus, mutluluk yüzü, buğday, et, balık

## 7. Yeni binalar ve Buz Çağı hayvanları

Godot sürümünde çizildi ve bağlandı (bkz. `docs/chatgpt-yeni-gorseller.md`). Patika karosu ile hasta/üşüyen simgeleri henüz yok.

> - Binalar (bitmiş ve iskelet hâli): alet atölyesi (kemik ve taş yığınlı), dikimevi (gerilmiş deriler), kurutma çardağı (asılı et şeritleri), şifacı kulübesi (kurutulmuş otlar), oymalı totem direği, ağıl (çitle çevrili küçük alan), patika karosu
> - Mamut: yünlü, kıvrık dişli; yürüme (4 kare), otlama (2 kare), saldırı (2 kare). Büyük: 96×64
> - Yünlü gergedan: yürüme ve saldırı, 64×48
> - Mağara ayısı: yürüme, saldırı (ayağa kalkma), 64×48
> - Yaban domuzu, keçi, koyun: yürüme ve otlama, 48×32
> - Köpek: yürüme ve koşma, 32×24
> - Yabancı kabile savaşçısı: köylüden farklı renkli giysi, yüz boyası, mızrak; yürüme ve saldırı
> - Hasta ve üşüyen köylü simgeleri, öncelik bayrağı (16×16)

## Görselleri oyuna koyma

Üretilen PNG dosyalarını depoda `assets/` klasörüne koy (örneğin `assets/binalar.png`). Sonra bana söyle; kodla çizilen şekillerin yerine bu sprite'ları bağlarım. Görseller hazır olana kadar oyun kendi çizimleriyle çalışmaya devam eder.
