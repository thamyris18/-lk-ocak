class_name Game
extends RefCounted
## Oyunun tüm durumu ve simülasyonu. Çizim ve arayüz bu sınıfı okur.

signal toast(msg: String, warn: bool)
signal jobs_changed
signal tam_gerek               # deneme sürümünün sınırına gelindi (satin.gd)

const Saga := preload("res://scripts/saga.gd")
const Don := preload("res://scripts/donanim.gd")
const Giy := preload("res://scripts/giysi.gd")
const Odun := preload("res://scripts/odunluk.gd")
const Sifa := preload("res://scripts/sifa.gd")
const Zin := preload("res://scripts/zincir.gd")
const Yig := preload("res://scripts/yigin.gd")
const KuleOk := preload("res://scripts/kuleok.gd")
const Orm := preload("res://scripts/orman.gd")
const Mad := preload("res://scripts/maden.gd")
const Agil := preload("res://scripts/agil.gd")
const Ev := preload("res://scripts/evler.gd")
const Yik := preload("res://scripts/yikim.gd")
const Sinav := preload("res://scripts/sinav.gd")
const Oyku := preload("res://scripts/oyku.gd")
const Kop := preload("res://scripts/kopru.gd")
const Oyn := preload("res://scripts/oyunyeri.gd")
const Ezgi := preload("res://scripts/ezgi.gd")
const Sus := preload("res://scripts/sus.gd")
const Dug := preload("res://scripts/dugun.gd")
const Kis := preload("res://scripts/kisoyun.gd")
const Coc := preload("res://scripts/cocuk.gd")
const Bos := preload("res://scripts/bos.gd")
const Bah := preload("res://scripts/bahce.gd")
const Kapi := preload("res://scripts/kapi.gd")
const Isk := preload("res://scripts/iskele.gd")
const Buz := preload("res://scripts/buz.gd")
const Bal := preload("res://scripts/balik.gd")
const Yem := preload("res://scripts/yemis.gd")
const Anma := preload("res://scripts/anma.gd")
const Kpk := preload("res://scripts/kopek.gd")
const Sel := preload("res://scripts/sel.gd")
const Ilk := preload("res://scripts/ilkkis.gd")
const Yollar := preload("res://scripts/yollar.gd")
const Sef := preload("res://scripts/sefer.gd")
const Ara := preload("res://scripts/arayis.gd")
const Ime := preload("res://scripts/imece.gd")
const Ist := preload("res://scripts/istek.gd")
static var N := 128              # harita kenarı (eski kayıtlar 128, yeni oyunlar NEW_N)
const NEW_N := 192
const NMAX := 192
const DAY := 270.0   # bir gün (sn, 1× hızda); kullanıcı isteğiyle 30 → 45 → 90 → 270. Olağan hız 3× (gün 90 sn), 1×'te gün 4,5 dakika
## Köyün bir günde yediği, içtiği ve ürettiği gün 90 saniyeyken ayarlandı. Günün süresi değişince bunlar DEĞİŞMEZ:
## DK günlük tüketim katıdır; GU günde bir olan ölçeksiz kazanç ve kayıpları büyütür, gs() koddaki (45 saniyelik) "gün" aralıklarını
## (akın, göçmen, kart, kervan…) kısaltır, gp() günlük olasılığı çevirir. Mevsime bağlı olanlar (yağmur, kış uyarısı, hasat) takvimde kalır.
const DK := 3.0
const GU := 2.0
## Sefer katı: yürüyüş ve iş hızı aynı kaldığı için uzun günde köylü bu kadar kat çok sefer yapar. Günlük kazanç aynı kalsın diye ya bir
## seferin yükü bu kadar azalır (yuk, uzun) ya da işin emeği bu kadar uzar (emek). DAY 90 olursa kat 1'dir, oyun eski düzeniyle işler.
const SF := DAY / 90.0
## bir seferde getirilen; n: 90 saniyelik günün yükü. Küsurat şansa kalır (ortalaması tutar), en az 1
static func yuk(n: float) -> int:
	return maxi(1, int(n / SF + randf()))
## yükü 1'in altına inmeyen seferin kaç kat uzun sürmesi gerektiği
static func uzun(n: float) -> float:
	return maxf(1.0, SF / maxf(0.01, n))
static func gs(n: float) -> int:
	return maxi(1, roundi(n / GU))
static func gp(p: float) -> float:
	return 1.0 - pow(1.0 - clampf(p, 0.0, 1.0), GU)
const SDAYS := 5
const GROW := 2.0
const YEAR := DAY * SDAYS * 4
const SEASONS := ["İlkbahar", "Yaz", "Sonbahar", "Kış"]
const Kisi := preload("res://scripts/kisi.gd")
const Bas := preload("res://scripts/baslangic.gd")
const Key := preload("res://scripts/keyif.gd")
const Zor := preload("res://scripts/zorluk.gd")
const NAMES_M := Kisi.M
const NAMES_F := Kisi.F
const LOOKS := 20       # yetişkin görünüş sayısı (cinsiyet başına)
const LOOKS_C := 10     # çocuk görünüş sayısı
const BD := {
	"hut": {"name": "Kulübe", "cost": {"w": 18, "s": 4}, "work": 10.0, "desc": "3 kişilik ev: aile birlikte yerleşir. Evi olmayan ocağın başında yatar."},
	"field": {"name": "Tarla", "cost": {"w": 10, "s": 0}, "work": 4.0, "desc": "Boyunu sen çizersin: ne kadar büyükse o kadar çok yiyecek. 4 kare 10 odun. Kışın ekim olmaz."},
	"well": {"name": "Kuyu", "cost": {"w": 10, "s": 15}, "work": 10.0, "desc": "Temiz su: sucular dereye gitmez, hastalık getirmez. Günde 90 su verir (kuraklıkta 45). Yakın tarlaları sular.", "tech": "kuyu"},
	"store": {"name": "Depo", "cost": {"w": 15, "s": 0}, "work": 6.0, "desc": "Her malın yeri sınırlıdır. Bir depo odun, taş ve yiyecek için 240, öteki mallar (deri, kemik, külçe…) için 40, su için 90 yer açar. Dolunca bir tane daha kur."},
	"odunluk": {"name": "Odunluk", "cost": {"w": 10, "s": 3}, "work": 6.0, "desc": "Odun burada yarılıp istiflenir: 1 odundan 2 yakacak çıkar. Düz odun yanmaz: ocak her gün yemek pişirir, kışın da köyü ısıtır. İlk kıştan önce kur."},
	"road": {"name": "Patika", "cost": {"w": 0, "s": 1}, "work": 0.8, "desc": "Köylüler patikada daha hızlı yürür. Art arda dokunarak çiz."},
	"kopru": {"name": "Köprü", "cost": {"w": 30, "s": 6}, "work": 16.0, "desc": "Dereyi yürüyerek geçirir, iki kıyıyı kendisi bulur (en çok 8 kare). Kurtlar ve akıncılar da geçebilir.", "tech": "kazik"},
	"oyun": {"name": "Oyun yeri", "cost": {"w": 14, "s": 3}, "work": 6.0, "desc": "Çocuklar gündüz burada salıncağa ve tahterevalliye biner, kütüklerde sıçrar. Oynayan çocuk daha mutlu olur."},
	"kapi": {"name": "Duvar kapısı", "cost": {"w": 10, "s": 2}, "work": 4.0, "desc": "Köylüler yaklaşınca açılır, kurda ve akıncıya kapalıdır. Kapı varken köylüler duvardan değil buradan geçer.", "tech": "kazik"},
	"set": {"name": "Toprak set", "cost": {"w": 5, "s": 8}, "work": 5.0, "desc": "Çevresindeki üç kareyi bahar taşkınından korur. Akarsuyun kıyısına kurulur, üstünden geçilir."},
	"iskele": {"name": "İskele", "cost": {"w": 22, "s": 2}, "work": 10.0, "desc": "Ucunda bir balıkçı daha çok balık tutar. Sal bilinince kayık bağlanır: balıkçı açılıp dolu döner."},
	"sepet": {"name": "Balık sepeti", "cost": {"w": 6, "s": 0}, "work": 3.0, "desc": "Kıyının dibine konur, kendi kendine balık dolar. Balıkçı ya da boştaki biri boşaltır. Su donunca çalışmaz."},
	"ari": {"name": "Arı kovanı", "cost": {"w": 12, "s": 2}, "work": 5.0, "desc": "İlkbahar ve yazın bal verir; yakınında çiçek, tarla, elma ağacı varsa daha çok. Bal sofraya, şifaya ve şölene gider.", "tech": "evcil"},
	"bahce": {"name": "Elma ağacı", "cost": {"w": 4, "s": 2}, "work": 3.0, "desc": "Bir yılda büyür, sonra her sonbahar elma verir. Yakınındaki kovan verimini artırır.", "tech": "age1"},
	"mesale": {"name": "Meşale", "cost": {"w": 4, "s": 2}, "work": 2.0, "desc": "Gece çevresini aydınlatır. Süslü köy daha keyifli olur: her ayrı çeşit süs biraz katar."},
	"ciceklik": {"name": "Çiçeklik", "cost": {"w": 0, "s": 5}, "work": 2.0, "desc": "Taş çevrili çiçekler. Kışın kar altında kalır, baharda yeniden açar."},
	"kutuk": {"name": "Oturma kütüğü", "cost": {"w": 6, "s": 0}, "work": 2.0, "desc": "Yorulan köylüler burada yan yana oturup soluklanır."},
	"flama": {"name": "Kabile bayrağı", "cost": {"w": 8, "s": 3}, "work": 3.0, "desc": "Üstünde aşı boyasıyla güneş işareti olan deri bayrak."},
	"kafatasi": {"name": "Boynuzlu direk", "cost": {"w": 6, "s": 3}, "work": 3.0, "desc": "Bizon kafatası, tüyler ve boncuklar: avcıların uğuru."},
	"wall": {"name": "Kazık duvar", "cost": {"w": 4, "s": 0}, "work": 2.5, "desc": "Akıncılar zor kırar; köylüler geçer, kurtlar geçemez. Art arda dokunarak çiz.", "tech": "kazik"},
	"swall": {"name": "Taş duvar", "cost": {"w": 0, "s": 4}, "work": 4.0, "desc": "Akıncıların en zor kırdığı duvar. Art arda dokunarak çiz.", "tech": "age2"},
	"tower": {"name": "Gözetleme kulesi", "cost": {"w": 25, "s": 10}, "work": 8.0, "desc": "Bekçi tehlikeleri uzaktan okla vurur. Oku sayılıdır (30): atölyede yapılır, kuleye taşınır; bitince kulede \"!\" çıkar. Kurtları uzak tutar.", "tech": "yay"},
	"anit": {"name": "Taş anıt", "cost": {"w": 200, "s": 500, "tn": 30}, "work": 240.0, "desc": "Kabilenin mirası, en büyük iş: 30 tunç külçe de ister (Döküm ocağında bakır ve kalaydan). Tamamlanınca oyunu kazanırsın.", "tech": "tunc"},
	"trap": {"name": "Kurt çukuru", "cost": {"w": 3, "s": 0}, "work": 2.0, "desc": "Üstüne basan kurt ölür, ayı ve akıncı ağır yaralanır. Sonra yeniden kurulur. Her çukur kurtları biraz caydırır (en çok 4)."},
	"fence": {"name": "Çit", "cost": {"w": 2, "s": 0}, "work": 1.5, "desc": "Kurtları durdurur, köylüler geçer. Art arda dokunarak çiz."},
	"lodge": {"name": "Av kulübesi", "cost": {"w": 20, "s": 8}, "work": 8.0, "desc": "2 avcıya yer açar. Avcılar geyik ve mamut avlar, tehlikelere karşı savaşır."},
	"fish": {"name": "Balıkçı kulübesi", "cost": {"w": 15, "s": 4}, "work": 7.0, "desc": "Su kenarına kurulur. 2 balıkçıya yer açar."},
	"pottery": {"name": "Çömlekevi", "cost": {"w": 15, "s": 10}, "work": 8.0, "desc": "Kilden çömlek yapılır. Her çömlek 20 yiyeceği bozulmaktan korur."},
	"workshop": {"name": "Alet atölyesi", "cost": {"w": 20, "s": 10}, "work": 8.0, "desc": "Alet, mızrak, yay, topuz, sapan, kalkan ve kule oku yapılır. Aletler bütün işleri hızlandırır; her savaşçı kendi silahını buradan alır.", "tech": "kemik"},
	"tailor": {"name": "Dikimevi", "cost": {"w": 18, "s": 4}, "work": 7.0, "desc": "Deri, kumaş ve yünden giysi, kışlık ve zırh dikilir. Giysisiz köylüler kışın üşür, hastalanır.", "tech": "deri"},
	"rack": {"name": "Kurutma çardağı", "cost": {"w": 12, "s": 0}, "work": 4.0, "desc": "Et ve balık burada kurutulur: 5 etten 4 kuru et. Kuru et hiç bozulmaz, kışa saklanır. Tütsüleme ile tütsühane olur.", "tech": "kurutma"},
	"healer": {"name": "Şifacı kulübesi", "cost": {"w": 18, "s": 6}, "work": 7.0, "desc": "Hastalar burada yatar (4 yatak). Şifacı onları şifalı otla kesin iyileştirir; ot yoksa her bakım yarı yarıya tutar.", "tech": "otlar"},
	"ogut": {"name": "Öğütme taşı", "cost": {"w": 8, "s": 12}, "work": 6.0, "desc": "Tahıl burada un olur. Un fırında ekmeğe dönüşür.", "tech": "ekmek"},
	"firin": {"name": "Fırın", "cost": {"w": 6, "s": 18}, "work": 9.0, "desc": "Undan ekmek pişer: 4 un ve 1 yakacak 6 yiyecek eder. Lapaya göre bir buçuk kat doyurur.", "tech": "ekmek"},
	"gergi": {"name": "Deri germe yeri", "cost": {"w": 12, "s": 2}, "work": 6.0, "desc": "Avdan gelen ham deri burada gerilip kazınır. Giysi, zırh, kalkan ve yay işlenmiş deri ister; ham deriden dikilmez.", "tech": "deri"},
	"otcu": {"name": "Otçu kulübesi", "cost": {"w": 14, "s": 3}, "work": 7.0, "desc": "Otçular haritadaki şifalı otları buraya getirip kurutur (80 ot sığar). Şifacı hastaları ve yaralıları bu otlarla iyileştirir. Kışın ot yetişmez: önceden topla.", "tech": "otlar"},
	"totem": {"name": "Totem", "cost": {"w": 15, "s": 15}, "work": 8.0, "desc": "Atalara saygı: mutluluk ve bilgi verir.", "tech": "ruhlar"},
	"pen": {"name": "Ağıl", "cost": {"w": 20, "s": 0}, "work": 6.0, "desc": "Çoban keçi ve koyun evcilleştirir, her gün sağar, kırkar, fazlasını keser. Kışın saman ister (tahıl hasadından kalır). Çitle çevir: kurt girmesin.", "tech": "evcil"},
	"forester": {"name": "Ormancı kulübesi", "cost": {"w": 14, "s": 2}, "work": 6.0, "desc": "Ormancılar işaretli alanda (9×9 kare) fidan diker, büyüyeni keser: odun hiç tükenmez. Oduncular bu alana girmez."},
	"dokum": {"name": "Döküm ocağı", "cost": {"w": 15, "s": 30}, "work": 12.0, "desc": "Cevher burada eritilir: 1 bakır cevheri ve 2 yakacaktan 3 bakır külçe; Tunç Çağı'nda kalayla tunç. Bakır ve tunç uçlar, aletler, zırh külçe ister.", "tech": "bakir"},
	"tezgah": {"name": "Dokuma tezgâhı", "cost": {"w": 16, "s": 2}, "work": 7.0, "desc": "Keten ve pamuk lifi burada kumaş olur (2 lif bir kumaş). Dikimevi kumaştan giysi diker; deri savaşçılara kalır.", "tech": "dokuma"},
	"grave": {"name": "Mezarlık", "cost": {"w": 6, "s": 12}, "work": 5.0, "desc": "Ölüler buraya gömülür: yas kısalır, hastalık yayılmaz."},
	"shaman": {"name": "Şaman çadırı", "cost": {"w": 15, "s": 5}, "work": 7.0, "desc": "Şaman ritüel ve tören yapar (yağmur, av, şifa, atalar; sonraki çağlarda şölen, masal, taş töreni) ve kültür üretir.", "tech": "ruhlar"},
	"menhir": {"name": "Dikili taş", "cost": {"w": 0, "s": 30}, "work": 12.0, "desc": "Kabilenin gururu: her gün kültür ve biraz mutluluk verir.", "tech": "sanat"},
	"market": {"name": "Pazar yeri", "cost": {"w": 40, "s": 30}, "work": 14.0, "desc": "Dost komşularla ticaret yolu açılır: kervanlar düzenli mal getirir. Kabile panelindeki Komşular bölümünden yol ve ittifak kurulur.", "tech": "ticaret"},
	"fire": {"name": "Ocak", "cost": {"w": 0, "s": 0}, "work": 0.0, "desc": "Kabilenin kalbi."},
}
const BORDER := ["hut", "field", "store", "odunluk", "well", "road", "kopru", "oyun", "fence", "trap", "lodge", "fish", "pottery", "workshop", "gergi", "tailor", "rack", "ogut", "firin", "tezgah", "dokum", "healer", "otcu", "forester", "grave", "totem", "shaman", "menhir", "pen", "wall", "swall", "tower", "market", "anit", "mesale", "ciceklik", "kutuk", "flama", "kafatasi", "kapi", "iskele", "sepet", "ari", "bahce", "set"]
const ROLES := [
	{"k": "wood", "name": "Oduncu", "note": "Ağaç keser"},
	{"k": "stone", "name": "Taşçı", "note": "Kaya kırar; bulunan yataklardan bakır, obsidyen ve tuz getirir"},
	{"k": "gather", "name": "Toplayıcı", "note": "Çalılardan meyve toplar"},
	{"k": "water", "name": "Sucu", "note": "Dereden ya da kuyudan su taşır"},
	{"k": "farm", "name": "Çiftçi", "need": "field", "per": 2, "note": "Tarlaları eker, hasat eder"},
	{"k": "hunt", "name": "Avcı", "need": "lodge", "per": 2, "note": "Geyik avlar, kurtlarla savaşır"},
	{"k": "fish", "name": "Balıkçı", "need": "fish", "per": 2, "note": "Suya yakın kulübede balık tutar"},
	{"k": "yar", "name": "Baltacı", "need": "odunluk", "per": 2, "note": "Odunu yarar, kışlık yakacak istifler"},
	{"k": "orman", "name": "Ormancı", "need": "forester", "per": 2, "note": "Alanında fidan diker, ağaç keser"},
	{"k": "ogut", "name": "Öğütücü", "need": "ogut", "per": 2, "note": "Tahılı una çevirir"},
	{"k": "firin", "name": "Fırıncı", "need": "firin", "per": 2, "note": "Undan ekmek pişirir"},
	{"k": "kurut", "name": "Kurutucu", "need": "rack", "per": 1, "note": "Et ve balığı kurutur"},
	{"k": "doku", "name": "Dokumacı", "need": "tezgah", "per": 2, "note": "Liften kumaş dokur"},
	{"k": "dokum", "name": "Dökümcü", "need": "dokum", "per": 2, "note": "Cevheri külçeye döker"},
	{"k": "derici", "name": "Derici", "need": "gergi", "per": 2, "note": "Ham deriyi gerip kazır"},
	{"k": "potter", "name": "Çömlekçi", "need": "pottery", "per": 2, "note": "Kil kazar, çömlek yapar"},
	{"k": "tool", "name": "Alet ustası", "need": "workshop", "per": 2, "note": "Alet, silah, kalkan ve kule oku yapar"},
	{"k": "tailor", "name": "Dikişçi", "need": "tailor", "per": 2, "note": "Giysi, kışlık ve zırh diker"},
	{"k": "ot", "name": "Otçu", "need": "otcu", "per": 2, "note": "Şifalı ot toplar, kurutur"},
	{"k": "heal", "name": "Şifacı", "need": "healer", "per": 1, "note": "Hasta ve yaralıyı otla iyileştirir"},
	{"k": "herd", "name": "Çoban", "need": "pen", "per": 1, "note": "Hayvan evcilleştirir, sağar, kırkar, keser"},
	{"k": "shaman", "name": "Şaman", "need": "shaman", "per": 1, "note": "Ritüel yapar, kültür üretir"},
	{"k": "guard", "name": "Bekçi", "need": "tower", "per": 1, "note": "Kulede nöbet tutar, okla vurur"},
]
const WALLS := ["fence", "wall", "swall", "kapi"]
# köylünün başındaki rol işareti (İşçiler panelinde de aynı renk)
const ROLE_COL := {"wood": "c98a3a", "yar": "ff8a3c", "ot": "a4d65e", "ogut": "d9cfae", "firin": "f0b060", "derici": "b98258", "orman": "4f9a4a", "kurut": "c4543a", "doku": "e6dcc0", "dokum": "e07a2a", "stone": "a7a9ad", "gather": "d0405a", "water": "6fd0f0", "farm": "e8c547", "hunt": "8a2b1d", "fish": "3f8fd6",
	"potter": "d77a45", "tool": "6f7f8f", "tailor": "9a62c9", "heal": "5fbf5a", "herd": "f2efe6", "guard": "e2553d", "shaman": "ffb84d"}
const ROLE_KIND := {"wood": "tree", "stone": "rock", "gather": "bush"}
const SKILL := {"wood": "wood", "yar": "wood", "ot": "gather", "ogut": "craft", "firin": "craft", "derici": "craft", "orman": "wood", "kurut": "craft", "doku": "craft", "dokum": "craft", "stone": "stone", "gather": "gather", "water": "gather", "farm": "farm", "hunt": "hunt", "fish": "fish", "potter": "pottery", "tool": "craft", "tailor": "craft", "heal": "heal", "herd": "herd", "guard": "hunt", "shaman": "heal"}
const KIND_SKILL := {"tree": "wood", "rock": "stone", "bush": "gather"}
const SKN := {"wood": "Odun", "stone": "Taş", "gather": "Toplama", "farm": "Tarım", "hunt": "Avcılık", "fish": "Balıkçılık", "pottery": "Çömlek", "build": "İnşaat", "craft": "Zanaat", "heal": "Şifa", "herd": "Çobanlık"}
const WEATHER := {"rain": "Yağmur", "drought": "Kuraklık", "harsh": "Sert kış"}
const GT := {"tree": 2.6, "rock": 3.2, "bush": 2.0}
const CARRY := {"tree": 3, "rock": 2, "bush": 2}
const RK := {"tree": "w", "rock": "s", "bush": "f"}
const TUNIC := ["8a5a32", "a06a3a", "6e4a2c", "9b7b4e", "7d5a3c", "b07a48"]
const TECH := [
	{"k": "kemik", "age": 0, "cost": 2, "name": "Kemik aletler", "d": "Alet atölyesi açılır: aletler bütün işleri hızlandırır, savaşçılara kemik uçlu mızrak yapılır."},
	{"k": "deri", "age": 0, "cost": 2, "name": "Deri giysiler", "d": "Deri germe yeri ve Dikimevi açılır: ham deri gerilir, deriden giysi dikilir. Giysiler kış soğuğundan korur. Atölyede sapan yapılır."},
	{"k": "kurutma", "age": 0, "cost": 2, "name": "Yiyecek kurutma", "d": "Kurutma çardağı açılır: et ve balık kurutulur, kuru et bozulmaz."},
	{"k": "otlar", "age": 0, "cost": 2, "name": "Şifalı otlar", "d": "Şifacı kulübesi ve otçu kulübesi açılır: otlar toplanır, hastalar otla iyileşir."},
	{"k": "kuyu", "age": 0, "cost": 2, "name": "Kuyu kazma", "d": "Kuyu açılır: temiz su, kısa yol; yakındaki tarlalar sulanır."},
	{"k": "ruhlar", "age": 0, "cost": 2, "name": "Atalar ruhu", "d": "Totem ve şaman çadırı açılır. Ertesi gün kabile bir inanç seçer."},
	{"k": "kopek", "age": 0, "cost": 3, "req": "kemik", "name": "Köpek evcilleştirme", "d": "Her av kulübesine bir köpek gelir; köpekler avcılarla birlikte savaşır."},
	{"k": "age1", "age": 0, "cost": 3, "need": 4, "name": "Orta Taş Çağı", "d": "Yeni çağ: çakmaktaşı, hayvan evcilleştirme, yay ve ok. Kabile yerleşmeye başlar: balık üçte bir artar, tarlalar biraz daha iyi verir.", "up": 1},
	{"k": "cakmak", "age": 1, "cost": 3, "req": "kemik", "name": "Çakmaktaşı aletler", "d": "Daha iyi aletler: iş hızı +%30, 15 gün dayanır. Atölyede akıncılara karşı taş topuz yapılır."},
	{"k": "evcil", "age": 1, "cost": 3, "name": "Hayvan evcilleştirme", "d": "Ağıl açılır: keçi ve koyun. Arı kovanı da kurulur: bal."},
	{"k": "yay", "age": 1, "cost": 3, "name": "Yay ve ok", "d": "Atölyede yay yapılır (2 odun, 1 deri, 1 kemik): avcı ve bekçiler uzaktan vurur. Gözetleme kulesi açılır."},
	{"k": "sanat", "age": 1, "cost": 3, "name": "Sanat", "d": "Dikili taş açılır. Kültür birikir; Tunç Çağı'nda 30 000 kültüre ulaşan kabile kazanır."},
	{"k": "kazik", "age": 1, "cost": 3, "name": "Kazık çit", "d": "Kazık duvar ve köprü açılır; akıncılar çitleri de çok daha zor kırar."},
	{"k": "ekmek", "age": 1, "cost": 5, "name": "Ekmek", "d": "Öğütme taşı ve Fırın açılır: tahıl un, un ekmek olur. Ekmek lapaya göre bir buçuk kat doyurur (4 tahıl 6 yiyecek)."},
	{"k": "tutsu", "age": 1, "cost": 6, "req": "kurutma", "name": "Tütsüleme", "d": "Kurutma çardağı tütsühaneye yükseltilir: et ve balık dumanda iki kat hızlı, hiç eksilmeden kurur."},
	{"k": "sal", "age": 1, "cost": 8, "name": "Sal", "d": "Balıkçılar sallarla derin suya açılır: balık dörtte bir artar. İskelesi olan köyde kayık bağlanır."},
	{"k": "okucu", "age": 1, "cost": 10, "req": "yay", "name": "Ok ucu ustalığı", "d": "Atölyede mızrak, ok ve topuzlara çakmaktaşı uç takılır (kayalardan çıkar): vuruş +1, ömrü 1,5 kat. Avcılar %15 hızlı."},
	{"k": "bitki", "age": 1, "cost": 8, "req": "otlar", "name": "Bitki bilgisi", "d": "Hangi otun neye iyi geldiği bilinir: hastalıktan ölüm %35 azalır, her ot öbeğinden 2 yerine 3 ot toplanır."},
	{"k": "takvim", "age": 1, "cost": 12, "name": "Mevsim takvimi", "d": "Ay ve yıldızlarla ekim zamanı bilinir: ekin %10 hızlı büyür, hasat %10 fazla."},
	{"k": "age2", "age": 1, "cost": 4, "need": 3, "name": "Cilalı Taş Çağı", "d": "Yeni çağ: saban ve dokuma. Kabile çiftçi ve çoban olur: tarlalar tam verir, toplama ve av hız kaybeder.", "up": 2},
	{"k": "saban", "age": 2, "cost": 4, "name": "Saban", "d": "Tarlalar sürülür: hasat dörtte bir artar. Çoban ağıla bir bizon alıştırırsa saban öküzle çekilir, artış yarıyı geçer."},
	{"k": "dokuma", "age": 2, "cost": 4, "name": "Dokuma", "d": "Dokuma tezgâhı açılır: keten ve pamuk lifi kumaş olur, giysi kumaştan dikilir. Kumaş yoksa giysiye 2 yerine 1 deri yeter."},
	{"k": "deri_zirh", "age": 1, "cost": 3, "req": "deri", "name": "Deri zırh", "d": "Dikişçiler giysiden artan deriyle zırh diker. Zırhı giyen avcı ve bekçi yarı hasar alır."},
	{"k": "kislik", "age": 1, "cost": 4, "req": "deri", "name": "Kürk kışlık", "d": "Dikişçi soğuğa dayanıklı kışlık diker (2 yün ya da 3 deri): giyen sert kışta da üşümez, karda yavaşlamaz."},
	{"k": "kalkan", "age": 1, "cost": 4, "req": "deri", "name": "Deri kalkan", "d": "Atölyede ağaç çerçeveye deri gerilir (2 odun, 2 deri): mızraklı ve topuzlu savaşçılar %25 az yaralanır."},
	{"k": "yerlesik", "age": 2, "cost": 4, "name": "Yerleşik yaşam", "d": "Kulübeler uzun eve yükseltilebilir (5 kişilik)."},
	{"k": "ambar", "age": 2, "cost": 3, "name": "Ambar", "d": "Depolar ambara yükseltilebilir: her ambar 50 yiyeceği bozulmaktan korur."},
	{"k": "gubre", "age": 2, "cost": 3, "req": "evcil", "name": "Gübreleme", "d": "Ağıl yakınındaki tarlaların toprağı her gün güçlenir."},
	{"k": "bakir", "age": 2, "cost": 6, "need": 2, "cu": 6, "name": "Bakır Çağı", "d": "6 bakır cevheri ister (tüccardan ya da bakır damarından). Döküm ocağı açılır. Madencilik ve ticaret: taş kırma hızlanır, tüccar iki kat sık gelir.", "up": 3},
	{"k": "yuk", "age": 3, "cost": 4, "req": "evcil", "name": "Yük hayvanları", "d": "Ağılda hayvan varsa taşıyıcılar %30 hızlı yürür, yükleri yarı yarıya artar."},
	{"k": "bakir_silah", "age": 3, "cost": 4, "cu": 3, "name": "Bakır uçlar", "d": "3 bakır cevheri ister. Atölyede mızrak, ok ve topuzlara bakır uç takılır (1 bakır külçe): vuruş +1 daha, daha uzun ömürlü."},
	{"k": "bakir_zirh", "age": 3, "cost": 4, "cu": 3, "req": "deri_zirh", "name": "Bakır pullu zırh", "d": "3 bakır cevheri ister. Dikişçi zırha bakır pul diker (1 bakır külçe): giyen hasarın yalnızca üçte birini alır."},
	{"k": "ticaret", "age": 3, "cost": 5, "name": "Ticaret yolları", "d": "Pazar yeri açılır. Dost komşularla ticaret yolu (kervanlar) ve ittifak kurulur; Tunç Çağı'nda bütün komşularla bir yıl süren ittifak birlik zaferi getirir."},
	{"k": "tunc", "age": 3, "cost": 8, "need": 2, "cu": 6, "sn": 6, "name": "Tunç Çağı", "d": "6 bakır ve 6 kalay ister (kalay tüccarlardan, tüccar komşudan ve seferlerden gelir). Bakır kalayla eritilir: zanaatkârlar ve savaşçılar çağı; bütün işler %10 hızlı.", "up": 4},
	{"k": "tunc_alet", "age": 4, "cost": 5, "cu": 2, "sn": 2, "name": "Tunç aletler", "d": "2 bakır, 2 kalay ister. Aletler tunç olur: iş hızı artar, 25 gün dayanır."},
	{"k": "tunc_silah", "age": 4, "cost": 5, "cu": 2, "sn": 3, "name": "Tunç uçlar", "d": "2 bakır, 3 kalay ister. Atölyede mızrak, ok ve topuzların ucu tunç olur: vuruş +1 daha, en uzun ömürlü."},
	{"k": "tekerlek", "age": 4, "cost": 5, "name": "Tekerlek ve kağnı", "d": "Yük taşıyan köylüler %20 hızlı yürür."},
	{"k": "muhur", "age": 4, "cost": 5, "name": "Mühür ve işaretler", "d": "Her 5 günde +2 bilgi; tüccarlarla her takas bir kez fazla yapılır."},
]
# Her çağın yaşam biçimi: çağ değişince kabilenin yaşayışı da değişir
const ERA := [
	{"n": "Avcı-toplayıcılar", "d": "Toplama %25 hızlı, av %25 bol; tarlalar yabani tahıl, az verir."},
	{"n": "Yerleşmeye başlayanlar", "d": "Toplama %10 hızlı, av %25, balık üçte bir bol; tarlalar biraz daha iyi."},
	{"n": "Çiftçiler ve çobanlar", "d": "Tarlalar tam verir; ağıl ve saban köyü besler. Toplama ve avın ek bolluğu biter."},
	{"n": "Madenciler ve tüccarlar", "d": "Taş kırma üçte bir hızlı, tüccar iki kat sık gelir; tarlalar tam verir."},
	{"n": "Zanaatkârlar ve savaşçılar", "d": "Bütün işler %10 hızlı, taş kırma hızlı, tüccar sık gelir ve kalay getirir."},
]
const UPG := {
	"hut": {"name": "Uzun ev", "tech": "yerlesik", "cost": {"w": 30, "s": 15}, "work": 12.0, "d": "5 kişilik"},
	"store": {"name": "Ambar", "tech": "ambar", "cost": {"w": 25, "s": 20}, "work": 10.0, "d": "50 yiyeceği bozulmaktan korur"},
	"rack": {"name": "Tütsühane", "tech": "tutsu", "cost": {"w": 12, "s": 12}, "work": 8.0, "d": "iki kat hızlı kurutur, et eksilmez; 5 ete 1 yakacak"},
}
const TITLES := {"wood": "Usta Oduncu", "stone": "Taş Ustası", "gather": "Bilge Toplayıcı", "farm": "Usta Çiftçi", "hunt": "Usta Avcı",
	"fish": "Usta Balıkçı", "pottery": "Usta Çömlekçi", "build": "Usta Yapıcı", "craft": "Usta Zanaatkâr", "heal": "Bilge Şifacı", "herd": "Usta Çoban"}
## Gelenekler: orta oyunda biriken bilgi ve odun/taşı harcatan, kademeli (en çok 5) kalıcı gelişimler.
## Kademe bedeli: bilgi 4 + 3×kademe, kaynak 40×(kademe+1). Çağ sınırı: en çok çağ+2 (Orta Taş'ta 3). Orta Taş'tan açılır.
const TRAD := {
	"top": {"n": "Toplayıcılık", "d": "toplama %%%d hızlı", "r": "w"},
	"av": {"n": "Avcılık", "d": "av ve balık %%%d hızlı", "r": "w"},
	"tar": {"n": "Tarım", "d": "ekim ve hasat %%%d hızlı", "r": "s"},
	"yapi": {"n": "Yapı ustalığı", "d": "inşaat, odun ve taş %%%d hızlı", "r": "s"},
	"sifa": {"n": "Şifa bilgisi", "d": "hastalanma %%%d az", "r": "w"},
	"ocak": {"n": "Ocak geleneği", "d": "kış yakacağı ve bozulma %%%d az", "r": "s"},
}
const TRAD_K := {"gather": "top", "hunt": "av", "fish": "av", "farm": "tar", "build": "yapi", "wood": "yapi", "stone": "yapi"}
var sonuk_d := -1   # yakacak bittiği için ocağın söndüğü gün
var otlar := []  # haritadaki şifalı ot öbekleri [{i, j, k tür, r yeniden biteceği gün}] (sifa.gd; kayda girer)
var trad := {}   # gelenek → kademe (kayda girer)
var arayis := Ara.bos()   # bilgiyle açılan küçük yollar (arayis.gd; kayda girer)
var istek := Ist.bos()    # köylülerin bekleyen istekleri (istek.gd; kayda girer)
## Töreler: geri alınamaz kabile kuralları, çiftler halinde (biri seçilince öbürü kapanır). Her biri bir şey kazandırır, bir şey kaybettirir.
## gs(TORE_GAP) günde bir yeni töre konabilir; en çok 2 + çağ töre. gs(15). günden açılır.
const TORE := {
	"avpayi": {"n": "Av payı", "k": "Av ve balık %15 hızlı; ötekiler biraz küskün", "d": "Avcı en büyük payı alır: av ve balık %15 hızlı, yönetici bir avcı fazla tutar; avcı olmayanlar biraz küskün.", "x": "ortak"},
	"ortak": {"n": "Ortak kazan", "k": "Zor günde stres yarıya iner; av %8 yavaş", "d": "Her lokma eşit bölünür: zor günlerde stres yarı yarıya az birikir; av ve balık %8 yavaş.", "x": "avpayi"},
	"saygi": {"n": "Yaşlıya saygı", "k": "Yaşlılar uzun yaşar ve öğretir, ağır çalışır", "d": "Yaşlılar korunur: yaşlılıktan ölüm %25 az, ustalar her gün öğretir; yaşlılar daha yavaş çalışır.", "x": "herkes"},
	"herkes": {"n": "Herkes çalışır", "k": "Yaşlılar gençler kadar çalışır, ömürleri kısalır", "d": "Yaşlılar da gençler kadar hızlı çalışır; yaşlılıktan ölüm %20 çok.", "x": "saygi"},
	"gom": {"n": "Toprağa ver", "k": "Gömü kültür ve huzur getirir; mezarlık ister", "d": "Her gömü daha çok kültür ve huzur getirir; gömülmeyen ölü daha çok üzer.", "x": "yak"},
	"yak": {"n": "Ölüleri yak", "k": "Mezarlık gerekmez, hastalık yok; kültür gelmez", "d": "Ölü yerinde yakılır (8 yakacak): mezarlık gerekmez (çağ şartında da), hastalık yaymaz; kültür gelmez.", "x": "gom"},
	"acik": {"n": "Kapımız açık", "k": "Göçmen sık gelir; hasta gelme olasılığı iki kat", "d": "Göçmenler daha sık ve kalabalık gelir; aralarında hasta olma olasılığı iki kat.", "x": "kapali"},
	"kapali": {"n": "Kapalı ocak", "k": "Göçmen gelmez; hastalık %30 az, bebek daha sık", "d": "Göçmen gelmez (göçmen kartı ve büyük göç de); hastalanma %30 az, bebekler daha sık doğar.", "x": "acik"},
	"sofra": {"n": "Paylaşılan sofra", "k": "Stres %40 az birikir; yiyecek %5 çok gider", "d": "Bol yenir: yiyecek tüketimi %5 çok, stres %40 az birikir.", "x": "kanaat"},
	"kanaat": {"n": "Kanaat", "k": "Yiyecek %10 az gider; keyif düşer", "d": "Az yenir: yiyecek tüketimi %10 az, keyifler düşük.", "x": "sofra"},
	"savas": {"n": "Savaşçı töresi", "k": "Vuruşlar +1 güçlü; komşular bizden soğur", "d": "Vuruşlar +1 güçlü; komşular bizden çekinir, ilişkiler 10 düşük kalır.", "x": "baris"},
	"baris": {"n": "Barış töresi", "k": "Komşular dost, akın seyrek; vuruşlar −1", "d": "Komşularla ilişkiler 20 yüksek kalır; akınlar seyrek (×1,5 aralık) ve 1 kişi küçük; komşulara saldırılamaz, vuruş −1.", "x": "savas"},
}
const TORE_GAP := 20   # gs() ile
var tore := {}   # töre → konduğu gün (kayda girer)
var tore_next := gs(15)
var yuk_k := 1.0   # yüklenen kaydın günü şimdikinden kaç kat kısaydı (yalnız yüklerken)
var tak_k := 1.0   # o kayıttan beri takvim kaç kat yavaşladı: mallar çoğalır, ileri tarihler yaklaşır
## Reis ve soy: kabilenin bir reisi var; ölünce kart açılır, oyuncu ardılı seçer.
var chief := -1      # reisin köylü kimliği (kayda girer)
var chiefs := []     # soy: [{n, sx, d0, d1, sk, tr, why}] (kayda girer)
var succ := false    # ardıl seçimi bekliyor

func trad_lv(k: String) -> int:
	return int(trad.get(k, 0))

func trad_max() -> int:
	return mini(5, age + 2 + (1 if age == 1 else 0))   # Orta Taş uzun: 4 kademe

func trad_cost(k: String) -> Array:
	var l := trad_lv(k)
	return [4 + 3 * l, TRAD[k].r, 40 * (l + 1)]

func trad_why(k: String) -> String:
	if age < 1:
		return "Orta Taş Çağı'nda açılır"
	if trad_lv(k) >= 5:
		return "en üst kademe"
	if trad_lv(k) >= trad_max():
		return "sonraki kademe sonraki çağda"
	var c := trad_cost(k)
	if kp < c[0]:
		return "%d bilgi gerek" % c[0]
	if int(st.get(c[1], 0)) < c[2]:
		return "%d %s gerek" % [c[2], "odun" if c[1] == "w" else "taş"]
	return ""

func trad_up(k: String) -> bool:
	if trad_why(k) != "":
		return false
	var c := trad_cost(k)
	kp -= c[0]
	st[c[1]] -= c[2]
	trad[k] = trad_lv(k) + 1
	toast.emit("Gelenek güçlendi: %s %d. kademe (%s)." % [TRAD[k].n, trad[k], TRAD[k].d % trad_pct(k)], false)
	cult += 3.0
	return true

## geleneğin şimdiki etkisi yüzde olarak
func trad_pct(k: String) -> int:
	return trad_lv(k) * (10 if k == "sifa" or k == "ocak" else 8)

const RITUALS := {
	"yagmur": {"n": "Yağmur duası", "f": 10, "d": "Kuraklığı bitirir, yağmur getirir."},
	"av": {"n": "Av büyüsü", "f": 8, "d": "2 gün avcılar %30 hızlı."},
	"sifa": {"n": "Şifa töreni", "f": 8, "d": "Bir hastayı iyileştirir, 2 gün hastalık azalır."},
	"ata": {"n": "Atalara saygı", "f": 12, "d": "Kabile mutlu olur, bilgi ve kültür gelir."},
	# geç oyun: biriken odun, taş ve bilgiyi kültüre çevirir
	"solen": {"n": "Şölen", "f": 40, "w": 40, "age": 1, "d": "Kabile toplanır: +20 kültür, mutluluk, komşularla ilişki +5."},
	"masal": {"n": "Masallar", "f": 0, "kp": 8, "age": 1, "d": "Yaşlılar bildiklerini anlatır: her bilgi 5 kültür olur (8 bilgiyle +40). Cilalı Taş Çağı'ndan sonra 2 günde bir yapılabilir ve biriken bilginin üçte birini (en çok 40) birden anlatır."},
	"tas": {"n": "Taş töreni", "f": 10, "w": 40, "s": 120, "age": 2, "d": "Büyük taşlar dikilir: +40 kültür, +1 bilgi."},
}

## ritüelin bedeli: "12 yiyecek" ya da "40 yiyecek, 40 odun"
static func rit_cost(k: String) -> String:
	var r: Dictionary = RITUALS[k]
	var out := []
	for x in [["f", "yiyecek"], ["w", "odun"], ["s", "taş"], ["kp", "bilgi"]]:
		if int(r.get(x[0], 0)) > 0:
			out.append("%d %s" % [int(r[x[0]]), x[1]])
	return ", ".join(out)
const FAITHS := {
	"ayi": {"n": "Ayı Ruhu", "d": "avcılar güçlü ve hızlı, tarım biraz zayıf"},
	"toprak": {"n": "Toprak Ana", "d": "hasat bol, doğumlar sık, av biraz zayıf"},
	"kartal": {"n": "Kartal Ruhu", "d": "bekçiler uzağı vurur, yapılar hızlı biter, kışlar daha soğuk"},
}
const CULT_WIN := 30000   # Tunç Çağı'nda (20000 iken bütün zaferler çağa varınca 6 günde bitiyordu)
const BIRLIK_GUN := 20    # bütün komşular bu kadar gün (bir yıl) müttefik kalınca birlik zaferi
const MAPS := {
	"vadi": {"n": "Ilıman vadi", "d": "Dengeli: orman, kaya, dere.", "w": 0.34, "tt": 0.56, "tp": 0.6, "rt": 0.66, "rp": 0.2, "ts": 0.025, "bm": 1.0},
	"kiyi": {"n": "Göl kıyısı", "d": "Bol su ve balık; kara daha dar.", "w": 0.41, "tt": 0.56, "tp": 0.6, "rt": 0.66, "rp": 0.2, "ts": 0.025, "bm": 1.0},
	"dag": {"n": "Dağlık", "d": "Bol taş; ağaç ve su az.", "w": 0.29, "tt": 0.6, "tp": 0.45, "rt": 0.58, "rp": 0.35, "ts": 0.02, "bm": 0.9},
	"orman": {"n": "Sık orman", "d": "Bol odun ve meyve; taş az.", "w": 0.33, "tt": 0.47, "tp": 0.75, "rt": 0.7, "rp": 0.12, "ts": 0.05, "bm": 1.4},
	"tundra": {"n": "Soğuk bozkır", "d": "Az ağaç ve meyve; kışlar sert.", "w": 0.33, "tt": 0.6, "tp": 0.3, "rt": 0.64, "rp": 0.22, "ts": 0.01, "bm": 0.5},
}
const SPECS := {
	"cave": {"n": "Mağara", "d": "Kayaya oyulmuş derin bir mağara. Duvarlarına resim yapılırsa her gün kültür verir."},
	"ruin": {"n": "Eski kalıntı", "d": "Çok eski bir yerleşimin yıkık taşları. Bulunduğunda bilgi verdi."},
	"ochre": {"n": "Okra ocağı", "d": "Kırmızı boya toprağı: her gün biraz kültür, şenlikler daha görkemli."},
	"salt": {"n": "Tuz kaynağı", "d": "Taşçı gidip tuz toplar. Depoda tuz varken yiyecek yarı yarıya az bozulur."},
	"obsidian": {"n": "Obsidyen yatağı", "d": "Kara cam taşı: Orta Taş Çağı'ndan sonra taşçı gidip kazar, her seferde 5 çakmaktaşı getirir."},
	"copper": {"n": "Bakır damarı", "d": "Yeşil damarlı kayalar: Cilalı Taş Çağı'ndan sonra taşçı gidip kazar, her seferde 2 cevher getirir."},
}
const FRIEND := 50
const PRIOK := ["build", "water", "food", "wood", "stone"]
const PRION := {"build": "İnşaat", "water": "Su taşıma", "food": "Yiyecek toplama", "wood": "Odun kesme", "stone": "Taş kırma"}
const PRIOW := ["Az", "Normal", "Yüksek"]
const PM := [0.15, 1.0, 3.0]
const RIVAL := -40
const TRAITS := {
	"cesur": {"n": "Cesur", "d": "savaşta az yaralanır, yaralanınca kaçmaz"},
	"caliskan": {"n": "Çalışkan", "d": "işleri %15 hızlı"},
	"tembel": {"n": "Tembel", "d": "işleri %15 yavaş ama keyfi yerinde"},
	"neseli": {"n": "Neşeli", "d": "hep biraz daha mutlu"},
	"huysuz": {"n": "Huysuz", "d": "zor memnun olur"},
	"dayanikli": {"n": "Dayanıklı", "d": "hastalığa dirençli"},
	"sifali": {"n": "Şifalı eller", "d": "hastaları hızlı iyileştirir"},
}
const DAILY := [
	["pop", 15, "Nüfusu 15'e çıkar"],
	["age", 1, "Orta Taş Çağı'na ulaş"],
	["food", 200, "200 yiyecek biriktir"],
	["big", 3, "3 büyük av yap"],
	["huts", 6, "6 kulübe kur"],
	["tech", 5, "5 buluş yap"],
]
const PERKS := [
	{"k": "erzak", "name": "Bol erzak", "d": "+40 yiyecek, +30 odun", "cost": 4},
	{"k": "kalabalik", "name": "Kalabalık", "d": "+2 köylü", "cost": 6},
	{"k": "bilge", "name": "Bilge", "d": "+4 bilgi", "cost": 5},
	{"k": "usta", "name": "Usta eller", "d": "Kemik aletler ve 4 alet hazır", "cost": 5},
]
const AGES := ["Eski Taş Çağı", "Orta Taş Çağı", "Cilalı Taş Çağı", "Bakır Çağı", "Tunç Çağı"]
const TOOLN := ["Ahşap", "Kemik", "Çakmaktaşı", "Tunç"]
const WILDP := {
	"boar": {"hp": 3, "dmg": 15, "meat": 10, "bonus": 0, "h": 1, "b": 1, "sp": 1.1, "name": "yaban domuzu"},
	"mammoth": {"hp": 14, "dmg": 16, "meat": 20, "bonus": 25, "h": 3, "b": 6, "sp": 0.55, "name": "mamut"},
	"rhino": {"hp": 8, "dmg": 15, "meat": 15, "bonus": 8, "h": 2, "b": 3, "sp": 0.7, "name": "yünlü gergedan"},
	"goat": {"hp": 2, "sp": 0.8, "name": "keçi"},
	"sheep": {"hp": 2, "sp": 0.75, "name": "koyun"},
	# Buz Çağı otlayanları (ren geyiği ve dev geyik Cilalı Taş'ta mamutlarla birlikte çekilir)
	"ox": {"hp": 7, "sp": 0.6, "name": "öküz"},   # yalnız ağılda (agil.gd)
	"horse": {"hp": 4, "dmg": 8, "meat": 12, "bonus": 0, "h": 1, "b": 1, "sp": 1.25, "name": "yaban atı", "fl": true},
	"bison": {"hp": 7, "dmg": 14, "meat": 16, "bonus": 6, "h": 2, "b": 2, "sp": 0.7, "name": "bozkır bizonu"},
	"rein": {"hp": 3, "dmg": 6, "meat": 10, "bonus": 0, "h": 1, "b": 1, "sp": 1.0, "name": "ren geyiği", "fl": true, "ice": true},
	"mega": {"hp": 6, "dmg": 12, "meat": 14, "bonus": 4, "h": 2, "b": 3, "sp": 0.9, "name": "dev geyik", "ice": true},
	# küçükler: az et, deri; ürkek
	"hare": {"hp": 1, "dmg": 0, "meat": 3, "bonus": 0, "h": 0, "b": 0, "sp": 1.3, "name": "tavşan", "fl": true, "sm": true},
	"fox": {"hp": 1, "dmg": 0, "meat": 2, "bonus": 0, "h": 1, "b": 0, "sp": 1.2, "name": "tilki", "fl": true, "sm": true},
	"ibex": {"hp": 2, "dmg": 4, "meat": 6, "bonus": 0, "h": 1, "b": 1, "sp": 1.0, "name": "dağ keçisi", "fl": true, "sm": true},
	"beaver": {"hp": 1, "dmg": 0, "meat": 3, "bonus": 0, "h": 1, "b": 0, "sp": 0.6, "name": "kunduz", "sm": true},
}
## sürü hâlinde gezenler ve sürünün yayılma yarıçapı (kare)
const HERD_R := {"mammoth": 3.0, "rhino": 2.5, "horse": 3.2, "bison": 3.0, "rein": 3.0, "mega": 2.6, "ibex": 2.4, "goat": 2.4, "sheep": 2.4, "boar": 2.2}
var wherds: Array = []   # {x, y, tm, t}: sürü merkezi; kayda girmez, yüklenince yakınlığa göre yeniden kurulur

## ekranda yataya yakın rastgele bir kayma (kare biriminde): hayvan resimleri yandan çizildiği için
## hayvanlar çoğunlukla sağa-sola yürür, yukarı-aşağı yürüyünce havada kayıyor gibi görünür
func side_off(R: float, rf := Callable()) -> Vector2:
	var u: float = (randf() if rf.is_null() else float(rf.call())) * 2.0 - 1.0
	var v: float = (randf() if rf.is_null() else float(rf.call())) * 2.0 - 1.0
	return Vector2(1, -1) * u * R * 0.62 + Vector2(1, 1) * v * R * 0.2

## yaban hayvanının evinin çevresinde dolaştığı yarıçap
const WROAM := {"beaver": 1.6, "ibex": 4.0, "hare": 6.0, "fox": 7.0, "horse": 7.0, "bison": 6.0}
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var seed := 1
var t := 0.0
var day := 0
var st := {}
var want := {}
const HIZLI := 3                   # olağan akış: gün 90 saniye sürer; 1× (gün 4,5 dakika) iş yaparken ve bakarken
var speed := HIZLI                 # oyuncunun seçtiği hız: 0 durur, 1, 3 (kendiliğinden yavaşlama main.gd'de)
var an_k := 1.0                    # hızlı akışta iş devinimi (balta, çapa, halay) bu katla yavaşlar (pervaneye dönmesin)
var akis := 1.0                    # oyunun şimdiki akışı (1× ya da 3×; main._hiz_tick): bacaklar gerçekte gidilen hıza uyar
var eg_t := 0.0                    # eğlence saati (an_k ile akar): hızlı akışta halay koşuya dönmesin
var name_idx := 0
var ad_k := {}   # bu köyde kullanılmış adlar: aynı ad tekrar etmesin (kayda girer)
var over := false
var first := {}
var food_today := {}
var food_yest := {}
var res: Array = []
var bld: Array = []
var vil: Array = []
var tiles: Array = []
var res_at: Array = []
var bld_at: Array = []
var shore: Array = []
var delik := {}   # buzda açılan delikler (buz.gd)
var balik := {}   # suların eksilen balığı: su -> 0–1 (balik.gd; kayda girer)
var balik_su := {}   # suların büyüklüğü (önbellek)
var yemis: Array = []   # fındık çalıları ve mantarlar (yemis.gd; kayda girer)
var anma := Anma.bos()   # mezar ziyaretleri ve çiçekler (anma.gd; kayda girer)
var wd := PackedFloat32Array()
var deer: Array = []
var herds: Array = []
var wolves: Array = []
var weather = null      # {"k": "rain"|"drought"|"harsh", "until": gün}
var wolf_roll := -1
var kp := 0
var tech := {}
var age := 0
var cag_sinir := 99               # deneme sürümünde bu çağa geçilmez (satin.sinir(); kayda girmez)
var age_free := false              # testler için: çağ atlarken köy şartı aranmaz
var tool_tier := 0
var tq := 0.0                      # eldeki aletlerin ortalama niteliği (0–3): malzeme neyse o (kemik 1, çakmaktaşı 2, tunç 3)
var yig: Array = []                # yerdeki yığınlar (yigin.gd)
var ormk := {}                     # ormancı alanı: kare -> kulübe (orman.gd)
var agil_gun := -1                 # ağıla kurt girdiği son gün
var kopek_ac := false              # köpekler bugün yemedi: dövüşmez
var wild: Array = []
var bears: Array = []
var raiders: Array = []
var dogs: Array = []
var raid_at := -1
var raid_base := {}   # akın başındaki stok: bir akın en çok %35 yağmalar (kayda girmez)
var raid_on := 0
var raid_killed := 0
var raid_stole := false
var raid_src := -1
var warned := {}
var first_b := {}
var wear := PackedFloat32Array()   # köylülerin çiğnediği kareler: zamanla patikaya döner
var elog: Array = []                # olay günlüğü: {d, m, w, at}
var auto := {}
var auto_add := {}
var auto_t := 0.0
var at_hint = null                 # bir sonraki bildirimin haritadaki yeri
var diff := 1                      # 0 huzurlu, 1 normal, 2 zor
var goals_done: Array = []
var goal_t := 0.0
var story: Array = []             # sıradaki hikâye adımları: {id, at, d}
var sinav := Sinav.bos()           # yaklaşan sınav (sinav.gd): {next, k, at, n, tam, son}
var great := {}                   # büyük olaylar: {next, n, plan, on, last}
var tribes: Array = []            # komşu kabileler (yalnız büyük haritada): {id, n, i, j, pop, att, rel, found, cd, col}
var mgr := {"on": false, "f": "denge"}   # kendi kendine yönetim: işleri köy dağıtır, oyuncu odak seçer
var mgr_t := 0.0
var saga := Saga.bos()            # hikâye zinciri (saga.gd)
var imece := Ime.bos()            # tapınak, kervan, yavru köy (imece.gd)
var engel := {}                   # yapı olmadığı hâlde yürünmeyen kareler (tapınağın içi): {j*N+i: true}
var marks: Array = []             # hikâyelerin haritadaki kalıcı izleri: {i, j, hk}
var quests: Array = []             # değişen hedefler: {t, n, name, rw, ...}
var qc := {}                       # hedef sayaçları: av, balık, hasat, evcil, ritüel
var tut := -1                      # öğretici adımı; -1 kapalı
var last_death := -99
var event = null:                  # bekleyen seçimli olay
	set(x):
		# kurulamayan kart ({}) olay sayılmaz: yoksa simülasyon durur ve pencere açılamaz
		event = null if (x is Dictionary and (x.is_empty() or not x.has("o"))) else x
var last_event := 0
# rastgele kart sıklığı: iki kart arasında en az gs(EV_GAP) gün, sonra her gün gp(EV_P) olasılıkla (ortalama ~4,5 gün).
# Şenlik, hikâye devamı, büyük olay ve komşu tanışması da last_event'i ileri alır: kartlar art arda gelmez.
const EV_GAP := 6
const EV_P := 0.3
var moods: Array = []              # geçici mutluluk: {n, until}
var trader = null
var caravans := []
var trw = null                     # yürüyen tüccar kafilesi (görüntü; kayda girmez): x, y, path, face, an, tr (iz), d (yol), out, k (kurulma 0–1)
var fx := []   # görsel geri bildirim: {k: "pop"/"built", x, y, ...}; world_view çizer ve siler (kayda girmez)
var age_new := -1   # yeni çağa geçildi: arayüz tören penceresi açar (kayda girmez)   # yoldaki kervanlar (yalnız görsel, kayda girmez)
var trader_next := gs(12)
var arrows: Array = []
var gear: Array = []              # yedek silah ve kalkanlar (donanim.gd)
var gear_t := 0.0
var tw := 0.0                     # iş aletlerinin birikmiş eskimesi (1 olunca bir alet kırılır)
const TOOL_OM := [15.0 / GU, 20.0 / GU, 30.0 / GU, 50.0 / GU]   # aletin ömrü (gün): ahşap, kemik, çakmaktaşı, tunç
var scen := ""                     # senaryo; "" serbest oyun
var won := false
var stats := {}
var lost := false                  # koşu/günlük: süre doldu
var ad := ""                       # köyün adı (oyuncu değiştirebilir)
var oyku: Array = []               # köyün öyküsü (oyku.gd)
var oyku_o := 0                    # son yılbaşındaki ölü sayısı
var kapi_n := 0                    # bitmiş duvar kapısı sayısı (kapi.gd)
var hap_ham := 0.0                 # keyfin tavansız hedefi, köy ortalaması (denge ölçümü; kayda girmez)
var alis := -1.0                   # köyün alıştığı keyif (keyif.gd)
var cesit := 0                     # dünkü yiyecek çeşidi
var sel := {}                      # bahar taşkını (sel.gd)
var sel_k := {}                    # su altındaki kareler (hızlı arama; kayda girmez)
var sel_ver := 0
var dugun := {}                    # bu akşamki düğün (dugun.gd)
var kardan := []                   # çocukların kardan adamları (kisoyun.gd)
var ezgi := {}                     # ocak başında çalanlar (ezgi.gd; kayda girmez)
var gok := {}                      # görülen gökyüzü olayları (gok.gd)
var hist: Array = []               # istatistik: her gün [gün, nüfus, yiyecek, odun, taş]
var seed_override := 0
var daily_key := ""
var daily_g := 0
var pack := false
var vid_next := 1                  # köylü kimliği (isimler tekrar edebilir)
var soc_t := 0.0
var bodies: Array = []             # gömülmeyi bekleyen ölüler: {x, y, name, d, cl}
var fest_day := -1                 # şenlik günü
var rit_q := ""                    # şamanın yapacağı ritüel
var rit_kp := 8                    # sıradaki masal için ödenen bilgi (kültür bununla)
var prep := {}                     # hedef çağ → çağ hazırlığıyla sayılan kış (kayda girer)
var prep_cd := -1                  # sonraki çağ hazırlığı günü
var epic := {}                     # zaferden sonra destan: {on, done, san, r0, ac, ac_day} (kayda girer)
var rit_cd := {}                   # ritüel -> yeniden yapılabileceği gün
var buffs := {}                    # geçici etkiler: {"av": gün, "sifa": gün}
var faith := ""                    # kabile inancı
var faith_ask := false
var cult := 0.0                    # kültür puanı
var hunt_p := 0.0                  # av baskısı: çok avlanınca hayvanlar azalır
var burning: Array = []            # yanan ağaçlar
var bburn: Array = []              # yanan binalar
var fire_t := 0.0
var camp_ruin = null               # dağıtılan kampın yıkıntısı (görsel)
var camp = null                    # akıncı kampı: {x, y, atk, sp}
var campers: Array = []            # kamp savunucuları
var alarm := false                 # silah başı: herkes savaşır
var horde_at := -1                 # büyük akın günü
var horde_on := false
var war_t := 0.0
var seen := PackedByteArray()      # sis: keşfedilen kareler
var fog_new: Array = []            # yeni açılan kareler (çizim için)
var fog_ver := 0
var fog_t := 0.0
var prio := {"build": 1, "water": 1, "food": 1, "wood": 1, "stone": 1}   # boştakilerin iş önceliği
var zones: Array = []              # {k: nocut|gather, i0, j0, i1, j1}
var zmask := PackedByteArray()     # 1: kesme yasağı, 2: toplama alanı
var has_gz := false
var fog_full := true
var res_k := {}                    # kaynaklar türe göre (arama hızlı olsun)
var _pri_l: Array = []
var _pri_t := -1.0
var gv := 1                        # harita sürümü: 1 eski (göller), 2 akarsu + tepeler, 3 kıvrımlı akarsu
var rflow := Vector2(0.894, 0.447) # akarsuyun ekrandaki akış yönü (su gölgelendiricisi için; kayda girmez)
var snow := 0.0                    # kar örtüsü (görsel)
var wet := 0.0                     # su birikintileri (görsel)               # sis dokusu baştan kurulsun
var specs: Array = []              # özel yerler
var spec_at := {}
var mtype := "vadi"                # harita türü
var exped = null                   # keşif seferi: {m, ret, hunt}
var water_src := {}                # bugün depoya gelen su: {"river": n, "well": n}
const SCEN := {
	"": {"name": "Serbest oyun", "d": "Kendi hızında kur. Taş anıtı dikersen, Tunç Çağı'nda 30 000 kültür biriktirirsen ya da bütün komşularla ittifakı bir yıl korursan kazanırsın.", "need": 0},
	"vadi": {"name": "Barışçıl vadi", "d": "Sakin oyun: akın ve ayı yok, kurt seyrek. Dilediğin gibi kur. Hedef: nüfusu 30'a çıkar.", "need": 0},
	"kuzey": {"name": "Sert kuzey", "d": "Her kış sert, başlangıç kıt. Hedef: 2 yıl boyunca en az 8 kişiyle ayakta kal.", "need": 5},
	"mamut": {"name": "Mamut göçü", "d": "Büyük sürüler geçiyor. Hedef: 12 büyük av (mamut, bizon, domuz gibi).", "need": 10},
	"surgun": {"name": "Sürgün", "d": "3 kişi, kulübesiz başlarsın; akınlar erken gelir. Hedef: 3 akını püskürt.", "need": 15},
	"gunluk": {"name": "Günlük meydan okuma", "d": "Bugün herkese aynı harita ve aynı hedef; her gün değişir. Hedef: günün hedefini 20 günde tamamla.", "need": 3, "mode": true},
	"kosu": {"name": "Çağ koşusu", "d": "20 gün içinde Cilalı Taş Çağı'na ulaş. Kazandıkça miras puanı birikir, sonraki koşularda avantaj alırsın.", "need": 8, "mode": true},
}
const RESN := {"t": "alet", "bl": "bal", "fi": "fındık", "w": "odun", "s": "taş", "f": "yiyecek", "h": "deri", "b": "kemik", "fl": "çakmaktaşı", "c": "giysi", "cu": "bakır cevheri", "sn": "kalay", "p": "çömlek", "kp": "bilgi", "wa": "su",
	"to_arpa": "arpa tohumu", "to_bugday": "buğday tohumu", "to_mercimek": "mercimek tohumu", "to_cavdar": "çavdar tohumu", "to_keten": "keten tohumu", "to_pamuk": "pamuk tohumu", "li": "lif", "yu": "yün", "kc": "kışlık", "yk": "yakacak", "ot": "şifalı ot", "ta": "tahıl", "un": "un", "hd": "ham deri", "et": "çiğ et", "ke": "kuru et", "ok": "ok", "sm": "saman", "tz": "tuz", "km": "kumaş", "bk": "bakır külçe", "tn": "tunç külçe", "ab": "bakır pullu zırh"}
const OFFERS := [["f", 30, "kp", 2], ["w", 25, "s", 12], ["h", 8, "f", 20], ["f", 20, "h", 6], ["s", 15, "fl", 5], ["c", 3, "cu", 2], ["f", 25, "cu", 2], ["b", 15, "kp", 2], ["h", 10, "cu", 3], ["w", 30, "p", 4], ["s", 20, "cu", 2], ["f", 15, "b", 8], ["f", 25, "sn", 2], ["h", 10, "sn", 3], ["s", 25, "sn", 2],
	["li", 12, "cu", 2], ["yu", 8, "f", 25], ["w", 25, "yu", 6], ["kc", 2, "cu", 3], ["s", 15, "ot", 8]]
const ACH := [
	{"k": "kis1", "name": "İlk kış", "d": "İlk kışı atlat"},
	{"k": "akin", "name": "Savunmacı", "d": "Bir akını püskürt"},
	{"k": "akin5", "name": "Kale gibi", "d": "5 akını püskürt"},
	{"k": "mamut", "name": "Mamut avcısı", "d": "Bir mamut avla"},
	{"k": "ayi", "name": "Ayı avcısı", "d": "Bir mağara ayısını öldür"},
	{"k": "zirh", "name": "Zırhlı bölük", "d": "3 zırh biriktir"},
	{"k": "uzunev", "name": "Yerleşik köy", "d": "3 uzun ev"},
	{"k": "kosu", "name": "Çağ koşucusu", "d": "Bir çağ koşusunu kazan"},
	{"k": "gunluk", "name": "Günün kabilesi", "d": "Bir günlük meydan okumayı tamamla"},
	{"k": "nufus", "name": "Kalabalık kabile", "d": "Nüfusu 30'a çıkar"},
	{"k": "bakir", "name": "Bakırın sesi", "d": "Bakır Çağı'na ulaş"},
	{"k": "tunc", "name": "Tunç ustası", "d": "Tunç Çağı'na ulaş"},
	{"k": "buyuk", "name": "Fırtınalara dayanan", "d": "5 büyük olay atlat"},
	{"k": "sinav", "name": "Her yıla hazır", "d": "5 zor günü eksiksiz hazırlıkla atlat"},
	{"k": "soy", "name": "Yedi kuşak", "d": "7 reis gör"},
	{"k": "ilham", "name": "İlham perisi", "d": "25 ilham anı"},
	{"k": "hayal", "name": "Hayaller gerçek olur", "d": "25 köylünün hayali gerçekleşsin"},
	{"k": "tore4", "name": "Töre ehli", "d": "4 töre koy"},
	{"k": "istek", "name": "Kulağı açık", "d": "20 köylünün isteğini karşıla"},
	{"k": "tapinak", "name": "Yıldızların altında", "d": "Ata tapınağını bitir"},
	{"k": "yavru", "name": "Yeni ocaklar", "d": "Bir yavru köyü Köy düzeyine büyüt"},
	{"k": "kervan", "name": "Uzun yol", "d": "10 kervan döndür"},
	{"k": "arayis", "name": "Meraklı eller", "d": "10 arayış bitir"},
	{"k": "anit", "name": "Miras", "d": "Taş anıtı tamamla"},
	{"k": "hikaye", "name": "Anlatacak bir şey", "d": "Bir hikâye zincirini tamamla"},
	{"k": "hikaye4", "name": "Destan kuşağı", "d": "Bir oyunda 4 hikâye zinciri tamamla"},
	{"k": "tuccar", "name": "Tüccar dostu", "d": "10 takas yap"},
	{"k": "gocmen", "name": "Kapımız açık", "d": "10 göçmen kabul et"},
	{"k": "zor", "name": "Zorlu yıllar", "d": "Zor'da 2 yıl ayakta kal"},
	{"k": "kayipsiz", "name": "Kayıpsız", "d": "2 yıl hiç ölüm olmadan geçir"},
	{"k": "hedef", "name": "Hedef avcısı", "d": "Tüm hedefleri tamamla"},
	{"k": "senaryo", "name": "Senaryo ustası", "d": "Bir senaryoyu kazan"},
	{"k": "hepsi", "name": "Efsane", "d": "Tüm senaryoları kazan"},
]
const DIFFN := ["Huzurlu", "Normal", "Zor"]
const DIFFD := ["Akın ve ayı yok, kurtlar seyrek, hastalık az. Rahat kurmak için.", "Dengeli: tehlikeler köy büyüdükçe artar.", "Akınlar erken ve kalabalık, kurtlar ve hastalık daha sık. İlk yıldan sonra köy daha çok yer ve yakar, daha yavaş büyür."]
const GOALS := [
	{"k": "hut2", "age": 0, "name": "İkinci kulübeyi kur"},
	{"k": "odunluk", "age": 0, "name": "Odunluk kur (düz odun yanmaz)"},
	{"k": "field", "age": 0, "name": "Bir tarla aç"},
	{"k": "store", "age": 0, "name": "Depo kur"},
	{"k": "well", "age": 0, "name": "Kuyu kaz"},
	{"k": "lodge", "age": 0, "name": "Av kulübesi kur"},
	{"k": "pop8", "age": 0, "name": "Nüfusu 8'e çıkar"},
	{"k": "tech1", "age": 0, "name": "İlk buluşu öğren"},
	{"k": "winter", "age": 0, "name": "İlk kışı atlat"},
	{"k": "pots", "age": 1, "name": "10 çömlek biriktir"},
	{"k": "workshop", "age": 1, "name": "Alet atölyesi kur"},
	{"k": "cloth", "age": 1, "name": "Herkese giysi yap"},
	{"k": "tame", "age": 1, "name": "2 hayvan evcilleştir"},
	{"k": "raid", "age": 1, "name": "Bir akını püskürt"},
	{"k": "pop15", "age": 1, "name": "Nüfusu 15'e çıkar"},
	{"k": "totem", "age": 2, "name": "Totem dik"},
	{"k": "food300", "age": 2, "name": "300 yiyecek biriktir"},
	{"k": "pop22", "age": 2, "name": "Nüfusu 22'ye çıkar"},
	{"k": "copper", "age": 2, "name": "Bakır Çağı'na ulaş"},
	{"k": "years5", "age": 3, "name": "3 yıl ayakta kal"},
	{"k": "pop30", "age": 3, "name": "Nüfusu 30'a çıkar"},
	{"k": "bronze", "age": 3, "name": "Tunç Çağı'na ulaş"},
	{"k": "pop40", "age": 4, "name": "Nüfusu 40'a çıkar"},
	{"k": "tunc_silah", "age": 4, "name": "Tunç uçları öğren"},
]

func _init() -> void:
	toast.connect(_on_toast)

func _on_toast(msg: String, warn: bool) -> void:
	elog.append({"d": day, "m": msg, "w": warn, "at": [snappedf(at_hint.x, 0.01), snappedf(at_hint.y, 0.01)] if at_hint != null else null})
	at_hint = null
	if elog.size() > 160:
		elog.pop_front()

func say(msg: String, warn: bool, x: float, y: float) -> void:
	at_hint = Vector2(x, y)
	toast.emit(msg, warn)


# ---------------- yardımcılar ----------------
static func iso(x: float, y: float) -> Vector2:
	return Vector2((x - y) * 32.0, (x + y) * 16.0)

static func iso_v(p: Vector2) -> Vector2:
	return iso(p.x, p.y)

func inb(i: int, j: int) -> bool:
	return i >= 0 and j >= 0 and i < N and j < N

func T(i: int, j: int) -> Dictionary:
	return tiles[j * N + i]

func is_water(i: int, j: int) -> bool:
	return inb(i, j) and T(i, j).t == "w"

## yürünecek zemin: kara ya da bitmiş köprü (harita içi kare)
func kuru(i: int, j: int) -> bool:
	if T(i, j).t != "w":
		return engel.is_empty() or not engel.has(j * N + i)
	var b = bld_at[j * N + i]
	return b != null and (b.k == "kopru" or b.k == "iskele") and b.done

static func d2(ax: float, ay: float, bx: float, by: float) -> float:
	return (ax - bx) * (ax - bx) + (ay - by) * (ay - by)

func season() -> int:
	return int(day / SDAYS) % 4

func vis_season() -> int:
	# görünen mevsim: kar birikene kadar sonbahar, eriyene kadar kış
	if snow >= 0.5:
		return 3
	return 2 if season() == 3 else season()

func day_frac() -> float:
	return fmod(t / DAY, 1.0)

## akşam toplanması: gün batımından gece yarısını biraz geçene kadar (sonra kulübeye yatılır) köylüler ocağın çevresinde oturur
const AKSAM := 0.87      # akşam başlar; gece GEC_YAT'ta biter (14 saniye: herkes oturup kavalı dinleyecek kadar, işi aksatmayacak kadar)
const GEC_YAT := 0.03
func hearth_time() -> bool:
	var f := day_frac()
	return f >= AKSAM or f < GEC_YAT

## şenlik günü: sabahtan öğleye kadar halay ve oyun havası (gün uzadı, bütün gün dans edilirse iş kalıyor)
func senlik_vakti() -> bool:
	return fest_day == day and day_frac() < 0.5

const HEARTH_CUT := ["yemis", "anma", "sepet", "tasi", "dik", "bakim", "zin", "yar", "ot", "gather", "wander", "bos", "farm", "fish", "clay", "water"]
var hearth_d := -1   # ateş başı etkisi verilen son gün
const FIRST_SAFE := 20   # ilk yıl: hastalanma yarı, hastalıktan ölüm yok (yeni oyuncu ilk dakikalarda köylü yitirmesin)
const SAFE_END := FIRST_SAFE + 40.0 / GU   # koruma ilk yıldan sonra (45 saniyelik 40 günde) yavaşça kalkar (keskin bitince ölümler 20. güne yığılıyordu)
## başlangıç koruması: 0 tam koruma → 1 olağan
func safe_k() -> float:
	return clampf(float(day - FIRST_SAFE) / float(SAFE_END - FIRST_SAFE), 0.0, 1.0)

func try_hearth(v: Dictionary) -> bool:
	var f := fire()
	var cx: float = f.i + 0.5
	var cy: float = f.j + 0.5
	if v.child:
		# çocuklar oturmaz: büyüklerin halkasının dışında kovalamaca ya da yerinde zıplayıp el çırpma
		for tr in 12:
			var a0 := randf() * TAU
			var r0 := 3.2 + randf() * 0.5
			var ti0 := floori(cx + cos(a0) * r0)
			var tj0 := floori(cy + sin(a0) * r0)
			if ring_clear(ti0, tj0) and go_to(v, ti0, tj0):
				v.job = {"type": "hearth", "ph": "go", "n": -1, "sx": cx + cos(a0) * r0, "sy": cy + sin(a0) * r0, "a": a0, "r": r0,
					"dir": 1.0 if randf() < 0.6 else -1.0, "pk": 0 if randf() < 0.65 else 1, "pt": (3.0 + randf() * 4.0) * SF}
				return true
		return false
	if Dug.dene(self, v):
		return true
	var h := halka(v)
	if h.is_empty():
		return false
	v.job = {"type": "hearth", "ph": "go", "n": h.n, "sx": h.sx, "sy": h.sy}
	if not first.has("hearth"):
		first.hearth = 1
		toast.emit("Akşam oldu: köylüler ateşin başında toplanıyor.", false)
	return true

## ateşin çevresindeki halkada boş bir yer bulup oraya yürür: {n, sx, sy}; yer yoksa boş döner.
## Akşam oturanlar, evi olmadığı için orada yatanlar ve ateşe sığınanlar aynı yerleri paylaşır (ateşin içinde duran olmaz).
const HALKA := {"hearth": 1, "sleep": 1, "flee": 1, "hide": 1}
## sig: yatan ve kaçan, kurdun giremediği alanın içinde kalır (fire_safe, 2,5 kare); yer dolarsa ateşe daha çok sokulur
func halka(v: Dictionary, sig := false) -> Dictionary:
	var f := fire()
	var cx: float = f.i + 0.5
	var cy: float = f.j + 0.5
	var used := {}
	for o in vil:
		if o.job != null and HALKA.has(o.job.type) and o.job.has("n") and not is_same(o, v):
			used[int(o.job.n)] = true
	for q in 80:   # önce oturduğu yer: akşam ateş başında olan, gece yerini değiştirmesin
		var n := q % 40
		if used.has(n):
			continue
		# iç halka 8 kişi, sonrakiler daha geniş halkalarda
		var ring := 0 if n < 8 else (1 if n < 22 else 2)
		if sig and ring == 2:
			continue
		var k := n if ring == 0 else (n - 8 if ring == 1 else n - 22)
		var m := 8 if ring == 0 else (14 if ring == 1 else 18)
		var a := TAU * k / m + ring * 0.35 + 0.2
		var r := 1.8 + ring * (0.55 if sig else 0.85)
		var sx := cx + cos(a) * r
		var sy := cy + sin(a) * r
		var ti := floori(sx)
		var tj := floori(sy)
		if q < 40 and absf(sx - v.x) + absf(sy - v.y) > 0.4:
			continue
		if not inb(ti, tj) or not walk(ti, tj) or bld_at[tj * N + ti] != null or Dug.yakin(self, sx, sy):
			continue
		if go_to(v, ti, tj):
			return {"n": n, "sx": sx, "sy": sy}
	if sig:
		for q in 13:
			var a := TAU * fmod(q * 0.381966 + float(v.id) * 0.173, 1.0)
			var sx := cx + cos(a) * 1.35
			var sy := cy + sin(a) * 1.35
			if walk(floori(sx), floori(sy)) and bld_at[floori(sy) * N + floori(sx)] == null and go_to(v, floori(sx), floori(sy)):
				return {"n": -1 - int(v.id), "sx": sx, "sy": sy}
	return {}

## karenin içinde halkadaki yerine kayar, yüzü ateşe döner
func _halka_kay(v: Dictionary, j: Dictionary, dt: float) -> void:
	var kk := minf(1.0, dt * 3.0)
	v.x += (j.sx - v.x) * kk
	v.y += (j.sy - v.y) * kk
	var f := fire()
	v.face = 1 if (f.i - f.j) > (v.x - v.y) else -1

## şenlik halkaları: ocağın çevresinde (iç: büyükler, dış: çocuklar). Çember kulübelere değmiyorsa halka döner
## (`_rot`); değiyorsa herkes kulübelerden uzak kendi yerinde (`_slots`) durur ve halay gibi birlikte sağa sola salınır.
var _fr_day := -1
var _fr := [2.2, 3.2]
var _rot := [true, true]
var _slots := [[], []]
var fr_bad := [0, 0]   # halkalarda engelli nokta sayısı (48 üzerinden; test için)
func fest_rings() -> Array:
	if _fr_day == day:
		return _fr
	_fr_day = day
	var f := fire()
	var cx: float = f.i + 0.5
	var cy: float = f.j + 0.5
	# bir yarıçaptaki engel sayısı: çember üstündeki karenin kendisi ve 8 komşusu binasız olmalı
	# (kulübe resmi karesinden büyük: hemen yanından geçen dansçı resmin üstünde görünür)
	var bad := func(r: float) -> int:
		var n := 0
		for q in 48:
			var a := TAU * q / 48.0
			if not ring_clear(floori(cx + cos(a) * r), floori(cy + sin(a) * r)):
				n += 1
		return n
	_fr = [2.2, 3.3]
	_rot = [false, false]
	var r := 1.9
	while r <= 4.6:
		if bad.call(r) == 0:
			_fr[0] = r
			_rot[0] = true
			break
		r += 0.25
	r = _fr[0] + 0.95
	while r <= _fr[0] + 3.0:
		if bad.call(r) == 0:
			_fr[1] = r
			_rot[1] = true
			break
		r += 0.25
	if not _rot[1]:
		_fr[1] = _fr[0] + 1.1
	fr_bad = [0 if _rot[0] else 1, 0 if _rot[1] else 1]
	# dönemeyen halka için sabit yerler: her yönde yarıçapı büyüterek ilk temiz nokta, yerler arası en az 0.8
	_slots = [[], []]
	var taken := []
	for ring in 2:
		if _rot[ring]:
			continue
		var R: float = _fr[ring]
		var k := maxi(8, int(TAU * R / 0.85))
		for q in k:
			var a := TAU * q / k + ring * 0.2
			var rr := R
			while rr <= R + 3.0:
				var p := Vector2(cx + cos(a) * rr, cy + sin(a) * rr)
				# yerinde salınan dansçı bina üstünden geçmez: karenin boş olması yeter
				if inb(floori(p.x), floori(p.y)) and walk(floori(p.x), floori(p.y)) and bld_at[floori(p.y) * N + floori(p.x)] == null and not taken.any(func(o): return o.distance_squared_to(p) < 0.64):
					# karenin ortasına doğru çek: salınırken kare dışına (yandaki binaya) taşmasın
					p = p.lerp(Vector2(floori(p.x) + 0.5, floori(p.y) + 0.5), 0.5)
					taken.append(p)
					_slots[ring].append([p, a])
					break
				rr += 0.25
	return _fr

## halka yeri: kare yürünür ve çevresindeki 8 karede düz olmayan bina yok (tarla, patika, tuzak sayılmaz)
func ring_clear(ti: int, tj: int) -> bool:
	if not inb(ti, tj) or not walk(ti, tj):
		return false
	for dj in range(-1, 2):
		for di in range(-1, 2):
			if not inb(ti + di, tj + dj):
				return false
			var b = bld_at[(tj + dj) * N + ti + di]
			if b != null and b.k != "field" and b.k != "road" and b.k != "trap" and b.k != "fire":
				return false
	return true

## dansçının şu anki yeri: dönen halkada ortak oyun saatine bağlı açı (aralar eşit kalır, iç halka bir yöne, dış ters);
## sabit yerlerde herkes aynı anda yana adım atar (halay)
func dance_pos(j: Dictionary) -> Vector2:
	var f := fire()
	fest_rings()
	var ring := int(j.ring)
	if not _rot[ring]:
		var sl: Array = _slots[ring]
		if int(j.n) >= sl.size():
			return Vector2(f.i + 0.5, f.j + 0.5)
		var p: Vector2 = sl[int(j.n)][0]
		var a: float = sl[int(j.n)][1]
		var sw := sin(eg_t * 2.4) * 0.18
		return p + Vector2(-sin(a), cos(a)) * sw
	var rr: float = _fr[ring]
	var m: int = j.m
	var dir := 1.0 if ring == 0 else -1.0
	var a2: float = TAU * float(j.n) / m + dir * eg_t * 0.75 / rr
	return Vector2(f.i + 0.5 + cos(a2) * rr, f.j + 0.5 + sin(a2) * rr)

func try_dance(v: Dictionary) -> bool:
	var rings := fest_rings()
	# büyükler iç halkada, çocuklar dış halkada (iç halka dolunca büyükler de dışa)
	var order := [1] if v.child else [0, 1]
	for ring in order:
		var rr: float = rings[ring]
		var m: int = maxi(6, int(TAU * rr / 0.85)) if _rot[ring] else _slots[ring].size()
		var used := {}
		for o in vil:
			if o != v and o.job != null and o.job.type == "dance" and int(o.job.ring) == ring:
				used[int(o.job.n)] = true
		if used.size() >= m:
			continue
		# boş yerlerden bugünkü konumu en yakın olanı al
		var best := -1
		var bd := 1e9
		for n in m:
			if used.has(n):
				continue
			var dp := dance_pos({"ring": ring, "n": n, "m": m})
			var d := d2(dp.x, dp.y, v.x, v.y)
			if d < bd:
				bd = d
				best = n
		var j := {"type": "dance", "ph": "go", "ring": ring, "n": best, "m": m}
		var p0 := dance_pos(j)
		if go_to(v, floori(p0.x), floori(p0.y)):
			v.job = j
			return true
	return false

## ateş başında çocuk oyunu: pk 0 kovalamaca (halkanın dışında koşarak döner, kapalı kareye gelince geri döner), pk 1 zıplama
func _child_play(v: Dictionary, j: Dictionary, dt: float) -> void:
	var f := fire()
	var cx: float = f.i + 0.5
	var cy: float = f.j + 0.5
	j.pt -= dt
	if j.pt <= 0:
		j.pk = 1 - int(j.pk)   # oyun değiştir
		j.pt = (3.0 + randf() * 5.0) * SF
		if j.pk == 0 and randf() < 0.4:
			j.dir = -j.dir
	if int(j.pk) == 0:
		var ox: float = v.x
		var oy: float = v.y
		# hedef noktaya önce yaklaş (oturma yerinden halkaya), sonra halkada dön
		var na: float = j.a + j.dir * dt * an_k * 1.7 / j.r
		var nx: float = cx + cos(na) * j.r
		var ny: float = cy + sin(na) * j.r
		var ti := floori(nx)
		var tj := floori(ny)
		if not ring_clear(ti, tj):
			j.dir = -j.dir
			return
		j.a = na
		v.x += (nx - v.x) * minf(1.0, dt * 8.0)
		v.y += (ny - v.y) * minf(1.0, dt * 8.0)
		var sxd: float = (v.x - v.y) - (ox - oy)
		if absf(sxd) > 0.0005:
			v.face = 1 if sxd > 0 else -1
		v.an += dt * an_k
	else:
		v.an += dt * an_k * 0.8
		v.face = 1 if (f.i - f.j) > (v.x - v.y) else -1

## ateş başında oturanlar: mutluluk, yanındakilerle dostluk; yaşlı varsa masal (kültür)
func _hearth_bond() -> void:
	hearth_d = day
	var sit := vil.filter(func(o): return not o.child and o.job != null and o.job.type == "hearth" and o.job.ph == "sit")
	if sit.size() < 3:
		return
	for o in sit:
		o.hd = day
		o.str = maxf(0.0, float(o.get("str", 0.0)) - 6.0)
		var near := sit.filter(func(q): return q != o and d2(q.x, q.y, o.x, o.y) < 4.0)
		for q in near.slice(0, 3):
			rel_add(o, q, 1)
	if Yem.kavruluyor(self):   # akşam ocağında kavrulan fındık
		st.fi = maxi(0, int(st.fi) - ceili(sit.size() / 8.0))
		for o in sit:
			think(o, "findik", 2, 1, "Ateş başında kavrulmuş fındık yedi")
	var tale := sit.any(func(o): return o.age >= OLD_AGE or o.role == "shaman")
	cult += 0.25 + (0.25 if tale else 0.0)
	if tale and randf() < 0.15:
		var teller = sit.filter(func(o): return o.age >= OLD_AGE or o.role == "shaman").pick_random()
		say("%s ateş başında eski bir masal anlattı." % teller.name, false, teller.x, teller.y)

func is_night() -> bool:
	var f := day_frac()
	return f >= 0.9 or f < 0.12

func count(k: String) -> int:
	var n := 0
	if k == "field":
		return field_u()   # tarlada sayı değil alan önemli (4 kare = 1)
	for b in bld:
		if b.k == k and b.done:
			n += 1
	return n

func cap() -> int:
	var n := 2
	for b in bld:
		if b.k == "hut" and b.done:
			n += 5 if b.lv >= 2 else 3
	return n

func count_lv(k: String, l: int) -> int:
	var n := 0
	for b in bld:
		if b.k == k and b.done and b.lv >= l:
			n += 1
	return n

func bname(b: Dictionary) -> String:
	return UPG[b.k].name if b.lv >= 2 and UPG.has(b.k) else BD[b.k].name

func can_upgrade(b: Dictionary) -> String:
	if not UPG.has(b.k) or not b.done or b.lv >= 2 or b.up or b.get("yk", false):
		return "no"
	var u: Dictionary = UPG[b.k]
	if not tech.has(u.tech):
		return "Gelişim: " + tech_def(u.tech).name
	if st.w < u.cost.w or st.s < u.cost.s:
		return "%d odun, %d taş gerekli" % [u.cost.w, u.cost.s]
	return "ok"

func upgrade(b: Dictionary) -> bool:
	if can_upgrade(b) != "ok":
		return false
	var u: Dictionary = UPG[b.k]
	st.w -= u.cost.w
	st.s -= u.cost.s
	b.up = true
	b.uprog = 0.0
	toast.emit("%s yükseltiliyor: %s." % [BD[b.k].name, u.name], false)
	return true

func toggle_rest(b: Dictionary) -> void:
	var on: bool = not b.rest
	b.rest = on
	if b.k == "field":
		for q in field_group(b.fg):
			q.rest = on

func fighters() -> int:
	var n := 0
	for v in vil:
		if v.role == "hunt" or v.role == "guard":
			n += 1
	return n

func wdmg_faith() -> int:
	return 1 if faith == "ayi" else 0

func wdmg() -> int:
	# en iyi silahın vuruşu; her köylününki taşıdığı silaha göre: Don.vurus
	return maxi(1, (2 if tech.has("yay") else 1) + Don.kademe(self) + wdmg_ek())

## inanç ve törelerin vuruşa etkisi
func wdmg_ek() -> int:
	return wdmg_faith() + (1 if tore.has("savas") else 0) - (1 if tore.has("baris") else 0)

func upd_pack() -> void:
	pack = tech.has("yuk") and wild.any(func(a): return a.pen != null)

## büyüyen ve gelişen kabile daha çok şey bekler (Huzurlu'da yok): keyif tavanda takılı kalmasın, olaylar hissedilsin
func beklenti() -> int:
	return 0 if diff == 0 else clampi((vil.size() - 20) / 4, 0, 20) + 3 * mini(age, 3)

## yiyecek çeşidi: ilk iki çeşit çok, sonrakiler giderek az sevindirir (bal, elma, ekmek derken keyif tavana yapışıyordu)
const CESIT_HAP := [0, 8, 16, 21, 25, 28, 30, 31, 32]

func cesit_hap(n: int) -> int:
	return CESIT_HAP[clampi(n, 0, CESIT_HAP.size() - 1)]

## 80'in üstünde her yeni sevinç yarıdan az sayılır: iyi köy 85–93'te gezer, kötü gün de şenlik de hissedilir
func hap_hedef(x: float) -> float:
	return x if x <= 80.0 else 80.0 + (x - 80.0) * 0.45

func trait_hap(v: Dictionary) -> int:
	match v.get("tr", ""):
		"neseli": return 8
		"tembel": return 5
		"huysuz": return -8
	return 0

func fire() -> Dictionary:
	return bld[0]

func fire_safe(x: float, y: float) -> bool:
	var f := fire()
	return d2(x, y, f.i + 0.5, f.j + 0.5) < 6.25

func wk() -> String:
	return weather.k if weather != null else ""

# ---------------- su ----------------
func wcap() -> int:
	# su kapları: ocak başında 40, her depo 30 (ambar 60), her çömlek 2
	var n := 40 + 2 * int(st.p)
	for b in bld:
		if b.k == "store" and b.done:
			n += 60 if b.lv >= 2 else 30
	return roundi(n * DK)

func water_need() -> int:
	var kids := vil.filter(func(v): return v.child).size()
	var base := (vil.size() - kids) + kids * 0.5
	var s := season()
	var m := (1.4 if s == 1 else (0.8 if s == 3 else 1.0)) * (1.4 if wk() == "drought" else 1.0)
	return ceili(base * 0.7 * DK * m * (0.7 if buffs.get("su", -1) >= day else 1.0))

func water_carry() -> int:
	return 5 if st.p > 0 else 3   # çömlekle (testi) daha çok taşınır

func water_busy() -> int:
	return vil.filter(func(o): return o.job != null and o.job.type == "water").size()

func try_water(v: Dictionary) -> bool:
	var best_b = null
	var bd := 1e9
	for b in bld:
		if b.k == "well" and b.done and b.wy > 0:
			var q := d2(b.i, b.j, v.x, v.y) * 0.5   # kuyu temiz: biraz uzak da olsa seçilir
			if q < bd:
				bd = q
				best_b = b
	var near: Array = []
	for sp in shore:
		var q := d2(sp.i, sp.j, v.x, v.y)
		if q >= bd:
			continue
		if near.size() < 3 or q < near[-1][0]:
			var at := near.size()
			while at > 0 and near[at - 1][0] > q:
				at -= 1
			near.insert(at, [q, sp])
			if near.size() > 3:
				near.pop_back()
	for e in near:
		if e[0] < bd and walk(e[1].i, e[1].j) and go_to(v, e[1].i, e[1].j):
			v.job = {"type": "water", "b": null, "spot": e[1], "ph": "go"}
			return true
	if best_b != null and go_to(v, best_b.i, best_b.j):
		v.job = {"type": "water", "b": best_b, "spot": null, "ph": "go"}
		return true
	return false

## kuyunun günlük suyu (kuraklıkta yarısı)
func well_yield() -> int:
	return roundi((15 if wk() == "drought" else 30) * DK)

func day_water() -> void:
	# günlük su: kuyular dolar, yağmur çömleklere birikir, kabile içer
	for b in bld:
		if b.k == "well":
			b.wy = well_yield()
	if wk() == "rain" and st.p > 0:
		var add := mini(roundi(int(st.p) * 2 * GU), maxi(0, wcap() - st.wa))
		if add > 0:
			st.wa += add
			if not first.has("rainw"):
				first.rainw = 1
				toast.emit("Çömlekler yağmur suyuyla doldu: +%d su." % add, false)
	upd_wet()
	var need := water_need()
	if st.wa >= need:
		st.wa -= need
		for v in vil:
			v.th = maxi(0, v.th - 1)
		if st.wa < need * 2 and warned.get("water", -1) <= day:
			warned.water = day + 2
			toast.emit("Su azalıyor (%d, günde %d içiliyor). Sucu ata%s." % [st.wa, need, " ya da kuyu kaz" if tech.has("kuyu") and count("well") == 0 else ""], true)
	else:
		st.wa = 0
		for v in vil:
			v.th += 1
		toast.emit("Su bitti! Kabile susuz. Sucu ata%s." % (", kuyu kaz" if tech.has("kuyu") else ""), true)

func upd_wet() -> void:
	# su kenarındaki ya da kuyu yakınındaki tarlalar sulanır: daha hızlı büyür, kuraklığa dayanır
	var wells := bld.filter(func(b): return b.k == "well" and b.done)
	for b in bld:
		if b.k != "field":
			continue
		var w := false
		for a in range(-2, 3):
			for c in range(-2, 3):
				if is_water(b.i + a, b.j + c):
					w = true
		if not w:
			for k in wells:
				if d2(k.i, k.j, b.i, b.j) <= 16:
					w = true
					break
		b.wet = w

# ---------------- keşif: sis, izci, sefer, özel yerler ----------------
func is_seen(x: float, y: float) -> bool:
	var i := floori(x)
	var j := floori(y)
	return inb(i, j) and seen[j * N + i] == 1

var _rv_w := {}

func reveal(cx: float, cy: float, r: int) -> void:
	if seen.size() != N * N:
		return
	var ci := floori(cx)
	var cj := floori(cy)
	var any := false
	if not _rv_w.has(r):   # yarıçapa göre her satırın yarı eni
		var ws := PackedInt32Array()
		for dj in range(-r, r + 1):
			ws.append(floori(sqrt(float(r * r - dj * dj))))
		_rv_w[r] = ws
	var hw: PackedInt32Array = _rv_w[r]
	for dj in range(-r, r + 1):
		var j := cj + dj
		if j < 0 or j >= N:
			continue
		var q0 := j * N + maxi(ci - hw[dj + r], 0)
		var q1 := j * N + mini(ci + hw[dj + r], N - 1)
		if q1 < q0 or seen.slice(q0, q1 + 1).find(0) < 0:
			continue   # satırın hepsi zaten keşfedilmiş (köyün çevresinde hep böyle)
		for q in range(q0, q1 + 1):
			if seen[q] == 0:
				seen[q] = 1
				fog_new.append(q)
				any = true
				if spec_at.has(q):
					discover(spec_at[q])
	if any:
		fog_ver += 1

func spec_found(k: String) -> bool:
	for sp in specs:
		if sp.spk == k and sp.found:
			return true
	return false

func discover(sp: Dictionary) -> void:
	if sp.found:
		return
	sp.found = true
	stats.found = stats.get("found", 0) + 1
	say("Keşif: %s bulundu! %s" % [SPECS[sp.spk].n, SPECS[sp.spk].d], false, sp.i + 0.5, sp.j + 0.5)
	if sp.spk == "ruin":
		sp.done = true
		gain_kp(2, "eski kalıntılar")

func send_scout(v: Dictionary) -> bool:
	release(v)
	v.hidden = false
	v.job = {"type": "scout", "leg": 0, "ph": "go"}
	if scout_leg(v, 0):
		vlog(v, "Keşfe çıktı.")
		return true
	v.job = null
	return false

func scout_leg(v: Dictionary, leg: int) -> bool:
	var best := Vector2(-1, -1)
	var bs := 0.0
	for k in 16:
		var a := TAU * k / 16.0 + randf() * 0.3
		for dist in [14.0, 20.0, 26.0]:
			var px: float = v.x + cos(a) * float(dist)
			var py: float = v.y + sin(a) * dist
			if not inb(floori(px), floori(py)):
				continue
			var u := 0
			for q in [Vector2(0, 0), Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
				var qi := floori(px + q.x)
				var qj := floori(py + q.y)
				if inb(qi, qj) and seen[qj * N + qi] == 0:
					u += 1
			var sc: float = u - dist * 0.03 + randf() * 0.5
			if u > 0 and sc > bs:
				bs = sc
				best = Vector2(px, py)
	if best.x < 0:
		return scout_far(v)
	for k in 12:
		var i := floori(best.x + (randf() - 0.5) * 6)
		var j := floori(best.y + (randf() - 0.5) * 6)
		if walk(i, j) and go_to(v, i, j):
			v.job.ph = "go"
			return true
	return false

## yakın çevre bilinir olunca izci en yakın bilinmeyen köşeye gider (komşu köyler haritanın uçlarında:
## eskiden 26 kareden uzağa bakmadığı için hiç bulunamıyorlardı, birlik zaferi de olmuyordu)
func scout_far(v: Dictionary) -> bool:
	if seen.size() != N * N:
		return false
	var a := []
	for y in range(5, N - 5, 7):
		for x in range(5, N - 5, 7):
			var u := 0
			for q in [Vector2i(0, 0), Vector2i(4, 0), Vector2i(-4, 0), Vector2i(0, 4), Vector2i(0, -4)]:
				if seen[(y + q.y) * N + x + q.x] == 0:
					u += 1
			if u >= 3:
				a.append([d2(x, y, v.x, v.y) * randf_range(0.8, 1.2), x, y])
	a.sort_custom(func(p, q): return p[0] < q[0])
	var kom := tribes.filter(func(tb): return not tb.found)
	if not kom.is_empty() and randf() < 0.4:   # uzakta duman gördü: bilinmeyen bir köye doğru gider
		var tb: Dictionary = kom[randi() % kom.size()]
		a.push_front([0.0, int(tb.i), int(tb.j)])
	for e in a.slice(0, 12):
		for k in 4:
			var i: int = e[1] + randi_range(-3, 3)
			var j: int = e[2] + randi_range(-3, 3)
			if walk(i, j) and go_to(v, i, j):
				v.job.ph = "go"
				return true
	return false

func order_paint(sp: Dictionary) -> String:
	if sp.done:
		return "duvarlar zaten resimli"
	var c := adults().filter(func(v): return not v.sick and (v.role == "" or v.role == "gather" or v.role == "shaman") and (v.job == null or v.job.type != "paint"))
	if c.is_empty():
		return "boşta bir köylü (ya da toplayıcı) gerek"
	c.sort_custom(func(a, b): return d2(a.x, a.y, sp.i, sp.j) < d2(b.x, b.y, sp.i, sp.j))
	var v: Dictionary = c[0]
	release(v)
	v.hidden = false
	for dv in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 1)]:
		if walk(sp.i + dv.x, sp.j + dv.y) and go_to(v, sp.i + dv.x, sp.j + dv.y):
			v.job = {"type": "paint", "sp": sp, "ph": "go"}
			return "%s mağaraya yola çıktı" % v.name
	return "mağaraya yol bulunamadı"

func exped_why(n: int, y := "yaban") -> String:
	return Sef.neden(self, n, y)

## kim: köylü kimlikleri; boşsa boştakiler ve temel işlerden n kişi seçilir
func start_exped(n: int, y := "yaban", kim := []) -> String:
	if kim.is_empty():
		kim = Sef.adaylar(self).slice(0, n).map(func(v): return int(v.id))
	return Sef.basla(self, y, kim)

func exped_return() -> void:
	Sef.don(self)

func vser(v: Dictionary) -> Dictionary:
	return {"name": v.name, "x": v.kyk[0] if v.has("kyk") else v.x, "y": v.kyk[1] if v.has("kyk") else v.y, "hunger": v.hunger, "role": v.role, "color": v.color, "carry": v.carry,
		"age": v.age, "child": v.child, "grow": v.grow, "hp": v.hp, "hap": v.hap, "xp": v.xp, "sick": v.sick, "sick_d": v.sick_d, "tr": v.tr, "th": v.th,
		"id": v.id, "rel": v.rel, "log": v.log, "gr": v.gr, "ti": v.ti, "sx": v.sx, "lk": v.lk, "ol": v.get("ol", false),
		"mem": v.get("mem", []), "str": v.get("str", 0.0), "cr": v.get("cr", ""), "cru": v.get("cru", -1.0), "crx": v.get("crx", 0.0), "cry": v.get("cry", 0.0), "insp": v.get("insp", -1),
		"mate": v.get("mate", -1), "pa": v.get("pa", []), "dr": v.get("dr", ""), "drd": v.get("drd", 0), "drn": v.get("drn", 0), "hd": v.get("hd", -1), "bag": v.get("bag", -1), "don": Don.yaz(v), "ev": int(v.get("ev", -1))}

func vload(x: Dictionary) -> Dictionary:
	var v := add_vil(float(x.x), float(x.y), x.child)
	for k in ["name", "role", "color", "age", "grow", "hap", "xp"]:
		v[k] = x[k]
	v.hunger = int(x.hunger)
	v.th = int(x.get("th", 0))
	v.id = int(x.get("id", vid_next))
	vid_next = maxi(vid_next, v.id + 1)
	v.rel = {}
	for q in x.get("rel", {}):
		v.rel[q] = int(x.rel[q])
	v.log = []
	for e in x.get("log", []):
		v.log.append([int(e[0]), str(e[1])])
	v.gr = int(x.get("gr", -1))
	v.ti = x.get("ti", "")
	v.ol = bool(x.get("ol", false))   # eski kayıtta age_day ilk gün yaşlıyı ağır işten çeker
	# eski kayıtlarda cinsiyet yok: isimden tahmin, görünüş rastgele
	v.sx = str(x.get("sx", "f" if NAMES_F.has(v.name) else "m"))
	v.lk = int(x.get("lk", randi() % (LOOKS_C if v.child else LOOKS)))
	v.sick = int(x.get("sick", 0))
	v.sick_d = int(x.get("sick_d", 0))
	v.bag = int(x.get("bag", -1))
	v.tr = x.get("tr", "")
	v.mem = []
	for m in x.get("mem", []):
		if m is Array and m.size() >= 4:
			v.mem.append([str(m[0]), int(m[1]), int(m[2]), str(m[3])])
	v.str = float(x.get("str", 0.0))
	v.cr = str(x.get("cr", ""))
	v.cru = float(x.get("cru", -1.0))
	if v.cru > 0.0:
		v.cru *= yuk_k
	v.crx = float(x.get("crx", 0.0))
	v.cry = float(x.get("cry", 0.0))
	v.insp = int(x.get("insp", -1))
	v.mate = int(x.get("mate", -1))
	v.pa = []
	for q in x.get("pa", []):
		v.pa.append(int(q))
	v.dr = str(x.get("dr", ""))
	v.drd = int(x.get("drd", 0))
	v.drn = int(x.get("drn", 0))
	v.hd = int(x.get("hd", -1))
	Don.oku(v, x.get("don"), tech.has("bakir_zirh"))
	v.ev = int(x.get("ev", -1))
	v.hp = int(x.hp)
	v.carry = x.carry
	if v.carry != null:
		v.carry.n = int(v.carry.n)
		if v.carry.has("ek"):
			for q in v.carry.ek:
				v.carry.ek[q] = int(v.carry.ek[q])
		if v.carry.r == "okd":
			st.ok += v.carry.n
			v.carry = null
		elif v.carry.r == "clay" or v.carry.r == "body":
			v.carry = null
	return v

# ---------------- savaş: kamp, tuzak, silah başı, büyük akın ----------------
func make_camp() -> void:
	var sp = _spot(34, 46, 2)
	if sp == null:
		sp = _spot(26, 34, 2)
	if sp == null:
		return
	camp = {"x": sp.x + 0.5, "y": sp.y + 0.5, "atk": false, "sp": false, "camp": true}
	toast.emit("Akıncılar %s yönde bir kamp kurmuş. Avcılarla saldırıp dağıtabilirsin." % dir_word(camp.x, camp.y), true)

func dir_word(x: float, y: float) -> String:
	var f := fire()
	var sx: float = (x - f.i) - (y - f.j)
	var sy: float = -((x - f.i) + (y - f.j)) * 0.5
	var a := fposmod(atan2(sy, sx), TAU)
	var names := ["doğu", "kuzeydoğu", "kuzey", "kuzeybatı", "batı", "güneybatı", "güney", "güneydoğu"]
	return names[int(round(a / (TAU / 8.0))) % 8]

func hostile_near(v: Dictionary, r: float) -> bool:
	for w in hostiles():
		if not w.leave and d2(w.x, w.y, v.x, v.y) < r * r:
			return true
	return false

func camp_order(on: bool) -> void:
	if camp == null:
		return
	camp.atk = on
	if on:
		toast.emit("Avcılar ve bekçiler akıncı kampına yürüyor!", false)
	else:
		toast.emit("Savaşçılar geri çağrıldı.", false)
	for v in vil:
		if v.job != null and (v.job.type == "assault" or (not on and v.job.type == "fight" and v.job.wolf.kind == "camper")):
			release(v)
			v.job = null

func try_assault(v: Dictionary) -> bool:
	for k in 12:
		var i := floori(camp.x + (randf() - 0.5) * 4)
		var j := floori(camp.y + (randf() - 0.5) * 4)
		if walk(i, j) and go_to(v, i, j):
			v.job = {"type": "assault", "ph": "go"}
			return true
	return false

func war_tick() -> void:
	if alarm and not hostile_active() and (camp == null or not camp.atk):
		alarm = false
		toast.emit("Tehlike geçti, herkes işine döndü.", false)
	# tuzaklar
	for b in bld:
		if b.k != "trap" or not b.done:
			continue
		for w in hostiles():
			if w.leave or d2(w.x, w.y, b.i + 0.5, b.j + 0.5) > 0.55:
				continue
			w.hp -= {"wolf": 99, "bear": 4, "raider": 4, "camper": 4}.get(w.kind, 3)
			b.done = false
			b.prog = 0.0
			b.sprung = true
			say("%s kurt çukuruna düştü!" % {"wolf": "Bir kurt", "bear": "Bir ayı", "raider": "Bir akıncı", "camper": "Bir akıncı"}.get(w.kind, "Bir hayvan"), false, b.i + 0.5, b.j + 0.5)
			if w.hp <= 0:
				kill_foe(w, null)
			break
	# kamp saldırısı
	if camp != null and camp.atk:
		var near := vil.filter(func(v): return d2(v.x, v.y, camp.x, camp.y) < 81)
		if not camp.sp and not near.is_empty():
			camp.sp = true
			var n := 3 + age + raid_size() / 2
			for k in n:
				var cq := land_near(camp.x, camp.y, 3.0, func() -> float: return randf())   # kamp suya yakınsa savunucu suda doğmasın
				campers.append({"kind": "camper", "no": campers.size(), "x": cq.x, "y": cq.y, "hp": 4 + age / 2 + (1 if tech.has("deri_zirh") else 0), "path": [], "rt": randf(), "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "loot": null, "brk": 0.0, "fz": null})
			say("Kampta %d akıncı silaha sarıldı!" % n, true, camp.x, camp.y)
		elif camp.sp and campers.is_empty() and near.any(func(v): return d2(v.x, v.y, camp.x, camp.y) < 16):
			say("Akıncı kampı dağıtıldı! Ganimet: 30 yiyecek, 6 deri, 3 çakmaktaşı.", false, camp.x, camp.y)
			st.f += 30
			st.h += 6
			st.fl += 3
			gain_kp(3, "akıncı kampı dağıtıldı")
			cult += 5.0
			stats.camps = stats.get("camps", 0) + 1
			raid_at = day + gs(30 + randi() % 10)
			camp_ruin = {"x": camp.x, "y": camp.y, "until": day + gs(12)}
			camp = null
			for v in vil:
				if v.job != null and v.job.type == "assault":
					v.job = null
		elif camp.sp and near.is_empty() and not vil.any(func(v): return v.job != null and v.job.type in ["assault", "fight"]):
			# saldırı dağıldı: bir süre kimse dönmezse emir düşer (kalan savunucular kampta durur, yeniden saldırılabilir)
			if not camp.has("bos"):
				camp.bos = t
			elif t - float(camp.bos) > 45.0:
				camp.erase("bos")
				camp.atk = false
				say("Kamp saldırısı dağıldı, savaşçılar köye döndü. Kampta %d akıncı kaldı; iyileşince yeniden saldır." % campers.size(), true, camp.x, camp.y)
		elif camp.has("bos"):
			camp.erase("bos")

func update_campers(dt: float) -> void:
	_ayril(campers, dt)
	for w in campers.duplicate():
		w.rt -= dt
		w.bite -= dt
		if w.rt <= 0:
			w.rt = 1.0
			if chase(w, 2, 8.0) == null and camp != null and d2(w.x, w.y, camp.x, camp.y) > 9:
				var p = astar(floori(w.x), floori(w.y), floori(camp.x), floori(camp.y), 2)
				if p != null:
					w.path = _serit(w, p)
		saldir_yuru(w, dt, 1.8)
		bite_check(w, 20 + (6 if age >= 3 else 0), 1.3, "akıncı kampında öldü")
		if over:
			return
	if camp == null and not campers.is_empty():
		campers = []

func spawn_horde() -> void:
	var sp = null
	if camp != null:
		var f := fire()
		var mid := Vector2(camp.x, camp.y).lerp(Vector2(f.i + 0.5, f.j + 0.5), 0.4)
		if walk_r(floori(mid.x), floori(mid.y)):
			sp = Vector2i(floori(mid.x), floori(mid.y))
	if sp == null:
		sp = _spot(22, 30, 2)
	if sp == null:
		return
	var n: int = Sinav.akin_boyu(self) if Sinav.olur(self) else mini(11, raid_size() * 2)   # hazırlığa göre (sinav.gd)
	var hp := 4 + age / 2 + (1 if tech.has("deri_zirh") else 0) + (2 if tech.has("bakir_silah") else 0)
	for k in n + 1:
		var chief := k == n
		# dağınık gelirler (22 kişi tek kişi gibi üst üste yürümesin); yan kare su olabilir: akıncı suda doğup takılıyordu
		var rq := land_near(sp.x + 0.5, sp.y + 0.5, 1.0 + DAG * sqrt(n), func() -> float: return randf())
		raiders.append({"kind": "raider", "no": k, "x": rq.x, "y": rq.y, "hp": hp * (4 if chief else 1), "hpm": hp * (4 if chief else 1), "chief": chief, "path": [], "rt": randf(), "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "loot": null, "brk": 0.0, "fz": null, "life": 50.0})
	raid_on = n + 1
	raid_killed = 0
	raid_stole = false
	raid_base = {"f": yiyecek(), "w": int(st.w)}
	horde_on = true
	Sinav.akin_basla(self)
	at_hint = Vector2(sp.x + 0.5, sp.y + 0.5)
	toast.emit("BÜYÜK AKIN! Reisleriyle birlikte %d savaşçı geliyor. Reis düşerse diğerleri kaçar." % (n + 1), true)

# ---------------- canlı doğa: av baskısı, yangın, sel, göç ----------------
func add_hunt_p(n: float) -> void:
	var h0 := hunt_p
	hunt_p += n
	if h0 <= 5.0 and hunt_p > 5.0 and warned.get("hunt", -1) <= day:
		warned.hunt = day + gs(10)
		toast.emit("Çok avlandık: hayvanlar ürküyor, sürüler azalacak. Avcılara bir süre başka iş ver.", true)

func hunt_word() -> String:
	return "yüksek, hayvanlar azalıyor" if hunt_p > 5 else ("orta" if hunt_p > 2.5 else "düşük")

func nature_day() -> void:
	var s := season()
	hunt_p *= pow(0.9, GU)
	# çok avlanınca bir sürü uzaklara göç eder
	if hunt_p > 7.0 and not herds.is_empty() and randf() < gp(0.5):
		var h: Dictionary = herds[randi() % herds.size()]
		var f := fire()
		var a := randf() * TAU
		var md := minf(48.0, 44.0 * N / 128.0)   # update_deer'in izin verdiği uzaklığı aşmasın
		var nx: float = f.i + cos(a) * md
		var ny: float = f.j + sin(a) * md
		if inb(floori(nx), floori(ny)) and walk_a(floori(nx), floori(ny)):   # ağaç/kaya karesine düşmesin
			h.x = nx
			h.y = ny
			toast.emit("Bir geyik sürüsü avcılardan kaçıp uzaklara göç etti.", false)
	# yaz kuraklığında yıldırım ormanı tutuşturabilir
	if s == 1 and day > SDAYS * 4 and burning.is_empty() and randf() < (0.12 if wk() == "drought" else 0.025):
		start_wildfire()
	Sel.gun(self)   # bahar taşkını
	# sonbaharda mamut sürüsü köyün yakınından göç eder
	if s == 2 and day % SDAYS == 0 and age < 2 and randf() < 0.7:
		mammoth_migration()
	if wk() == "rain" and (not burning.is_empty() or not bburn.is_empty()):
		for o in burning + bburn:
			o.burn = 0.0
		burning = []
		bburn = []
		toast.emit("Yağmur yangını söndürdü.", false)

func start_wildfire() -> void:
	var f := fire()
	var c := res.filter(func(o): return o.k == "tree" and o.amt > 0 and d2(o.i, o.j, f.i, f.j) > 14 * 14 and d2(o.i, o.j, f.i, f.j) < 34 * 34)
	if c.is_empty():
		return
	var o: Dictionary = c[randi() % c.size()]
	o.burn = 14.0
	burning.append(o)
	at_hint = Vector2(o.i + 0.5, o.j + 0.5)
	toast.emit("Yıldırım düştü, orman yanıyor! Köye yaklaşırsa köylüler söndürmeye koşar.", true)

func fire_tick() -> void:
	Sel.tik(self)
	for o in burning.duplicate():
		o.burn -= 0.5
		if burning.size() < 40 and randf() < 0.14:
			var dv: Vector2i = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(2, 0), Vector2i(0, 2)][randi() % 10]
			var i: int = o.i + dv.x
			var j: int = o.j + dv.y
			if inb(i, j):
				var n = res_at[j * N + i]
				if n != null and n.k == "tree" and n.amt > 0 and n.get("burn", 0.0) <= 0.0:
					n.burn = 14.0
					burning.append(n)
				var b = bld_at[j * N + i]
				if b != null and b.k != "fire" and b.k != "road" and b.k != "kopru" and b.k != "iskele" and b.k != "sepet" and b.k != "grave" and b.k != "bahce" and not Sus.sus_mu(b.k) and not WALLS.has(b.k) and b.get("burn", 0.0) <= 0.0 and randf() < 0.5:
					b.burn = 20.0
					bburn.append(b)
					say("%s alev aldı! Söndürün!" % bname(b), true, b.i + 0.5, b.j + 0.5)
		if o.burn <= 0.0:
			o.burn = 0.0
			o.amt = 0
			o.rg = -6
			o.burnt = true
			o.cl = 0
			burning.erase(o)
	for b in bburn.duplicate():
		b.burn -= 0.5
		if b.burn <= 0.0:
			bburn.erase(b)
			if b.k == "field":
				b.stage = "empty"
				b.g = 0.0
				for v in vil:   # yanan tarladan hasat alınmasın
					if v.job != null and v.job.type == "farm" and v.job.b == b:
						release(v)
						v.job = null
				say("Tarla yandı, ekin kül oldu.", true, b.i + 0.5, b.j + 0.5)
			elif bld.has(b):
				say("%s yanıp kül oldu!" % bname(b), true, b.i + 0.5, b.j + 0.5)
				remove_bld(b)
				stats.burnt = stats.get("burnt", 0) + 1

func try_douse(v: Dictionary) -> bool:
	var f := fire()
	var tg: Array = bburn.duplicate()
	for o in burning:
		if d2(o.i, o.j, f.i, f.j) < 18 * 18 or bld.any(func(b): return absi(b.i - o.i) <= 3 and absi(b.j - o.j) <= 3):
			tg.append(o)
	if tg.is_empty() or vil.filter(func(o): return o.job != null and o.job.type == "douse").size() >= 8:
		return false
	tg.sort_custom(func(a, b): return d2(a.i, a.j, v.x, v.y) < d2(b.i, b.j, v.x, v.y))
	for o in tg.slice(0, 3):
		for dv in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1), Vector2i(1, 0), Vector2i(0, 1)]:
			if walk(o.i + dv.x, o.j + dv.y) and go_to(v, o.i + dv.x, o.j + dv.y):
				v.job = {"type": "douse", "o": o, "ph": "go"}
				return true
	return false

func mammoth_migration() -> void:
	var f := fire()
	var a := 0.0
	var sx := 0.0
	var sy := 0.0
	var ok := false
	for k in 16:
		a = randf() * TAU
		sx = clampf(f.i + cos(a) * (42 - k), 3, N - 4)
		sy = clampf(f.j + sin(a) * (42 - k), 3, N - 4)
		if walk(floori(sx), floori(sy)):
			ok = true
			break
	if not ok:
		return
	var tx: float = f.i - cos(a) * 42 + (randf() - 0.5) * 20
	var ty: float = f.j - sin(a) * 42 + (randf() - 0.5) * 20
	var n := 4 + randi() % 3
	for k in n:
		var q := land_near(sx, sy, 3.0, func() -> float: return randf())
		var m := _wild("mammoth", q.x, q.y)
		m.mig = Vector2(clampf(tx, 2, N - 3), clampf(ty, 2, N - 3))
		wild.append(m)
	at_hint = Vector2(sx, sy)
	toast.emit("%d mamutluk bir sürü göç ediyor ve köyün yakınından geçecek: büyük av fırsatı!" % n, false)

# ---------------- inanç ve kültür ----------------
func try_bury(v: Dictionary) -> bool:
	var gs := bld.filter(func(b): return b.k == "grave" and b.done)
	if gs.is_empty():
		return false
	for bd in bodies:
		if bd.cl:
			continue
		gs.sort_custom(func(a, b): return d2(a.i, a.j, bd.x, bd.y) < d2(b.i, b.j, bd.x, bd.y))
		if go_to(v, floori(bd.x), floori(bd.y)):
			bd.cl = true
			v.job = {"type": "bury", "body": bd, "g": gs[0], "ph": "go"}
			return true
	return false

func _pending_rit() -> String:
	if rit_q != "":
		return rit_q
	for v in vil:
		if v.job != null and v.job.type == "shaman" and str(v.job.get("rit", "")) != "":
			return v.job.rit
	return ""

func try_shaman(v: Dictionary) -> bool:
	var hs := bld.filter(func(b): return b.k == "shaman" and b.done)
	if hs.is_empty():
		return false
	hs.sort_custom(func(a, b): return d2(a.i, a.j, v.x, v.y) < d2(b.i, b.j, v.x, v.y))
	if go_to(v, hs[0].i, hs[0].j):
		var rk := rit_q
		rit_q = ""
		v.job = {"type": "shaman", "b": hs[0], "rit": rk, "ph": "go"}
		return true
	return false

func ritual_why(k: String) -> String:
	if count("shaman") == 0:
		return "şaman çadırı yok"
	if not vil.any(func(v): return v.role == "shaman"):
		return "önce bir şaman ata (+ İşçi)"
	if rit_q != "" or vil.any(func(v): return v.job != null and v.job.type == "shaman" and v.job.rit != ""):
		return "şaman başka bir ritüelle meşgul"
	if rit_cd.get(k, -1) > day:
		return "%d gün sonra yeniden yapılabilir" % (rit_cd[k] - day)
	var R: Dictionary = RITUALS[k]
	if age < int(R.get("age", 0)):
		return "sonraki çağda açılır"
	if sofra() < R.f or st.w < int(R.get("w", 0)) or st.s < int(R.get("s", 0)) or kp < int(R.get("kp", 0)):
		return rit_cost(k) + " gerek"
	if k == "yagmur" and season() == 3:
		return "kışın yağmur duası tutmaz"
	if k == "sifa" and not vil.any(func(v): return v.sick):
		return "hasta yok"
	return "ok"

## Masallar: bilgi başına 5 kültür. Cilalı Taş'tan sonra biriken bilginin üçte biri birden (8–40):
## geç oyunda bilgi boşta birikiyordu (2000 günlük ölçümde 700'ü geçti)
func masal_kp() -> int:
	return 8 if age < 2 else clampi(kp / 3, 8, 40)

## şaman kartı ve Gelenekler'deki bedel yazısı (masalın bedeli bilgiye göre değişir)
func rit_cost_now(k: String) -> String:
	return "%d bilgi" % masal_kp() if k == "masal" else rit_cost(k)

func rit_gap(k: String) -> int:
	# Cilalı Taş'tan sonra biriken bilgi masallarla kültüre döner
	return gs(3 if k == "masal" and age >= 2 else 8)

func order_ritual(k: String) -> String:
	var why := ritual_why(k)
	if why != "ok":
		return why
	var R: Dictionary = RITUALS[k]
	sofra_al(R.f)
	st.w -= int(R.get("w", 0))
	st.s -= int(R.get("s", 0))
	var pk: int = masal_kp() if k == "masal" else int(R.get("kp", 0))
	kp -= pk
	rit_kp = pk
	rit_cd[k] = day + rit_gap(k)
	rit_q = k
	for v in vil:
		if v.role == "shaman" and (v.job == null or v.job.type != "shaman"):
			release(v)
			v.job = null
			v.cool = 0.0
	return "ok"

func do_ritual(k: String, v: Dictionary) -> void:
	qc_add("rit")
	for rv in vil:
		rv.str = maxf(0.0, float(rv.get("str", 0.0)) - 15.0)   # tören gönülleri ferahlatır
	cult += 5.0 if k == "ata" else 2.0
	vlog(v, "%s yaptı." % RITUALS[k].n)
	match k:
		"yagmur":
			set_weather("rain", gs(2))
			say("%s yağmur duası etti; gökyüzü karardı." % v.name, false, v.x, v.y)
		"av":
			buffs.av = day + gs(3)
			say("%s av büyüsü yaptı: avcılar %d gün hızlı." % [v.name, gs(3)], false, v.x, v.y)
		"sifa":
			for o in vil:
				if o.sick:
					o.sick = 0
					o.sick_d = 0
					vlog(o, "Şifa töreninde iyileşti.")
					break
			buffs.sifa = day + gs(3)
			say("%s şifa töreni yaptı." % v.name, false, v.x, v.y)
		"ata":
			add_mood(6, 5)
			gain_kp(1, "atalara saygı töreni")
			say("%s atalara saygı töreni yaptı." % v.name, false, v.x, v.y)
		"solen":
			cult += 18.0
			var balli := int(st.bl) >= 5
			if balli:
				st.bl = int(st.bl) - 5
			add_mood(12 if balli else 8, 5)
			for t in tribes:
				if t.met:
					tribe_rel(t, 5)
			say("Büyük şölen: bütün kabile ocağın başında. %s" % ("Ballı ekmek dağıtıldı, komşular da geldi." if balli else "Komşular da davet edildi."), false, v.x, v.y)
		"masal":
			cult += 5.0 * rit_kp - 2.0
			say("%s kış masallarını anlattı; çocuklar ezberledi (+%d kültür)." % [v.name, 5 * rit_kp], false, v.x, v.y)
		"tas":
			cult += 38.0
			gain_kp(1, "taş dikme töreni")
			say("%s taş dikme törenini yönetti. Taşlar yüzyıllarca duracak." % v.name, false, v.x, v.y)

func culture_day() -> void:
	for sp in specs:
		if not sp.found:
			continue
		match sp.spk:
			"cave":
				if sp.done:
					cult += 1.0 * GU
			"ochre":
				cult += 0.5 * GU
	if exped != null and day >= int(exped.ret):
		exped_return()
	Ime.gun(self)
	cult += (mini(5, count("menhir")) * 1.0 + count("totem") * 0.5 + (3.0 if count("anit") > 0 else 0.0) + 0.1 * Ara.etki(self, "boya")) * GU
	if not stats.has("cgun"):
		stats.cgun = []
	stats.cgun.append(snappedf(cult, 0.1))   # son günlerin kültürü: zafere kalan gün tahmini
	if stats.cgun.size() > 11:
		stats.cgun.pop_front()
	if int(stats.get("cwin", 0)) == 0 and cult >= CULT_WIN and age >= 4 and scen == "":
		stats.cwin = 1
		toast.emit("Kabilenin kültürü efsane oldu: %d kültür! Kültür zaferi." % CULT_WIN, false)
	# çok eski ölüler toprağa karışır
	bodies = bodies.filter(func(bd): return day - bd.d < gs(8) or bd.cl)

# ---------------- köylüler arası: günlük, dostluk, küslük ----------------
func vlog(v: Dictionary, txt: String) -> void:
	if not v.has("log"):
		return
	v.log.append([day, txt])
	if v.log.size() > 14:
		v.log.pop_front()

func vil_by_id(id: int):
	for v in vil:
		if v.get("id", -1) == id:
			return v
	return null

func rel_set(a: Dictionary, b: Dictionary, val: int) -> void:
	a.rel[str(b.id)] = val
	b.rel[str(a.id)] = val

func rel_add(a: Dictionary, b: Dictionary, n: int) -> void:
	if a == b:
		return
	var r0: int = a.rel.get(str(b.id), 0)
	var r1 := clampi(r0 + n, -100, 100)
	rel_set(a, b, r1)
	if r0 < FRIEND and r1 >= FRIEND:
		vlog(a, "%s ile dost oldu." % b.name)
		vlog(b, "%s ile dost oldu." % a.name)
		say("%s ile %s dost oldu." % [a.name, b.name], false, a.x, a.y)
	elif r0 > RIVAL and r1 <= RIVAL:
		vlog(a, "%s ile küstü." % b.name)
		vlog(b, "%s ile küstü." % a.name)
		say("%s ile %s birbirine küstü." % [a.name, b.name], false, a.x, a.y)

func friends_of(v: Dictionary) -> Array:
	var out: Array = []
	for k in v.rel:
		if v.rel[k] >= FRIEND:
			var o = vil_by_id(int(k))
			if o != null:
				out.append(o)
	return out

func rivals_of(v: Dictionary) -> Array:
	var out: Array = []
	for k in v.rel:
		if v.rel[k] <= RIVAL:
			var o = vil_by_id(int(k))
			if o != null:
				out.append(o)
	return out

func social_hap(v: Dictionary) -> float:
	var f := 0
	var r := 0
	for q in v.rel.values():
		if q >= FRIEND:
			f += 1
		elif q <= RIVAL:
			r += 1
	return mini(f, 2) * 3.0 - mini(r, 2) * 4.0 - (12.0 if v.get("gr", -1) > day else 0.0)

func rival_pair() -> Array:
	for v in vil:
		for k in v.rel:
			if v.rel[k] <= -60:
				var o = vil_by_id(int(k))
				if o != null:
					return [v, o]
	return []

func social_day() -> void:
	# her köylü bugün birkaç kişiyle vakit geçirdi: çoğu zaman yakınlaşır, bazen tartışır
	if vil.size() < 2:
		return
	var by := {}   # görev → köylüler
	for v in vil:
		if not by.has(v.role):
			by[v.role] = []
		by[v.role].append(v)
	for v in vil:
		var mates: Array = []
		if v.role != "":
			mates = by[v.role].duplicate()
			mates.remove_at(mates.find(v))
		var others: Array = []
		if not mates.is_empty():
			others.append(mates[randi() % mates.size()])
		others.append(vil[randi() % vil.size()])
		for o in others:
			if o == v:
				continue
			var hv: bool = v.tr == "huysuz" or o.tr == "huysuz"
			if randf() < (0.13 if hv else 0.06):
				rel_add(v, o, -(14 + randi() % 10))
				vlog(v, "%s ile tartıştı." % o.name)
				continue
			var n := 3 + randi() % 4
			if hv:
				n -= 3
			if v.tr == "neseli" or o.tr == "neseli":
				n += 2
			if v.tr != "" and v.tr == o.tr:
				n += 2
			rel_add(v, o, n)

var _soc_i := 0

func social_tick() -> void:
	# yakında çalışan dost işi hızlandırır, küs olduğu biri yavaşlatır
	var ids := {}
	for v in vil:
		ids[str(v.id)] = v
	_soc_i = (_soc_i + 1) % 8   # her çağrıda köyün sekizde biri: herkes 2 saniyede bir, iş tek adıma yığılmaz
	for n in range(_soc_i, vil.size(), 8):
		var v: Dictionary = vil[n]
		var sf := 1.0
		var rel: Dictionary = v.rel
		for k in rel:
			var r: int = rel[k]
			if r > RIVAL and r < FRIEND:
				continue
			var o = ids.get(k)
			if o == null or d2(o.x, o.y, v.x, v.y) > 16:
				continue
			if r <= RIVAL:
				sf = 0.9
				break
			sf = 1.1
		v.sf = sf

func near_water(i: int, j: int) -> bool:
	for a in range(-1, 2):
		for b in range(-1, 2):
			if is_water(i + a, j + b):
				return true
	return false

func wolves_active() -> bool:
	return wolves.any(func(w): return not w.leave)

func lvl(v: Dictionary, k: String) -> int:
	return mini(5, int(floor(sqrt(float(v.xp.get(k, 0)) / 3.0))))

## İşin süresi (sn). e: 90 saniyelik günün emeği, r: kaç kat uzayacağı. İşe giderken yolda geçen süre (job.yl) de sayılır ki
## yol + emek birlikte r katına çıksın; yon 2: gidip yükle dönülen iş
func emek(v: Dictionary, e: float, r := SF, yon := 1.0) -> float:
	var y: float = v.job.get("yl", 0.0)
	v.job.yl = 0.0
	return e * r + (r - 1.0) * yon * y

## yapı işinde ilerleme hızı: kalan emek (kal) ve yolun payı SF katına çıkar
func insa_hizi(v: Dictionary, kal: float) -> float:
	var y: float = v.job.get("yl", 0.0)
	v.job.yl = 0.0
	var e := maxf(0.05, kal / mult(v, "build"))
	return e / (e * SF + (SF - 1.0) * y)

## seferi çoğalan işte (yük azaldı) beceri günde yine eskisi kadar artar; r: bu seferin uzunluğu
func xp_sefer(v: Dictionary, k: String, r := 1.0) -> void:
	if randf() * SF < r:
		xp_add(v, k)

func xp_add(v: Dictionary, k: String, n := 1) -> void:
	var before := lvl(v, k)
	# yaşlı bir usta varsa gençler o işi daha çabuk öğrenir
	if v.age < OLD_AGE and randf() < (1.0 if tore.has("saygi") else 0.5) and _elder_teach(k):
		n += 1
	v.xp[k] = v.xp.get(k, 0) + n
	var now := lvl(v, k)
	if now > before and now >= 2:
		toast.emit("%s %s becerisinde %d. seviyeye çıktı." % [v.name, SKN[k].to_lower(), now], false)
		vlog(v, "%s becerisinde %d. seviyeye çıktı." % [SKN[k], now])
	if now >= 4 and v.get("ti", "") == "" and TITLES.has(k):
		v.ti = k
		vlog(v, "\"%s\" unvanını aldı." % TITLES[k])
		say("%s artık %s! Bu işte daha da hızlı." % [v.name, TITLES[k]], false, v.x, v.y)
		gain_kp(1, "kabilenin yeni ustası")
		cult += 3.0

func mult(v: Dictionary, k: String) -> float:
	var tr: String = v.get("tr", "")
	var tm := 1.15 if tr == "caliskan" else (0.85 if tr == "tembel" else 1.0)
	if tr == "sifali" and k == "heal":
		tm = 1.6
	if v.get("ti", "") == k:
		tm *= 1.1
	if age >= 4:
		tm *= 1.1   # Tunç Çağı: zanaatkârlar
	if k == "hunt":
		tm *= (1.2 if faith == "ayi" else (0.85 if faith == "toprak" else 1.0)) * (1.3 if buffs.get("av", -1) >= day else 1.0) * (1.15 if tech.has("okucu") else 1.0)
	elif k == "gather":
		tm *= 1.3 if buffs.get("top", -1) >= day else 1.0
	elif k == "farm":
		tm *= 0.9 if faith == "ayi" else 1.0
	elif k == "build" and faith == "kartal":
		tm *= 1.15
	if TRAD_K.has(k):
		tm *= 1.0 + 0.08 * trad_lv(TRAD_K[k])   # gelenek
	if not arayis.kad.is_empty():
		tm *= Ara.kat(self, k)
	if k == "hunt" or k == "fish":
		tm *= 1.15 if tore.has("avpayi") else (0.92 if tore.has("ortak") else 1.0)
	tm *= chief_mult(k)
	if not saga.perk.is_empty():
		if k == "farm" and saga.perk.has("kul"):
			tm *= 1.1
		elif k == "herd" and saga.perk.has("coban"):
			tm *= 1.15
		tm *= (1.06 if (k == "hunt" and saga.perk.has("avci")) or (k == "farm" and saga.perk.has("bereket")) else (1.1 if k == "fish" and saga.perk.has("gol") else 1.0)) * (1.03 if saga.perk.has("dokum") else 1.0)
	if imece.tap.get("ev", 0) >= 3:
		tm *= 1.03   # dikilitaşlar
	if int(v.get("insp", -1)) == day:
		tm *= 2.0   # ilham
	var old_k := 0.85
	if v.age >= 55:
		old_k = 1.0 if tore.has("herkes") else (0.75 if tore.has("saygi") else 0.85)
	return tm * v.get("sf", 1.0) * (1.0 + 0.1 * lvl(v, k)) * (1.1 if v.hap > 70 else (0.8 if v.hap < 30 else 1.0)) * (old_k if v.age >= 55 else 1.0) * tool_mult()

func best_skill(v: Dictionary) -> String:
	var b := ""
	var bl := 0
	for k in SKN:
		var l := lvl(v, k)
		if l > bl:
			bl = l
			b = k
	return "%s %d" % [SKN[b], bl] if b != "" else "henüz beceri yok"

static func mood_word(h: float) -> String:
	if h >= 75: return "çok mutlu"
	if h >= 55: return "mutlu"
	if h >= 35: return "durgun"
	if h >= 15: return "mutsuz"
	return "çok mutsuz"

func avg_hap() -> float:
	if vil.is_empty():
		return 0.0
	var s := 0.0
	for v in vil:
		s += v.hap
	return s / vil.size()

func role_def(k: String) -> Dictionary:
	for R in ROLES:
		if R.k == k:
			return R
	return {}

func slots(r: String) -> int:
	var R := role_def(r)
	return R.per * count(R.need) if R.has("need") else 99

func adults() -> Array:
	return vil.filter(func(v): return not v.child)

func free_count() -> int:
	return adults().filter(func(v): return v.role == "").size()

## bu işe verilebilecek boştakiler: ağır işe yaşlı gitmez (köyde genç yetişkin hiç yoksa o da gider)
func bos_uygun(r: String) -> Array:
	var y := adults()
	var c := y.filter(func(v): return v.role == "")
	if HEAVY.has(r) and y.any(func(o): return not o.get("ol", false)):
		c = c.filter(func(o): return not o.get("ol", false))
	return c

## işe bir kişi daha: olduysa "", olmadıysa oyuncuya söylenecek neden
func ise_al(r: String) -> String:
	var R := role_def(r)
	var n := vil.filter(func(v): return v.role == r).size()
	if n >= slots(r):
		var yolda: bool = bld.any(func(b): return b.k == R.need and not b.done)
		return "%s kuruluyor: iş, bitince açılır." % BD[R.need].name if yolda else "Daha fazla %s için %s kur." % [R.name.to_lower(), BD[R.need].name.to_lower()]
	if bos_uygun(r).is_empty():
		var b := adults().filter(func(v): return v.role == "")
		if b.is_empty():
			return "Serbest köylü yok. Önce başka bir işten al."
		return ("Boşta yalnız %s var; yaşlı olduğu için ağır iş yapamaz." % b[0].name if b.size() == 1 else "Boştakilerin hepsi yaşlı, ağır iş yapamazlar.") + " Başka bir işten birini al."
	want[r] = maxi(int(want.get(r, 0)), n + 1)
	assign_roles()
	jobs_changed.emit()
	return ""

func assign_roles() -> void:
	for R in ROLES:
		want[R.k] = mini(want.get(R.k, 0), slots(R.k))
	var cnt := {}
	for R in ROLES:
		cnt[R.k] = 0
	for v in vil:
		if v.child:
			v.role = ""
			continue
		if v.role != "" and cnt[v.role] < want[v.role]:
			cnt[v.role] += 1
		elif v.role != "":
			v.role = ""
	for R in ROLES:
		while cnt[R.k] < want[R.k]:
			var c := bos_uygun(R.k)   # yaşlanıp ağır işi bırakan köylü aynı işe geri verilmez
			if c.is_empty():
				break
			var sk: String = SKILL[R.k]
			var hv: bool = HEAVY.has(R.k)
			# ağır işe yaşlı en son; hafif işte yaşlının önceliği var: gençler ağır işe kalsın
			var pu := func(o) -> float: return lvl(o, sk) + ((-99.0 if hv else 1.5) if o.age >= OLD_AGE else 0.0)
			c.sort_custom(func(a, b): return pu.call(a) > pu.call(b))
			c[0].role = R.k
			cnt[R.k] += 1


# ---------------- dünya ----------------
static func rng_from(s: int) -> Callable:
	var state := [s]
	return func() -> float:
		state[0] = (state[0] * 16807) % 2147483647
		return float(state[0] - 1) / 2147483646.0

static func make_noise(r: Callable) -> Callable:
	var g := PackedFloat32Array()
	for i in 4096:
		g.append(r.call())
	return func(x: float, y: float, sc: float) -> float:
		x /= sc
		y /= sc
		var xi := floori(x)
		var yi := floori(y)
		var xf := x - xi
		var yf := y - yi
		var sx := xf * xf * (3.0 - 2.0 * xf)
		var sy := yf * yf * (3.0 - 2.0 * yf)
		var a := g[posmod(xi, 64) * 64 + posmod(yi, 64)]
		var b := g[posmod(xi + 1, 64) * 64 + posmod(yi, 64)]
		var c := g[posmod(xi, 64) * 64 + posmod(yi + 1, 64)]
		var d := g[posmod(xi + 1, 64) * 64 + posmod(yi + 1, 64)]
		return (a * (1 - sx) + b * sx) * (1 - sy) + (c * (1 - sx) + d * sx) * sy

func gen_world(sd: int) -> void:
	var M: Dictionary = MAPS.get(mtype, MAPS.vadi)
	var r := rng_from(sd)
	var n1 := make_noise(r)
	var n2 := make_noise(r)
	var n3 := make_noise(r)
	var n4 := make_noise(r)
	var c := N / 2.0
	tiles = []
	for j in N:
		for i in N:
			var d := Vector2(i - c, j - c).length()
			var e: float = n1.call(i, j, 7.0) * 0.5 + n2.call(i, j, 3.0) * 0.2 + n4.call(i + 300, j + 300, 18.0) * 0.3
			if d < 7:
				e += 0.3 * (1 - d / 7.0)
			tiles.append({"t": "w" if e < (M.w if gv < 2 else M.w - 0.07) else "g", "n": n3.call(i, j, 1.6), "e": e})
	if gv >= 2:
		_drop_ponds(14)
		_gen_river(r, n2)
		_gen_hills(r, n1)
	for j in N:
		for i in N:
			var tt := T(i, j)
			if tt.t != "g":
				continue
			for a in range(-1, 2):
				for b in range(-1, 2):
					if is_water(i + a, j + b):
						tt.t = "s"
	for j in N:
		for i in N:
			if T(i, j).t == "g" and Vector2(i - c, j - c).length() < 2.3:
				T(i, j).t = "d"
	shore = []
	for j in N:
		for i in N:
			if is_water(i, j):
				continue
			for dv: Vector2i in DIRS4:
				if is_water(i + dv.x, j + dv.y):
					shore.append({"i": i, "j": j, "wa": dv.x, "wb": dv.y})
					break
	wd = PackedFloat32Array()
	wd.resize(N * N)
	var q: Array[int] = []
	for j in N:
		for i in N:
			if is_water(i, j):
				wd[j * N + i] = 99.0
			else:
				wd[j * N + i] = 0.0
				q.append(j * N + i)
	var h := 0
	while h < q.size():
		var n := q[h]
		h += 1
		var x := n % N
		var y := n / N
		for dv: Vector2i in DIRS4:
			if inb(x + dv.x, y + dv.y):
				var m := (y + dv.y) * N + x + dv.x
				if wd[m] > wd[n] + 1:
					wd[m] = wd[n] + 1
					q.append(m)
	res = []
	res_at = []
	res_at.resize(N * N)
	var add := func(k: String, i: int, j: int) -> void:
		if res_at[j * N + i] != null:
			return
		var mx := 12 if k == "tree" else (20 if k == "rock" else 6)
		var o := {"k": k, "i": i, "j": j, "amt": mx, "max": mx, "pri": false, "sz": 0.85 + r.call() * 0.35, "v": 0 if r.call() < 0.55 else 1, "cl": 0, "rg": 0, "bad": 0.0}
		res.append(o)
		res_at[j * N + i] = o
	for j in range(1, N - 1):
		for i in range(1, N - 1):
			var tt := T(i, j)
			var d := Vector2(i - c, j - c).length()
			if tt.t != "g" or d < 3.2:
				continue
			var f: float = n4.call(i, j, 4.5)
			if tt.get("hl", false):
				if r.call() < 0.22:
					add.call("rock", i, j)
				elif r.call() < 0.05:
					add.call("tree", i, j)
				continue
			if f > M.tt and r.call() < M.tp:
				add.call("tree", i, j)
			elif tt.e > M.rt and r.call() < M.rp:
				add.call("rock", i, j)
			elif r.call() < M.ts:
				add.call("tree", i, j)
			elif r.call() < (0.09 if f > 0.45 else 0.04) * M.bm:
				add.call("bush", i, j)
	for spec in [["rock", 4, 4.0, 8.0], ["bush", 9, 3.5, 8.0], ["tree", 8, 4.0, 7.0]]:
		var left: int = spec[1]
		var tries := 0
		while left > 0 and tries < 400:
			tries += 1
			var a: float = r.call() * TAU
			var dd: float = spec[2] + r.call() * (spec[3] - spec[2])
			var i := roundi(c + cos(a) * dd)
			var j := roundi(c + sin(a) * dd)
			if inb(i, j) and T(i, j).t == "g" and res_at[j * N + i] == null:
				add.call(spec[0], i, j)
				left -= 1
	res_k = {"tree": [], "rock": [], "bush": []}
	for o in res:
		res_k[o.k].append(o)
		if o.k == "bush":   # bazı çalılar yabani ekindir (yerine göre hep aynı: eski kayıtlarda da çıkar)
			var yh: int = absi((o.i * 83492791) ^ (o.j * 29349667) ^ (seed * 7919)) >> 3
			for e in ["bugday", "mercimek", "arpa"]:
				if yh % int(EKIN[e].yb) == (12 if e == "mercimek" else 1):
					o.to = e
					break
	specs = []
	spec_at = {}
	for k in ["cave", "cave", "ruin", "ruin", "ochre", "salt", "obsidian", "copper"]:
		for tries in 300:
			var a: float = r.call() * TAU
			var dd: float = 22.0 + r.call() * (30.0 if gv < 2 else 60.0)
			var i := roundi(c + cos(a) * dd)
			var j := roundi(c + sin(a) * dd)
			if inb(i, j) and T(i, j).t == "g" and res_at[j * N + i] == null and not spec_at.has(j * N + i):
				var sp := {"spk": k, "i": i, "j": j, "found": false, "done": false}
				specs.append(sp)
				spec_at[j * N + i] = sp
				break


# tek parça akarsu: bir kenardan öbür kenara kıvrılarak akar, köye 14-24 kare uzaktan geçer
func _gen_river(r: Callable, nz: Callable) -> void:
	var c := N / 2.0
	var horiz: bool = r.call() < 0.5
	rflow = Vector2(0.894, 0.447) if horiz else Vector2(-0.894, 0.447)
	var side := 1.0 if r.call() < 0.5 else -1.0
	var off: float = side * (15.0 + r.call() * 8.0)
	var ph: float = r.call() * TAU
	var amp: float = 6.0 + r.call() * 6.0
	var fords := []
	var fk := 20 + int(r.call() * 15)
	while fk < N - 10:
		fords.append(fk)
		fk += 35 + int(r.call() * 25)
	var ph2: float = r.call() * TAU if gv >= 3 else 0.0
	for u in N:
		var w: float = 1.2 + nz.call(u, 7, 9.0) * 1.6        # yarı genişlik
		var mid: float = c + off + sin(u / 23.0 + ph) * amp + (nz.call(u, 50, 14.0) - 0.5) * 10.0
		if gv >= 3:
			# sürüm 3: daha sık kıvrılır, yer yer genişler
			mid += sin(u / 8.5 + ph2) * 3.2
			w = 1.0 + nz.call(u, 7, 7.0) * 2.4
		var ford := fords.any(func(f): return absi(u - f) <= 1)
		for k in range(floori(mid - w), ceili(mid + w) + 1):
			var i: int = u if horiz else k
			var j: int = k if horiz else u
			if not inb(i, j):
				continue
			# köyün çevresine girmesin
			if Vector2(i - c, j - c).length() < 11.0:
				continue
			T(i, j).t = "g" if ford else "w"
			if ford:
				T(i, j).fd = true
			else:
				T(i, j).rv = true

# küçük göletleri kurut: harita her yerde göl gibi durmasın, büyük göller kalır
func _drop_ponds(minsz: int) -> void:
	var mark := PackedByteArray()
	mark.resize(N * N)
	for q0 in N * N:
		if mark[q0] == 1 or tiles[q0].t != "w":
			continue
		var comp: Array[int] = [q0]
		mark[q0] = 1
		var h := 0
		while h < comp.size():
			var q := comp[h]
			h += 1
			for dv: Vector2i in DIRS4:
				var x := q % N + dv.x
				var y := q / N + dv.y
				if x >= 0 and y >= 0 and x < N and y < N:
					var m := y * N + x
					if mark[m] == 0 and tiles[m].t == "w":
						mark[m] = 1
						comp.append(m)
		if comp.size() < minsz:
			for q in comp:
				tiles[q].t = "g"

# kayalık tepeler: köyden uzakta, yürümek yavaş, üstüne yapı kurulmaz, bol taş
func _gen_hills(r: Callable, nz: Callable) -> void:
	var c := N / 2.0
	for j in N:
		for i in N:
			var tt := T(i, j)
			if tt.t != "g" or tt.get("fd", false):
				continue
			var d := Vector2(i - c, j - c).length()
			if d < 24.0:
				continue
			var h: float = nz.call(i + 900, j + 900, 11.0)
			if h > 0.71 - minf(0.05, (d - 24.0) / 600.0):
				tt.hl = true

func fresh_game() -> void:
	sonuk_d = -1
	lapa = 0.0
	seed = int(Time.get_unix_time_from_system() * 1000.0) % 2147483000 + 1
	if seed_override > 0:
		seed = seed_override
		seed_override = 0
	N = NEW_N
	gv = 3
	t = DAY * 0.25
	day = 0
	st = {"w": 40, "s": 8, "f": 30, "p": 0, "h": 0, "b": 0, "fl": 0, "t": 0, "c": 0, "cu": 0, "sn": 0, "ar": 0, "wa": 25, "bl": 0, "fi": 0, "li": 0, "yu": 0, "kc": 0, "yk": 15, "ot": 0, "ta": 0, "un": 0, "hd": 0, "et": 0, "ke": 0, "ok": 0, "sm": 0, "tz": 0, "km": 0, "bk": 0, "tn": 0, "ab": 0, "to_arpa": 6}
	want = {"wood": 1, "stone": 0, "gather": 1, "water": 1, "farm": 0, "hunt": 0, "fish": 0, "potter": 0, "tool": 0, "tailor": 0, "heal": 0, "herd": 0}
	_reset_p3()
	_reset_p4()
	_reset_p5()
	_reset_p6()
	speed = HIZLI
	name_idx = 0
	ad_k = {}
	alis = -1.0
	over = false
	first = {}
	food_today = {}
	food_yest = {"berry": 1}
	bld = []
	vil = []
	deer = []
	herds = []
	wolves = []
	weather = null
	wolf_roll = -1
	gen_world(seed)
	bld_at = []
	bld_at.resize(N * N)
	_wdirty = true
	var c := N / 2
	seen = PackedByteArray()
	seen.resize(N * N)
	fog_new = []
	fog_ver += 1
	fog_full = true
	exped = null
	snow = 0.0
	wet = 0.0
	prio = {"build": 1, "water": 1, "food": 1, "wood": 1, "stone": 1}
	zones = []
	zone_rebuild()
	reveal(c + 0.5, c + 0.5, 15)
	add_bld("fire", c, c, true)
	add_bld("hut", c + 2, c - 1, true)
	Sifa.ser(self)
	Yem.ser(self)
	var ks := SKN.keys()
	vid_next = 1
	for k in 5:
		var v := add_vil(c + 0.5 + cos(k * 1.3) * 1.4, c + 0.5 + sin(k * 1.3) * 1.4)
		vlog(v, "Kabilenin ilk ateşini yakanlardandı.")
		for n in 2:
			var s: String = ks[randi() % ks.size()]
			v.xp[s] = v.xp.get(s, 0) + 3 + randi() % 10
	# altıncı kişi kabilenin yaşlısı: bildiklerini gençlere öğretir, ağır işe gitmez
	var yasli := add_vil(c + 0.5 + cos(6.5) * 1.6, c + 0.5 + sin(6.5) * 1.6)
	Kisi.yaslandir(self, yasli, 57.0 + randf() * 1.5)
	vlog(yasli, "Kabileyi buraya getiren yolu o biliyordu.")
	spawn_herds(rng_from(seed + 7))
	spawn_wild(rng_from(seed + 11))
	tribes = []
	if gv >= 2:
		gen_tribes(rng_from(seed + 13))
	assign_roles()
	ad = Oyku.ADLAR[seed % Oyku.ADLAR.size()]
	gok = {}
	Oyku.basla(self)

func _reset_p6() -> void:
	story = []
	saga = Saga.bos()
	imece = Ime.bos()
	engel = {}
	marks = []
	great_reset()
	sinav = Sinav.bos()
	arayis = Ara.bos()
	istek = Ist.bos()
	event = null
	last_event = 0
	moods = []
	trader = null
	caravans = []
	trw = null
	trader_next = gs(12 + randi() % 4)
	arrows = []
	gear = []
	tw = 0.0
	won = false
	stats = {"deaths": 0, "raids": 0, "trades": 0, "imm": 0, "maxpop": 5, "big": 0}
	lost = false
	hist = []
	daily_key = ""
	daily_g = 0
	pack = false

func _reset_p5() -> void:
	goals_done = []
	quests = []
	qc = {}
	mgr = {"on": false, "f": "denge"}
	goal_t = 0.0
	last_death = -99

func _reset_p4() -> void:
	wear = PackedFloat32Array()
	wear.resize(N * N)
	elog = []
	auto = {"wood": {"on": false, "thr": 40}, "stone": {"on": false, "thr": 20}, "food": {"on": false, "thr": 40}, "water": {"on": false, "thr": 20}, "winter": {"on": false}}
	water_src = {}
	bodies = []
	fest_day = -1
	dugun = {}
	sel = {}
	sel_k = {}
	sel_ver += 1
	kardan = []
	rit_q = ""
	rit_cd = {}
	prep = {}
	prep_cd = -1
	epic = {}
	buffs = {}
	faith = ""
	faith_ask = false
	cult = 0.0
	hunt_p = 0.0
	burning = []
	bburn = []
	camp_ruin = null
	camp = null
	campers = []
	alarm = false
	horde_at = -1
	horde_on = false
	auto_add = {}

## aramaların hatırladıkları önceki dünyaya aittir: yeni oyunda ve yüklemede silinir
## (kalırsa oyun saati geri döndüğü için kaynak araması onlarca gün "az önce baktım, yok" der)
func _onbellek_sil() -> void:
	_fn_bos = {}
	_pri_l = []
	_pri_t = -99.0
	_mv_t = -1.0
	_rb_src = null
	_rb_snt = -99.0
	fx = []
	fres = {}
	delik = {}
	balik_su = {}
	fg_next = 1

func _reset_p3() -> void:
	_onbellek_sil()
	kp = 0
	tech = {}
	age = 0
	tool_tier = 0
	tq = 0.0
	yig = []
	balik = {}
	anma = Anma.bos()
	ormk = {}
	agil_gun = -1
	kopek_ac = false
	wild = []
	wherds = []      # önceki oyunun sürü merkezleri kalmasın
	trad = {}
	tore = {}
	tore_next = gs(15)
	chief = -1
	chiefs = []
	succ = false
	_fr_day = -1     # şenlik halkası ve ateş başı önbelleği yeni oyunda/yüklemede yeniden kurulsun
	hearth_d = -1
	bears = []
	raiders = []
	dogs = []
	raid_at = -1
	raid_on = 0
	raid_killed = 0
	warned = {}
	first_b = {}

func spawn_herds(r: Callable) -> void:
	var c := N / 2.0
	var tries := 0
	while herds.size() < 7 + (N - 128) / 8 and tries < 3000:
		tries += 1
		var i := floori(r.call() * N)
		var j := floori(r.call() * N)
		var d := Vector2(i - c, j - c).length()
		if d < 9 or d > 40.0 * N / 128.0 or not walk(i, j):
			continue
		herds.append({"x": i + 0.5, "y": j + 0.5, "tm": 10.0})
		for k in 4:
			var q := land_near(i + 0.5, j + 0.5, 2.0, r)
			deer.append(_deer(q.x, q.y, herds.size() - 1))

func _deer(x: float, y: float, h: int) -> Dictionary:
	return {"x": x, "y": y, "h": h, "tx": null, "ty": null, "wait": randf() * 3, "face": 1, "an": 0.0}

func add_bld(k: String, i: int, j: int, done: bool) -> Dictionary:
	var b := {"k": k, "i": i, "j": j, "prog": BD[k].work if done else 0.0, "done": done, "stage": "empty", "g": 0.0, "cl": 0, "pri": false, "lv": 1, "up": false, "uprog": 0.0, "fert": Sel.VERIM if k == "field" and Sel.verimli(self, i, j) else 1.0, "rest": false, "wy": 45, "wet": false}
	if k == "tower":
		b.ok = KuleOk.ILK
	if k == "field":
		# tek karelik tarla (eski kayıtlar): 4 karelik parsel kadar verir. Yeni tarlalar place_field ile kurulur
		b.w = 1
		b.h = 1
		b.u = 1.0
		b.wk = BD[k].work
		b.cr = "arpa"   # istenen ekin
		b.ck = ""       # büyüyen ekin
		b.fg = fg_next
		fg_next += 1
	bld.append(b)
	bld_at[j * N + i] = b
	cell_dirty(i, j)
	_fr_day = -1   # şenlik dans yerleri yeniden hesaplansın
	if k == "forester" and done:
		Orm.kur(self)
	return b

# ---------------- tarla: boyunu oyuncu çizer ----------------
## Oyuncu dikdörtgen çizer; içi 2×2 (tek sayıda kenarda 3) karelik parsellere bölünür. Her parsel bld içinde ayrı
## kayıttır (ekim, büyüme, hasat, toprak verimi ayrı), `fg` ortak tarla numarası, `w`/`h` parselin boyu,
## `u` ürün birimi (kare / 4). Ürün, emek ve bedel alanla orantılı: 4 kare = eski tek tarla.
## Ekinler: her birinin tohumu ayrı (st içinde "to_<ekin>"). y ürün çarpanı, gt büyüme süresi çarpanı, so hasatta toprağın
## kaybı (eksi: güçlenir), dr kuraklıktan etkilenmez, ks kışın da büyür, lif 4 kareye deri; yb yabanisi haritada bulunur (sıklık)
const EKIN := {
	"arpa": {"n": "Arpa", "ta": true, "y": 1.0, "gt": 1.0, "so": 0.1, "dr": true, "yb": 9, "d": "Kuraklığa dayanır. Yabanisi doğada bulunur."},
	"bugday": {"n": "Buğday", "ta": true, "y": 1.3, "gt": 1.15, "so": 0.13, "yb": 22, "d": "En bol ürün; yavaş büyür, toprağı çok yorar. Yabanisi seyrektir."},
	"mercimek": {"n": "Mercimek", "y": 0.8, "gt": 1.0, "so": -0.08, "yb": 22, "d": "Az verir ama toprağı güçlendirir. Yabanisi seyrektir."},
	"cavdar": {"n": "Çavdar", "ta": true, "y": 0.95, "gt": 1.0, "so": 0.08, "ks": true, "d": "Kışın da ekilir ve büyür, donmaz. Tohumu tüccarda."},
	"keten": {"n": "Keten", "y": 0.35, "gt": 0.9, "so": 0.1, "lif": 2.0, "d": "Az yiyecek, 4 kareden 2 lif: Dokuma ile giysi olur. Tohumu tüccarda."},
	"pamuk": {"n": "Pamuk", "y": 0.0, "gt": 1.3, "so": 0.13, "lif": 6.0, "su": true, "yaz": true, "ag": 3, "d": "Yiyecek vermez; 4 kareden 6 lif. Yalnız bahar ve yazda ekilir, su kenarında ya da kuyu yakınında iyi büyür. Tohumu Bakır Çağı'nda tüccarda."},
}
const FIELD_MIN := 2
const FIELD_MAX := 16
var fg_next := 1
var lapa := 0.0   # bugünkü yemeğin lapa payı (zincir.gd)
var fres := {}   # tarlanın altında kalan ağaç/kaya/çalı (kare -> kaynak); tarla kalkınca geri gelir

func bld_cells(b: Dictionary) -> Array:
	var out := []
	for dj in int(b.get("h", 1)):
		for di in int(b.get("w", 1)):
			out.append(Vector2i(b.i + di, b.j + dj))
	return out

## binanın orta noktası (kare)
static func bld_mid(b: Dictionary) -> Vector2:
	return Vector2(b.i + int(b.get("w", 1)) * 0.5, b.j + int(b.get("h", 1)) * 0.5)

func work_of(b: Dictionary) -> float:
	return maxf(0.01, float(b.get("wk", BD[b.k].work)))

func field_u() -> int:
	var u := 0.0
	for b in bld:
		if b.k == "field" and b.done:
			u += float(b.u)
	return int(u + 0.001) if u >= 1.0 else ceili(u)

func field_group(fg: int) -> Array:
	return bld.filter(func(b): return b.k == "field" and b.fg == fg)

func field_rect(fg: int) -> Rect2i:
	var r := Rect2i()
	for b in field_group(fg):
		var q := Rect2i(b.i, b.j, b.w, b.h)
		r = q if r.size == Vector2i.ZERO else r.merge(q)
	return r

## bir parselin ekimine giden tohum
static func seed_need(b: Dictionary) -> int:
	return maxi(1, roundi(b.u))

func seeds(ek: String) -> int:
	return int(st.get("to_" + ek, 0))

func seeds_all() -> int:
	var n := 0
	for e in EKIN:
		n += seeds(e)
	return n

## elimize hiç geçti mi (seçim listesinde görünür)
static func bedel_yazi(c: Dictionary) -> String:
	return " + ".join(c.keys().map(func(r): return "%d %s" % [c[r], RESN[r]]))

func ekin_known(ek: String) -> bool:
	return ek == "arpa" or seeds(ek) > 0 or stats.get("tohum", {}).has(ek)

func add_seed(ek: String, n: int, nereden := "") -> void:
	st["to_" + ek] = mini(400, seeds(ek) + n)
	if not stats.has("tohum"):
		stats.tohum = {}
	if not stats.tohum.has(ek):
		stats.tohum[ek] = 1
		if ek != "arpa":
			toast.emit("Yeni tohum: %s%s. Tarla kartında Ekin'den seç." % [EKIN[ek].n.to_lower(), nereden], false)

## parsele şimdi ne ekilir: istenen ekin; tohumu yoksa elde en çok olan. Kışın yalnız çavdar. Ekilemiyorsa ""
func ekilecek(b: Dictionary) -> String:
	var n := seed_need(b)
	var kis := season() == 3
	var ist: String = b.get("cr", "arpa")
	if seeds(ist) >= n and (not kis or EKIN[ist].get("ks", false)) and not (season() == 2 and EKIN[ist].get("yaz", false)):
		return ist
	if kis:
		return ""
	var best := ""
	var bn := 0.0
	for e in EKIN:
		var k: float = seeds(e) * float(EKIN[e].y)
		if seeds(e) >= n and k > bn:
			bn = k
			best = e
	return best

func set_ekin(fg: int, ek: String) -> void:
	for b in field_group(fg):
		b.cr = ek

static func field_cost(n: int) -> int:
	return ceili(n * 2.5)

## 1 birimin (4 kare) bir hasadı
func grain_k() -> float:
	return (12.0 + (Agil.saban(self) if tech.has("saban") else 0.0)) * DK * (1.2 if faith == "toprak" else 1.0) * (1.1 if stats.get("seed", 0) else 1.0) * (1.1 if tech.has("takvim") else 1.0) * era_k("farm")   # saklanan yabancı tohum: hasat +%10

## kare tarlaya katılabilir mi: su, tepe, yapı engel; ağaç, çalı ve kaya temizlenir
func field_ok(i: int, j: int) -> bool:
	if not inb(i, j):
		return false
	var q := j * N + i
	return (seen.size() != N * N or seen[q] == 1) and not spec_at.has(q) and not Saga.iz_yakin(self, i, j) and (tribes.is_empty() or not tribe_near(i, j)) and T(i, j).t != "w" and not T(i, j).get("hl", false) and bld_at[q] == null

## yılda kaç hasat: ekin GROW günde yetişir, ekim ve hasat ~0,5 gün; üç mevsim ekilir
func field_turns(ek := "arpa") -> float:
	var g1: float = GROW * float(EKIN[ek].gt) / (1.1 if tech.has("takvim") else 1.0)
	if EKIN[ek].get("yaz", false):
		return SDAYS * 2.5 / (g1 + 0.5)
	return SDAYS * 3.0 / (g1 + 0.5) + (SDAYS / (g1 * 2.0 + 0.5) if EKIN[ek].get("ks", false) else 0.0)

## çizilen dikdörtgen için bilgi. old: büyütülen tarlanın şimdiki yeri (yeni tarlada boş)
func field_info(r: Rect2i, old := Rect2i(), ek := "arpa") -> Dictionary:
	var bad := []
	var n := 0
	var trees := 0
	var rocks := 0
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			if old.has_point(Vector2i(i, j)):
				continue
			n += 1
			if not field_ok(i, j):
				bad.append(Vector2i(i, j))
				continue
			var o = res_at[j * N + i]
			if o != null and o.amt > 0:
				if o.k == "rock": rocks += 1
				else: trees += 1
	var a := r.get_area()
	var har: float = a / 4.0 * grain_k() * EKIN[ek].y
	var year := har * field_turns(ek)
	var lif: float = a / 4.0 * float(EKIN[ek].get("lif", 0.0))
	var pop := vil.size()
	var per := DK * tore_food() * diff_food() * (1.0 + mini(40, maxi(0, pop - 20)) * 0.01) * SDAYS * 4.5 * 1.15   # bozulma payıyla
	var gone := old.get_area() - old.intersection(r).get_area()
	return {"n": n, "gone": gone, "area": a, "lif": roundi(lif), "lif_y": roundi(lif * field_turns(ek)), "bad": bad, "trees": trees, "rocks": rocks, "cost": field_cost(n), "harvest": roundi(har), "year": roundi(year / 10.0) * 10, "feeds": floori(year / per), "farmers": ceili(a / 4.0), "seed": ceili(n / 4.0)}

func field_why(r: Rect2i, inf: Dictionary) -> String:
	if not inf.bad.is_empty():
		var c: Vector2i = inf.bad[0]
		if inb(c.x, c.y) and res_at[c.y * N + c.x] != null:
			return "Buraya tarla olmaz."
		return place_why(c.x, c.y, "field").replace("inşa edilemez", "tarla açılamaz")
	if inf.n <= 0 and inf.gone <= 0:
		return "Köşeden dışa çek: büyür. İçe çek: küçülür."
	if st.w < inf.cost:
		return "%d odun gerek, %d var." % [inf.cost, int(st.w)]
	return ""

static func _split(n: int) -> Array:
	if n <= 1:
		return [1] if n == 1 else []
	var out := []
	while n > 3:
		out.append(2)
		n -= 2
	out.append(n)
	return out

func _add_parcels(r: Rect2i, fg: int, done: bool) -> void:
	var y := r.position.y
	for h in _split(r.size.y):
		var x := r.position.x
		for w in _split(r.size.x):
			add_parcel(x, y, w, h, fg, done)
			x += w
		y += h

## kayıttaki parselin yerinde başka yapı var mı (eski bir hatadan kalan üst üste kurulum)
func _parsel_dolu(b: Dictionary) -> bool:
	for y in int(b.h):
		for x in int(b.w):
			if inb(int(b.i) + x, int(b.j) + y) and bld_at[(int(b.j) + y) * N + int(b.i) + x] != null:
				return true
	return false

func add_parcel(i: int, j: int, w: int, h: int, fg: int, done: bool) -> Dictionary:
	var b := add_bld("field", i, j, done)
	fg_next = maxi(fg_next - 1, fg + 1)
	b.fg = fg
	b.w = w
	b.h = h
	b.u = w * h / 4.0
	b.wk = BD["field"].work * b.u
	for c in bld_cells(b):
		var q: int = c.y * N + c.x
		if res_at[q] != null and res_at[q].amt > 0:
			b.wk += 1.0   # ağaç kesilir, kaya taşınır
		_bury_res(q)
		bld_at[q] = b
		cell_dirty(c.x, c.y)
	if done:
		b.prog = b.wk
	return b

func _bury_res(q: int) -> void:
	var o = res_at[q]
	if o == null:
		return
	o.amt = 0
	o.rg = 0
	o.pri = false
	o.fld = true   # yeniden büyümez
	fres[q] = o
	res_at[q] = null

func _unbury_res(q: int) -> void:
	if fres.has(q):
		res_at[q] = fres[q]
		fres[q].erase("fld")
		fres.erase(q)

## tarla kur ya da büyüt (fg >= 0). Başarılıysa ilk parsel, değilse null
func place_field(r: Rect2i, fg := -1, ek := "arpa") -> Variant:
	var old := field_rect(fg) if fg >= 0 else Rect2i()
	if r.size.x < 1 or r.size.y < 1 or r.size.x > FIELD_MAX or r.size.y > FIELD_MAX:
		return null
	var inf := field_info(r, old)
	var why := field_why(r, inf)
	if why != "":
		toast.emit(why, false)
		return null
	if inf.gone > 0:   # küçülen kenar: kareler kalkar, odunu yerde kalır
		var gw := Yik.kucult(self, fg, r)
		toast.emit("Tarla küçüldü%s." % (", %d odun yerde kaldı" % gw if gw > 0 else ""), false)
		# kalan parsellerin çevresi değil, eski yerin r içinde kalanı: köşesi yıkılmış tarlada oraya kurulan yapının üstüne tarla açılmasın
		old = old.intersection(r)
	st.w -= inf.cost
	if fg < 0:
		fg = fg_next
	if old.get_area() == 0:
		_add_parcels(r, fg, false)
	else:
		# eski tarlanın çevresindeki şeritler: üst, alt (boydan boya), sol, sağ
		for q in [Rect2i(r.position.x, r.position.y, r.size.x, old.position.y - r.position.y), Rect2i(r.position.x, old.end.y, r.size.x, r.end.y - old.end.y),
				Rect2i(r.position.x, old.position.y, old.position.x - r.position.x, old.size.y), Rect2i(old.end.x, old.position.y, r.end.x - old.end.x, old.size.y)]:
			if q.size.x > 0 and q.size.y > 0:
				_add_parcels(q, fg, false)
	set_ekin(fg, ek)
	var fgp := field_group(fg)
	return null if fgp.is_empty() else fgp[-1]

## biçilen/büyüyen ekin (eski kayıtta boş: arpa)
static func _ck(b: Dictionary) -> String:
	var c: String = b.get("ck", "")
	return c if EKIN.has(c) else "arpa"

## tarlanın bütünü: kare, biten kare, evre başına kare, ortalama verim, bekleyen ürün
func field_sum(fg: int) -> Dictionary:
	var d := {"area": 0, "done": 0, "empty": 0, "growing": 0, "ripe": 0, "u": 0.0, "fert": 0.0, "g": 0.0, "food": 0.0, "prog": 0.0, "rest": 0, "wet": 0}
	for b in field_group(fg):
		var a: int = b.w * b.h
		d.area += a
		d.u += float(b.u)
		d.prog += a * (1.0 if b.done else clampf(b.prog / work_of(b), 0.0, 1.0))
		if not b.done:
			continue
		d.done += a
		d[b.stage] += a
		d.fert += a * float(b.fert)
		if b.rest: d.rest += a
		if b.wet: d.wet += a
		if b.stage == "growing": d.g += a * minf(1.0, b.g / GROW)
		if b.stage == "ripe": d.food += grain_k() * b.u * b.fert * EKIN[_ck(b)].y
	d.fert /= maxf(1.0, d.done)
	d.g /= maxf(1.0, d.growing)
	d.prog /= maxf(1.0, d.area)
	return d

func add_vil(x: float, y: float, child := false) -> Dictionary:
	var sx := "m" if (name_idx % 2 == 0 if name_idx < 6 else randf() < 0.5) else "f"
	var nl: Array = NAMES_M if sx == "m" else NAMES_F
	var v := {"name": Kisi.ad(self, nl, name_idx / 2 if name_idx < 6 else randi() % nl.size()), "sx": sx, "lk": randi() % LOOKS_C if child else Kisi.gorunus(sx, 20.0, LOOKS), "x": x, "y": y, "job": null, "path": [], "carry": null, "timer": 0.0,
		"hunger": 0, "th": 0, "cool": randf(), "role": "", "hidden": false, "an": randf() * 5, "face": 1,
		"color": TUNIC[(name_idx + 1) % TUNIC.size()], "age": 0.0 if child else 18.0 + randi() % 16,
		"child": child, "grow": 0.0, "hp": 100, "hap": 60.0, "xp": {}, "sick": 0, "sick_d": 0, "cold": false,
		"tr": "" if randf() < 0.25 else TRAITS.keys()[randi() % TRAITS.size()],
		"id": vid_next, "rel": {}, "log": [], "gr": -1, "ti": "", "sf": 1.0, "ol": false,
		"mem": [], "str": 0.0, "cr": "", "cru": -1.0, "insp": -1, "mate": -1, "pa": [], "dr": "", "drd": 0, "drn": 0, "fat": randf() * 40.0, "wp": "", "wl": 0, "sh": false, "ar": false, "wc": "", "kg": false, "wo": 1.0, "so": 1.0, "ao": 1.0, "az": 0, "ev": -1}
	vid_next += 1
	name_idx += 1
	vil.append(v)
	return v


# ---------------- yol bulma ----------------
func walk(i: int, j: int) -> bool:
	if not inb(i, j) or not kuru(i, j):
		return false
	var b = bld_at[j * N + i]
	return b == null or b.k == "field" or b.k == "road" or b.k == "trap" or b.k == "set" or (b.k == "kopru" or b.k == "iskele") or WALLS.has(b.k)

## kurtlar: çitten ve binalardan geçemez, ateşin yakınına girmez
func walk_w(i: int, j: int) -> bool:
	if not inb(i, j) or not kuru(i, j):
		return false
	var b = bld_at[j * N + i]
	if b != null and b.k != "field" and b.k != "road" and b.k != "trap" and b.k != "set" and b.k != "kopru" and b.k != "iskele":
		return false
	return not fire_safe(i + 0.5, j + 0.5)

## akıncılar: ateşten korkmaz ama çitten ve binalardan geçemez
func _nudge_out(a: Dictionary, i0: int, j0: int) -> void:
	for r in range(1, 4):
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if maxi(absi(di), absi(dj)) == r and walk_r(i0 + di, j0 + dj):
					a.x = i0 + di + 0.5
					a.y = j0 + dj + 0.5
					a.tx = null
					a.ty = null
					if a.has("wp"):
						a.wp = []
					return

## hayvanlar: ağaç, kaya, çalı olan kareye girmez, çevresinden dolaşır (kesilmiş kütük engel değil)
func walk_a(i: int, j: int) -> bool:
	if not walk_r(i, j) or T(i, j).t == "w":   # sürüler köprüye çıkmaz
		return false
	var o = res_at[j * N + i]
	return o == null or o.amt <= 0

func walk_r(i: int, j: int) -> bool:
	if not inb(i, j) or not kuru(i, j):
		return false
	var b = bld_at[j * N + i]
	return b == null or b.k == "field" or b.k == "road" or b.k == "trap" or b.k == "set" or (b.k == "kopru" or b.k == "iskele")

func tile_speed(x: float, y: float) -> float:
	var q := clampi(floori(y), 0, N - 1) * N + clampi(floori(x), 0, N - 1)
	var b = bld_at[q]
	if b != null and b.k == "road" and b.done:
		return 1.45
	if tiles[q].get("hl", false):
		return 0.7
	return 1.12 if wear[q] > 25 else 1.0

func _ok(m: int, i: int, j: int) -> bool:
	if m == 1:
		return walk_w(i, j)
	if m == 2:
		return walk_r(i, j)
	if m == 3:
		return walk_a(i, j)
	return walk(i, j)

var _wdirty := true
var _grids: Array = []                 # 3 AStarGrid2D: köylü (ağırlıklı), kurt, akıncı
var _wst := PackedByteArray()          # m=0 ağırlığı uygulanan çiğnenme durumu

func _w0(q: int) -> float:
	var b = bld_at[q]
	if b != null and b.k == "road" and b.done:
		return 0.6
	if kapi_n > 0 and Kapi.duvar(b):
		return Kapi.DUVAR_AG
	if not sel_k.is_empty() and Sel.suda(self, q % N, q / N):   # su altındaki kıyıdan geçmek yavaş
		return 2.5
	if tiles[q].get("hl", false):
		return 1.4
	return 0.88 if wear[q] > 25 else 1.0

func _build_masks() -> void:
	_wdirty = false
	if _grids.size() != 3 or _grids[0].region.size.x != N:
		_grids = []
		for m in 4:
			var gr := AStarGrid2D.new()
			gr.region = Rect2i(0, 0, N, N)
			gr.cell_size = Vector2(1, 1)
			gr.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
			gr.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
			gr.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
			gr.update()
			if m < 3:
				_grids.append(gr)
			else:
				_grid_b = gr
	var n := N * N
	_wst.resize(n)
	_cmaps = [CompMap.new(0), CompMap.new(1), CompMap.new(2)]
	# çoğu kare boş kara ya da su: kural çağrılmadan bilinir. Yapılı kareler ve (kurt için) ateşin çevresi
	# yürüme kurallarından geçer. Tek tek _cell_set çağırmak açılışta yarım saniyeye yakın sürüyordu
	var g0: AStarGrid2D = _grids[0]
	var g1: AStarGrid2D = _grids[1]
	var g2: AStarGrid2D = _grids[2]
	var all := Rect2i(0, 0, N, N)
	for gr: AStarGrid2D in _grids:
		gr.fill_solid_region(all, false)
	g0.fill_weight_scale_region(all, 1.0)
	_grid_b.fill_solid_region(all, false)
	_grid_b.fill_weight_scale_region(all, 1.0)
	var o0 := PackedByteArray()
	o0.resize(n)
	o0.fill(1)
	var o1 := o0.duplicate()
	var o2 := o0.duplicate()
	var hw := wear.size() == n
	var fi := -99
	var fj := -99
	if not bld.is_empty():
		fi = bld[0].i
		fj = bld[0].j
	var q := -1
	for j in N:
		for i in N:
			q += 1
			var tl: Dictionary = tiles[q]
			if (tl.t == "w" or (not engel.is_empty() and engel.has(q))) and not kuru(i, j):
				o0[q] = 0
				o1[q] = 0
				o2[q] = 0
				var c := Vector2i(i, j)
				g0.set_point_solid(c, true)
				g1.set_point_solid(c, true)
				g2.set_point_solid(c, true)
				_grid_b.set_point_solid(c, true)
			elif bld_at[q] != null or (absi(i - fi) < 5 and absi(j - fj) < 5):
				var c := Vector2i(i, j)
				if not walk(i, j):
					o0[q] = 0
					g0.set_point_solid(c, true)
					_grid_b.set_point_weight_scale(c, 8.0)
				if not walk_w(i, j):
					o1[q] = 0
					g1.set_point_solid(c, true)
				if not walk_r(i, j):
					o2[q] = 0
					g2.set_point_solid(c, true)
			var on := hw and wear[q] > 25
			_wst[q] = 1 if on else 0
			if on or tl.has("hl") or bld_at[q] != null:
				g0.set_point_weight_scale(Vector2i(i, j), _w0(q))
	_cmaps[0].etiketle(o0)
	_cmaps[0].gecitler(self)
	_cmaps[1].etiketle(o1)
	_cmaps[2].etiketle(o2)

class CompMap:
	var m := 0
	var lab := PackedInt32Array()   # kare → bölge (kapalı kare -1)
	var next := 0
	var dirty := false              # iki bölge birleşmiş olabilir: baştan etiketlenmeli
	var split := false              # bölge bölünmüş olabilir ("yol olabilir" demek zararsız)
	var ham := PackedInt32Array()   # yalnız köylü: olağan bölgeler (lab binaların bitiştirdiklerini birleştirir)
	var bk := {}                    # yalnız köylü: bina karesi → bölge

	func _init(mm: int) -> void:
		m = mm

	func label(g) -> void:
		var N: int = Game.N
		var n := N * N
		var open := PackedByteArray()
		open.resize(n)
		var gr: AStarGrid2D = g._grids[m]   # A* ile aynı kapalılık (yürüme kuralı sonradan değişse bile)
		for q in n:
			open[q] = 0 if gr.is_point_solid(Vector2i(q % N, q / N)) else 1
		etiketle(open)
		if m == 0:
			gecitler(g)

	## Başka yol yoksa köylü binaların arasından ya da avlusundan geçer. Ocağın çevresine sıkı dizilen binalar halka olup
	## içini kapatıyordu: kapısı içeride kalan dikimevine ve atölyeye ustalar giremiyor, uyarısız boş geziyordu.
	## ham olağan bölgeler; lab binaların bitiştirdiği bölgeler tek sayılmış hâli (bk: bina karesi → bölge).
	func gecitler(g) -> void:
		var N: int = Game.N
		ham = lab.duplicate()
		bk = {}
		var up := {}   # düğüm → üstü; bölge no ≥ 0, bina karesi -2 - kare
		var kok := func(x: int) -> int:
			while up.has(x):
				x = up[x]
			return x
		var binalar := PackedInt32Array()
		for b in g.bld:
			var q: int = b.j * N + b.i
			if ham[q] >= 0 or g.tiles[q].t == "w":
				continue
			binalar.append(q)
			for d in [1, -1, N, -N]:
				var o: int = q + d
				if o < 0 or o >= N * N or (ham[o] < 0 and g.bld_at[o] == null):
					continue
				var x: int = kok.call(-2 - q)
				var y: int = kok.call(ham[o] if ham[o] >= 0 else -2 - o)
				if x != y:
					if x < 0 or (y >= 0 and y < x):   # kök olabildiğince bir bölge
						up[x] = y
					else:
						up[y] = x
		for q in binalar:
			bk[q] = kok.call(-2 - q)
		var es := {}
		for k in next:
			var c: int = kok.call(k)
			if c != k:
				es[k] = c
		if not es.is_empty():
			for q in N * N:
				if es.has(lab[q]):
					lab[q] = es[lab[q]]

	## yalnız binaların arasından mı gidilir (olağan yol yok)
	func aralik_gerek(si: int, sj: int, ti: int, tj: int) -> bool:
		var t0 := lab
		lab = ham
		var a := comp_set(si, sj, false)
		var b := comp_set(ti, tj, false)
		lab = t0
		for c in a:
			if b.has(c):
				return false
		return true

	## açık kareleri (1) dört komşulukla bölgelere ayırır: her satır parçası üsttekilere bağlanır, sonra kökler yazılır
	func etiketle(open: PackedByteArray) -> void:
		var N: int = Game.N
		lab = PackedInt32Array()
		lab.resize(N * N)
		var up := PackedInt32Array()   # geçici etiket → üstü
		var q := 0
		for j in N:
			var run := -1
			for i in N:
				if open[q] == 0:
					lab[q] = -1
					run = -1
				else:
					var a := lab[q - N] if j > 0 else -1
					if run < 0:
						if a >= 0:
							run = a
						else:
							run = up.size()
							up.append(run)
					elif a >= 0 and a != run:
						var x := a
						while up[x] != x:
							x = up[x]
						var y := run
						while up[y] != y:
							y = up[y]
						if x < y:
							up[y] = x
						elif y < x:
							up[x] = y
						run = a
					lab[q] = run
				q += 1
		for k in up.size():
			up[k] = up[up[k]]   # üst her zaman küçük: tek geçişte köke iner
		for k in N * N:
			var c := lab[k]
			if c >= 0:
				lab[k] = up[c]
		next = up.size()
		dirty = false
		split = false

	## bir karenin bölgeleri: açıksa kendi bölgesi, kapalıysa (bina, A* o an açar) açık komşularınınki
	func comp_set(i: int, j: int, bina := true) -> PackedInt32Array:
		var N: int = Game.N
		var r := PackedInt32Array()
		i = clampi(i, 0, N - 1)
		j = clampi(j, 0, N - 1)
		var c := lab[j * N + i]
		if c >= 0:
			r.append(c)
			return r
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ni: int = i + d.x
			var nj: int = j + d.y
			if ni >= 0 and nj >= 0 and ni < N and nj < N:
				var cn := lab[nj * N + ni]
				if cn >= 0 and not r.has(cn):
					r.append(cn)
		if bina and r.is_empty() and bk.has(j * N + i):
			r.append(bk[j * N + i])   # dört yanı bina
		return r

	## kare değişti: kapandıysa bölge bölünmüş olabilir, açıldıysa komşu bölgeye katılır
	func set_cell(i: int, j: int, open_now: bool) -> void:
		var N: int = Game.N
		if lab.size() != N * N or dirty:
			return
		var q := j * N + i
		if not open_now:
			if lab[q] >= 0:
				if m == 0:
					bk[q] = lab[q]
					ham[q] = -1
				lab[q] = -1
				split = true
		elif lab[q] < 0:
			if m == 0:
				dirty = true   # bina kalktı: aralıklar da değişir, baştan etiketlenir
				return
			var ns := comp_set(i, j)
			if ns.is_empty():
				lab[q] = next
				next += 1
			elif ns.size() == 1:
				lab[q] = ns[0]
			else:
				dirty = true

var _cmaps: Array = []   # m → CompMap
var _grid_b: AStarGrid2D   # köylü için yedek: yalnız su kapalı, binalar pahalı (ağırlık 8)

func _label_comps(m := 0) -> void:
	_cmaps[m].label(self)

func _comp_set(i: int, j: int, m := 0) -> PackedInt32Array:
	return _cmaps[m].comp_set(i, j)

## iki kare arasında yol olabilir mi (yanlışlıkla "yok" demez; bina kurulup bölge bölününce "var" diyebilir)
func comp_link(si: int, sj: int, ti: int, tj: int, m := 0) -> bool:
	if _wdirty or _grids.size() != 3 or _cmaps.size() != 3:
		_build_masks()
	var cm: CompMap = _cmaps[m]
	if cm.dirty or cm.lab.size() != N * N:
		cm.label(self)
	if absi(si - ti) + absi(sj - tj) <= 1:
		return true
	var a := cm.comp_set(si, sj)
	var b := cm.comp_set(ti, tj)
	for c in a:
		if b.has(c):
			return true
	return false

func _cell_set(i: int, j: int) -> void:
	var q := j * N + i
	var c := Vector2i(i, j)
	for m in 3:
		var op := _ok(m, i, j)
		_grids[m].set_point_solid(c, not op)
		if _cmaps.size() == 3:
			_cmaps[m].set_cell(i, j, op)
	var w := _w0(q)
	_grids[0].set_point_weight_scale(c, w)
	_grid_b.set_point_solid(c, not kuru(i, j))
	_grid_b.set_point_weight_scale(c, 8.0 if _grids[0].is_point_solid(c) else 1.0)
	_wst[q] = 1 if wear.size() == N * N and wear[q] > 25 else 0

## bir kare değişti (bina kuruldu, kalktı, taşındı): yalnız onu güncelle
func cell_dirty(i: int, j: int) -> void:
	if _wdirty or _grids.size() != 3:
		_wdirty = true
		return
	# ocağın çevresi kurtlar için kapalı; kare dışında bir şey değişmez
	_cell_set(i, j)

## çiğnenen kareler patikaya döndükçe köylü yol ağırlığı güncellenir
## patikalar kayda bayt olarak (0–255) sıkıştırılıp yazılır
func _wear_b64() -> String:
	if wear.size() != N * N:
		return ""
	var wb := PackedByteArray()
	wb.resize(N * N)
	for q in N * N:
		wb[q] = clampi(int(wear[q]), 0, 255)
	return Marshalls.raw_to_base64(wb.compress(FileAccess.COMPRESSION_DEFLATE))

## kovalamada yakın hedefe düz koşu: çizgi suyun üstünden (köşesinden) geçmesin.
## Bina kareleri sayılmaz: kurt/ayı/akıncı kulübeye kaçan köylünün kapısına kadar gelebilir.
func dry_line(x0: float, y0: float, x1: float, y1: float) -> bool:
	var n := maxi(1, ceili(sqrt(d2(x0, y0, x1, y1)) / 0.1))
	for k in range(1, n + 1):
		var t := float(k) / n
		var wi := floori(lerpf(x0, x1, t))
		var wj := floori(lerpf(y0, y1, t))
		if is_water(wi, wj) and not kuru(wi, wj):
			return false
	return true

## hayvanlar için: iki nokta arasındaki düz çizgi kara üstünde ve binasız mı.
## Başlangıç karesi sayılmaz: suya ya da binaya düşmüş bir hayvan oradan çıkabilir.
## yol düzleştirme: köyde kapı varken çizgi duvarın içinden geçmez
func _gor(m: int, i: int, j: int) -> bool:
	if m == 0 and kapi_n > 0 and inb(i, j) and Kapi.duvar(bld_at[j * N + i]):
		return false
	return _ok(m, i, j)

func seg_ok(x0: float, y0: float, x1: float, y1: float, m := 2) -> bool:
	# çizginin geçtiği her kare sırayla denetlenir (köşe sıyırmaları dahil)
	var i := floori(x0)
	var j := floori(y0)
	var i1 := floori(x1)
	var j1 := floori(y1)
	var dx := x1 - x0
	var dy := y1 - y0
	var si := 1 if dx > 0 else -1
	var sj := 1 if dy > 0 else -1
	var tdx := absf(1.0 / dx) if dx != 0 else INF
	var tdy := absf(1.0 / dy) if dy != 0 else INF
	var tx := ((i + 1 - x0) if dx > 0 else (x0 - i)) * tdx if dx != 0 else INF
	var ty := ((j + 1 - y0) if dy > 0 else (y0 - j)) * tdy if dy != 0 else INF
	for k in 64:
		if i == i1 and j == j1:
			return true
		if absf(tx - ty) < 1e-6:
			# tam köşeden geçiyor: iki yan kare de açık olmalı
			if not _gor(m, i + si, j) or not _gor(m, i, j + sj):
				return false
			i += si
			j += sj
			tx += tdx
			ty += tdy
		elif tx < ty:
			i += si
			tx += tdx
		else:
			j += sj
			ty += tdy
		if not _gor(m, i, j):
			return false
	return false

## hayvanı (x, y) noktasına yönlendir: düz gidilebiliyorsa doğrudan, yoksa kısa bir yol bulunur (en çok 40 kare)
func aim(a: Dictionary, x: float, y: float, far := false) -> bool:
	if not walk_a(floori(x), floori(y)):
		return false
	if seg_ok(a.x, a.y, x, y, 3):
		a.tx = x
		a.ty = y
		a.wp = []
		return true
	if not far:
		return false
	# ağaç ve kayaları da bilen küçük bir alan araması (A* ızgaraları ağacı engel saymaz)
	var p = _animal_path(floori(a.x), floori(a.y), floori(x), floori(y))
	if p == null or p.is_empty() or p.size() > 40:
		return false
	p[p.size() - 1] = Vector2(x, y)
	a.tx = x
	a.ty = y
	a.wp = p
	return true

const DIRS8: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

## hayvan yolu: başlangıç çevresinde (en çok 24 kare) walk_a karelerinde genişlik öncelikli arama.
## Çapraz adım iki yan kare de açıksa atılır. Yol kare ortalarından geçer; başlangıç karesi yola girmez.
func _animal_path(si: int, sj: int, ti: int, tj: int) -> Variant:
	const R := 24
	if absi(ti - si) > R or absi(tj - sj) > R:
		return null
	var W := 2 * R + 1
	var x0 := si - R
	var y0 := sj - R
	var came := PackedInt32Array()
	came.resize(W * W)
	came.fill(-2)
	var s0 := R * W + R
	came[s0] = -1
	var q := [s0]
	var qi := 0
	var goal := (tj - y0) * W + (ti - x0)
	if not comp_link(si, sj, ti, tj, 2):
		return null   # suyun ya da çitin öte yanı: bütün çevre boşuna aranmasın
	var ok := PackedByteArray()   # kare açık mı: 0 bakılmadı, 1 açık, 2 kapalı
	ok.resize(W * W)
	ok[s0] = 1 if walk_a(si, sj) else 2
	if _cep_kapali(W, x0, y0, s0, goal):
		return null
	while qi < q.size():
		var n: int = q[qi]
		qi += 1
		if n == goal:
			break
		var cx := n % W
		var cy := n / W
		for d: Vector2i in DIRS8:
			var nx := cx + d.x
			var ny := cy + d.y
			var m := ny * W + nx
			if nx < 0 or ny < 0 or nx >= W or ny >= W or came[m] != -2:
				continue
			if ok[m] == 0:
				ok[m] = 1 if walk_a(x0 + nx, y0 + ny) else 2
			if ok[m] == 2:
				continue
			if d.x != 0 and d.y != 0:
				# iki yan kare de açık olmalı (düz komşular önce gezildiği için ikisi de bakılmış durumda)
				if ok[cy * W + nx] != 1 or ok[ny * W + cx] != 1:
					continue
			came[m] = n
			q.append(m)
	if goal < 0 or goal >= W * W or came[goal] == -2:
		return null
	var p: Array = []
	var k := goal
	while k != s0:
		p.append(Vector2(x0 + k % W + 0.5, y0 + k / W + 0.5))
		k = came[k]
	p.reverse()
	return p

## hedef, ağaçların arasında çevresi kapalı küçük bir cepte mi: öyleyse bütün çevre boşuna aranmaz.
## Hedeften geriye en çok 40 kare bakılır; başlangıca değmeden biterse yol yoktur.
func _cep_kapali(W: int, x0: int, y0: int, s0: int, goal: int) -> bool:
	var sx := s0 % W
	var sy := s0 / W
	var q := [goal]
	var gor := {goal: 1}
	var qi := 0
	while qi < q.size():
		if q.size() > 40:
			return false
		var n: int = q[qi]
		qi += 1
		var cx := n % W
		var cy := n / W
		if absi(cx - sx) <= 1 and absi(cy - sy) <= 1:
			return false
		for d: Vector2i in DIRS8:
			var nx := cx + d.x
			var ny := cy + d.y
			var m := ny * W + nx
			if nx < 0 or ny < 0 or nx >= W or ny >= W or gor.has(m) or not walk_a(x0 + nx, y0 + ny):
				continue
			gor[m] = 1
			q.append(m)
	return true

func _flee(a: Dictionary, fd: Vector2) -> bool:
	if aim(a, a.x + fd.x * 5.0, a.y + fd.y * 5.0) or aim(a, a.x + fd.x * 3.0 + fd.y * 2.0, a.y + fd.y * 3.0 - fd.x * 2.0) or aim(a, a.x + fd.x * 3.0 - fd.y * 2.0, a.y + fd.y * 3.0 + fd.x * 2.0):
		a.fl = 1.6
		a.wait = 0.5
		return true
	return false

## hayvan yürüyüşü: önce ara noktalar (wp), sonra hedef (tx, ty); varınca tx boşalır
func amble(a: Dictionary, dt: float, spd: float) -> void:
	var wp: Array = a.get("wp", [])
	var gx: float = a.tx
	var gy: float = a.ty
	if not wp.is_empty():
		gx = wp[0].x
		gy = wp[0].y
	var dx: float = gx - a.x
	var dy: float = gy - a.y
	var l := sqrt(dx * dx + dy * dy)
	var sp := spd * dt
	a.an += dt * an_k
	# yürünen yol ekran pikseliyle: bacak karesi buna göre (ayak kaymaz; ekranda yukarı-aşağı yol kısadır)
	if l > 0.0001:
		a.ad = float(a.get("ad", 0.0)) + _ayak(a, dx, dy, spd) * minf(l, sp) / l
	if absf(dx - dy) > 0.01:
		a.face = 1 if dx - dy > 0 else -1
	if l <= sp:
		a.x = gx
		a.y = gy
		if not wp.is_empty():
			wp.pop_front()
		else:
			a.tx = null
	else:
		a.x += dx / l * sp
		a.y += dy / l * sp

## (x, y) çevresinde r yarıçapta kara üstünde rastgele bir nokta (bulamazsa merkez)
func land_near(x: float, y: float, r: float, rf: Callable) -> Vector2:
	for k in 12:
		var ax: float = x + (rf.call() - 0.5) * r
		var ay: float = y + (rf.call() - 0.5) * r
		if walk_a(floori(ax), floori(ay)):
			return Vector2(ax, ay)
	for k in 12:
		var nx: float = x + (rf.call() - 0.5) * r
		var ny: float = y + (rf.call() - 0.5) * r
		if walk_r(floori(nx), floori(ny)):
			return Vector2(nx, ny)
	return Vector2(x, y)

## bina: olağan yol yoksa köylü binaların arasından geçebilir (köpek, güdülen hayvan ve kafileler için false)
func astar(si: int, sj: int, ti: int, tj: int, m := 0, strict := false, bina := true) -> Variant:
	if not inb(ti, tj) or not kuru(ti, tj):
		return null
	if strict and not _ok(m, ti, tj):
		return null
	si = clampi(si, 0, N - 1)
	sj = clampi(sj, 0, N - 1)
	if si == ti and sj == tj:
		return []
	if _wdirty:
		_build_masks()
	if not comp_link(si, sj, ti, tj, m):
		return null
	# olağan yol yoksa (binalar halka olup kapatmış) aralarından geçilen ızgara
	var sik: bool = m == 0 and absi(si - ti) + absi(sj - tj) > 1 and _cmaps[0].aralik_gerek(si, sj, ti, tj)
	if sik and not bina:
		return null
	var gr: AStarGrid2D = _grid_b if sik else _grids[m]
	var S := Vector2i(si, sj)
	var E := Vector2i(ti, tj)
	# hedef (bina) ya da başlangıç kapalı karede olabilir: o an açılır
	var ss := gr.is_point_solid(S)
	var es := gr.is_point_solid(E)
	if ss:
		gr.set_point_solid(S, false)
	if es:
		gr.set_point_solid(E, false)
	var ids := gr.get_id_path(S, E)
	if ss:
		gr.set_point_solid(S, true)
	if es:
		gr.set_point_solid(E, true)
	if ids.is_empty():
		if _cmaps[m].split:
			_cmaps[m].label(self)   # yeni binalar bir yeri kapatmış: bir dahaki sefere aranmadan bilinsin
			if m == 0:
				return astar(si, sj, ti, tj, m, strict, bina)   # belki binaların arasından gidilir (split kapandı: bir kez)
		return null
	var p: Array = []
	for k in range(1, ids.size()):
		p.append(Vector2(ids[k].x + 0.5, ids[k].y + 0.5))
	return _smooth(p, si + 0.5, sj + 0.5, m)

## kare ortalarından geçen zikzak yolu düzleştirir: açık görüş varsa ara noktalar atlanır
## (en çok 6 nokta ileriye bakılır, böylece patikalar büyük ölçüde korunur)
func _smooth(p: Array, cx: float, cy: float, m: int) -> Array:
	# ilk nokta hep kalır: canlı başlangıç karesinin ortasında değil, herhangi bir yerinde olabilir
	if p.size() < 3:
		return p
	var q: Array = [p[0]]
	cx = p[0].x
	cy = p[0].y
	var k := 1
	while k < p.size():
		var far := k
		for n in range(mini(p.size() - 1, k + 6), k, -1):
			var e: Vector2 = p[n]
			if seg_ok(cx, cy, e.x, e.y, m):
				far = n
				break
		var w: Vector2 = p[far]
		q.append(w)
		cx = w.x
		cy = w.y
		k = far + 1
	return q

func go_to(v: Dictionary, i: int, j: int, bina := true) -> bool:
	var p = astar(floori(v.x), floori(v.y), i, j, 0, false, bina)
	if p == null:
		return false
	v.path = p
	return true

# ---- bacaklar ----
# Bacak döngüsü ekranda GERÇEKTE gidilen hıza bağlıdır (oyun hızı × akış): yavaşta ayak yere basar, kaymaz.
# Hızlandıkça adım uzar ve koşuya döner; saniyedeki döngü sayısı sınırlıdır (3× akışta bacaklar pervaneye dönmesin).
const KARE_PX := 45.25    # bir karelik yolun ekrandaki boyu (yandan)
const ADIM_YOL := {"deer": 24.6, "goat": 19.8, "sheep": 16.6, "wolf": 34.0, "dog": 41.7, "bison": 33.3, "ox": 26.6, "horse": 32.8, "rein": 27.2, "mega": 35.1,
	"boar": 18.4, "ibex": 22.4, "fox": 21.7, "bear": 26.2, "mammoth": 37.1, "rhino": 24.2}   # hayvanın bir döngüde aldığı yol (cizim.json, yuru)

## saniyedeki bacak döngüsü. px: ekranda gerçek hız (piksel/sn), l: bir döngüde alınan yol
static func devir(px: float, l: float) -> float:
	var f := px / l
	return f if f <= 1.7 else 1.7 + 1.6 * (1.0 - exp((1.7 - f) / 3.0))

## hayvan: (dx, dy) yolunun bacak döngüsüne sayılan boyu. Yavaşta yolun tamamı; çok hızlıda bir kısmı
func _ayak(o: Dictionary, dx: float, dy: float, spd: float) -> float:
	var l: float = ADIM_YOL.get(o.get("t", o.get("kind", "dog" if o.has("run") else "deer")), 30.0)
	var px := spd * KARE_PX * maxf(1.0, akis)
	return Vector2((dx - dy) * 32.0, (dx + dy) * 16.0).length() * devir(px, l) * l / maxf(1.0, px)

## insan: af döngünün yeri (radyan), ks koşu payı (0 yürüyüş – 1 koşu). k: boy katı (çocuk) ya da adım kısalığı (yaşlı)
func adimla(o: Dictionary, dt: float, spd: float, k := 1.0) -> void:
	var a := maxf(1.0, akis)
	var px := spd * KARE_PX * a / k
	var ks := clampf((px - 68.0) / 92.0, 0.0, 1.0)
	ks = move_toward(float(o.get("ks", ks)), ks, dt / a * 3.0)   # yola çıkınca birden sıçramasın
	o.ks = ks
	o.af = fposmod(float(o.get("af", 0.0)) + TAU * devir(px, lerpf(30.0, 62.0, ks)) * dt / a, TAU)

func step_path(o: Dictionary, dt: float, spd: float, k := 1.0) -> bool:
	if o.path.is_empty():
		return true
	var sp := spd * dt
	var iz: bool = o.has("ad")   # kurt ve köpeğin bacak karesi yürüdüğü yola göre (amble'daki gibi, ekran pikseli)
	while sp > 0 and not o.path.is_empty():
		var tg: Vector2 = o.path[0]
		var dx: float = tg.x - o.x
		var dy: float = tg.y - o.y
		var d := sqrt(dx * dx + dy * dy)
		if iz and d > 0.0001:
			o.ad += _ayak(o, dx, dy, spd) * minf(d, sp) / d
		if absf(dx - dy) > 0.01:
			o.face = 1 if dx - dy > 0 else -1
		if d <= sp:
			o.x = tg.x
			o.y = tg.y
			o.path.pop_front()
			sp -= d
		else:
			o.x += dx / d * sp
			o.y += dy / d * sp
			sp = 0
	o.an += dt * an_k
	if not iz:
		adimla(o, dt, spd, k)
	return o.path.is_empty()

# bu adımda herkes için aynı olan yürüme etkileri (mevsim, yağmur, tekerlek): her köylüde yeniden bakılmaz
var _mv_t := -1.0
var _mv_s := false
var _mv_r := false
var _mv_w := false
var _mv_p := 1.0

func _mv_prep() -> void:
	_mv_t = t
	_mv_s = season() == 3
	_mv_r = wk() == "rain"
	_mv_w = tech.has("tekerlek")
	_mv_p = Ara.arti(self, "patika")

func move(v: Dictionary, dt: float) -> bool:
	if _mv_t != t:
		_mv_prep()
	var sp := 1.25 if v.hunger > 0 else 1.7
	if _mv_s and not v.kg:
		sp *= 0.85   # kar: kışlıklı yavaşlamaz
	if _mv_r:
		sp *= 0.85
	var old: bool = v.age >= 55
	if old:
		sp *= 0.85
	if v.child:
		sp *= 0.8
	if v.job != null:
		if v.job.type == "flee":
			sp *= 1.6 if v.child or old else 1.35
		v.job.yl = v.job.get("yl", 0.0) + dt   # yolda geçen süre (emek)
	if v.sick:
		sp *= 0.6
	if v.carry != null:
		if pack:
			sp *= 1.3
		if _mv_w:
			sp *= 1.2
	sp *= tile_speed(v.x, v.y) * _mv_p
	if not v.path.is_empty():
		var q := clampi(floori(v.y), 0, N - 1) * N + clampi(floori(v.x), 0, N - 1)
		if wear[q] < 80 and tiles[q].t != "w":   # köprüde patika izi olmaz
			var iz := dt / SF   # sefer çoğaldı: patika yine aynı günde belirir
			wear[q] += iz
			if wear[q] > 25 and wear[q] - iz <= 25:
				cell_dirty(q % N, q / N)
	return step_path(v, dt, sp, 0.54 + 0.32 * float(v.grow) if v.child else (0.8 if old else 1.0))


# ---------------- işler ----------------
func pick_kinds() -> Array:
	var pop := maxi(1, vil.size())
	var s := season()
	var w := 1.0 + maxf(0, 40 - st.w) / 40.0 + (0.7 if s >= 2 else 0.0)
	var r := 0.45 + maxf(0, 20 - st.s) / 25.0
	var yet := pop * 6 * (GU if s > 0 else 1.0)   # baharda biriktirmeye acele yok
	var f := 1.0 + maxf(0, yet - yiyecek()) / yet * 1.6 + (0.6 if s == 2 else 0.0)
	if absf(t - _pri_t) > 4.0:
		_pri_t = t
		_pri_l = res.filter(func(o): return o.pri and o.amt > 0)
	for o in _pri_l:
		if o.pri and o.amt > 0 and randf() < 0.7:
			var out0 := [o.k]
			for k in ["bush", "tree", "rock"]:
				if k != o.k:
					out0.append(k)
			return out0
	w *= PM[prio.wood]
	r *= PM[prio.stone]
	f *= PM[prio.food]
	var cp := scap()
	if st.w >= cp: w *= 0.05
	elif wood_ample(): w *= 0.15   # odun bolken boştakiler yiyeceğe yönelsin
	if st.s >= cp: r *= 0.05
	elif stone_ample(): r *= 0.15
	if Yig.bos(self, "f") <= 0: f *= 0.05
	var x := randf() * (w + r + f)
	var fst := "tree" if x < w else ("rock" if x < w + r else "bush")
	var out := [fst]
	for k in ["bush", "tree", "rock"]:
		if k != fst:
			out.append(k)
	return out

var _fn_bos := {}   # tür + bölge → bu ana kadar yeniden aranmaz
const FN_BEKLE := {"bush": 2.3, "tree": 3.1, "rock": 4.3}   # sn; farklı ki üç uzun arama aynı ana denk gelmesin

func find_node(v: Dictionary, k: String) -> Variant:
	var lim := 1 if k == "bush" else 2
	# en yakın 3 aday: kaynaklar 8×8 karelik kovalarda, köylünün çevresinden halka halka bakılır;
	# 3 aday bulununca sonraki halka daha uzaksa durulur (eskiden her aramada bütün ağaç listesi taranıyordu)
	var best: Array = []
	var vx: float = v.x
	var vy: float = v.y
	comp_link(0, 0, 0, 0)   # bölgeler güncel olsun
	var vc := _comp_set(floori(vx), floori(vy))
	if not res_k.has(k):
		for o in res:
			_fn_try(o, k, lim, vx, vy, vc, best)
	else:
		var bos := k + str(vc)
		if float(_fn_bos.get(bos, -9.0)) > t:
			return null   # az önce bütün keşfedilmiş yerlere bakıldı, bu türden boşta kaynak yoktu
		_rb_check()
		# öncelik verilmiş kaynaklar her şeyden önce gelir (liste en çok 4 sn eski; arayüz değiştirince hemen yenilenir)
		if absf(t - _pri_t) > 4.0:
			_pri_t = t
			_pri_l = res.filter(func(o): return o.pri and o.amt > 0)
		for o in _pri_l:
			if o.pri:
				_fn_try(o, k, lim, vx, vy, vc, best)
		var nb := _rb_nb
		var grid: Array = _rb[k]
		_rb_seen_upd()
		var bx := clampi(floori(vx) / RB, 0, nb - 1)
		var by := clampi(floori(vy) / RB, 0, nb - 1)
		for r in nb:
			if r >= 1 and best.size() >= 3:
				var lb := float((r - 1) * RB)
				if best[2][0] <= lb * lb:
					break
			for cy in range(by - r, by + r + 1):
				if cy < 0 or cy >= nb:
					continue
				var edge := cy == by - r or cy == by + r
				var cx := bx - r
				while cx <= bx + r:
					if cx >= 0 and cx < nb and _rb_sn[cy * nb + cx] != 0:
						for o in grid[cy * nb + cx]:
							if o.amt > 0 and o.cl < lim and not o.pri:   # tükenmiş ve dolu olanlar çağrıya değmez
								_fn_try(o, k, lim, vx, vy, vc, best)
					cx += 1 if edge or r == 0 else 2 * r
		if best.is_empty():
			_fn_bos[bos] = t + float(FN_BEKLE.get(k, 3.0))
	for e in best:
		var o = e[1]
		if go_to(v, o.i, o.j):
			return o
		o.bad = t + 20
	return null

const RB := 8
var _rb := {}                 # tür → kova dizisi (kova: o kovadaki kaynaklar)
var _rb_nb := 0
var _rb_src = null
var _rb_n := {}

func _rb_check() -> void:
	var ok: bool = _rb_src != null and is_same(_rb_src, res_k) and _rb_nb == ceili(float(N) / RB)
	if ok:
		for k in res_k:
			if int(_rb_n.get(k, -1)) != res_k[k].size():
				ok = false
				break
	if ok:
		return
	_rb_src = res_k
	_rb_nb = ceili(float(N) / RB)
	_rb_sn = PackedByteArray()
	_rb = {}
	_rb_n = {}
	for k in res_k:
		var grid := []
		grid.resize(_rb_nb * _rb_nb)
		for q in grid.size():
			grid[q] = []
		for o in res_k[k]:
			grid[(int(o.j) / RB) * _rb_nb + int(o.i) / RB].append(o)
		_rb[k] = grid
		_rb_n[k] = res_k[k].size()

## kovanın bir karesi bile görüldüyse 1 (sis yalnız açılır; en çok 3 sn eski, görülmemiş kovalar taranmaz)
var _rb_sn := PackedByteArray()
var _rb_snt := -99.0

func _rb_seen_upd() -> void:
	var nb := _rb_nb
	if _rb_sn.size() != nb * nb:
		_rb_sn = PackedByteArray()
		_rb_sn.resize(nb * nb)
		_rb_sn.fill(0)
	elif absf(t - _rb_snt) < 3.0:
		return
	_rb_snt = t
	if seen.size() != N * N:
		_rb_sn.fill(1)
		return
	for b in nb * nb:
		if _rb_sn[b] != 0:
			continue
		var bx := (b % nb) * RB
		var by := (b / nb) * RB
		var x1 := mini(bx + RB, N)
		for j in range(by, mini(by + RB, N)):
			if seen.slice(j * N + bx, j * N + x1).find(1) >= 0:
				_rb_sn[b] = 1
				break

func _fn_try(o: Dictionary, k: String, lim: int, vx: float, vy: float, vc: PackedInt32Array, best: Array) -> void:
	if o.k != k or o.amt <= 0 or o.cl >= lim or o.bad >= t or seen[o.j * N + o.i] == 0:
		return
	# köylünün bölgesinden ulaşılamayan kaynak aday sayılmaz (suyun öte yanındaki orman)
	var oc: int = _cmaps[0].lab[o.j * N + o.i]
	if oc >= 0 and not vc.is_empty() and not vc.has(oc):
		return
	var zm: int = zmask[o.j * N + o.i] if zmask.size() == N * N else 0
	if k == "tree" and (zm & 1 or (not ormk.is_empty() and Orm.bizim(self, o.j * N + o.i))):
		return   # kesme yasağı ya da ormancının alanı
	var dx: float = o.i - vx
	var dy: float = o.j - vy
	var key: float = dx * dx + dy * dy - (1e4 if o.pri else 0.0) + (900.0 if has_gz and not (zm & 2) else 0.0)
	if best.size() < 3 or key < best[-1][0]:
		var at := best.size()
		while at > 0 and best[at - 1][0] > key:
			at -= 1
		best.insert(at, [key, o])
		if best.size() > 3:
			best.pop_back()

func nearest_drop(v: Dictionary) -> Variant:
	var best = null
	var bd := 1e9
	for b in bld:
		if not b.done:
			continue
		var food: bool = v.carry != null and (v.carry.r == "f" or v.carry.r == "et")
		if v.carry != null and v.carry.r == "ot":
			if b.k != "otcu" and (b.k != "healer" or count("otcu") > 0):
				continue   # otlar otçu kulübesinde kurutulur
		elif not (b.k == "fire" or b.k == "store" or (food and (b.k == "lodge" or b.k == "fish"))):
			continue
		var d := d2(b.i + 0.5, b.j + 0.5, v.x, v.y)
		if d < bd:
			bd = d
			best = b
	return best

## yapıcı isteyen yapı: kurulan, yükseltilen, sökülecek ya da güçlendirilen
func acik_is(b: Dictionary) -> bool:
	if b.get("yk", false):   # olgun ekin varsa önce biçilsin
		return b.k != "field" or b.stage != "ripe" or want.get("farm", 0) <= 0
	return not b.done or b.up or b.get("dg", "") != ""

func try_build(v: Dictionary) -> bool:
	var acik := []
	for b in bld:
		if acik_is(b):
			acik.append(b)
	if acik.is_empty():
		return false
	var kim := []   # şantiyelerdeki köylülerin yapıları
	for o in vil:
		if o.job != null and o.job.type == "build":
			kim.append(o.job.b)
	var open := acik.filter(func(b): return kim.reduce(func(t, q): return t + (1 if is_same(q, b) else 0), 0) < (3 if b.pri else (1 if WALLS.has(b.k) and b.done else 2)))
	open.sort_custom(func(a, b): return (-1e4 if a.pri else 0.0) + d2(a.i, a.j, v.x, v.y) < (-1e4 if b.pri else 0.0) + d2(b.i, b.j, v.x, v.y))
	for b in open.slice(0, 3):   # ulaşılamayan bir şantiye ötekileri durdurmasın
		if Kop.git(self, v, b) if (b.k == "kopru" or b.k == "iskele") else (Bal.git(self, v, b) if b.k == "sepet" else go_to(v, b.i, b.j)):
			v.job = {"type": "build", "b": b, "ph": "go"}
			return true
	return false

func try_gather(v: Dictionary, kinds: Array) -> bool:
	for k in kinds:
		var o = find_node(v, k)
		if o != null:
			o.cl += 1
			v.job = {"type": "gather", "node": o, "ph": "go", "yn": _yanina(v, o)}
			return true
	return false

const YANI := {"tree": 13.0, "rock": 13.0, "bush": 11.0}   # kaynağın ortasından ne kadar yanda durulur (ekran birimi)
## ağacın, kayanın, çalının tam üstünde değil yanında dursun, vuruşu ona gelsin: geldiği yanda, ikinci kişi öbür yanda.
## Yolun son adımını değiştirir; döner: -1 solunda, 1 sağında
func _yanina(v: Dictionary, o: Dictionary) -> int:
	var son: Vector2 = v.path[-2] if v.path.size() > 1 else Vector2(v.x, v.y)
	var f: float = son.x - son.y - float(o.i - o.j)
	var yn := (1 if int(v.id) % 2 == 0 else -1) if absf(f) < 0.2 else (1 if f > 0.0 else -1)
	if o.cl > 1:
		for q in vil:
			if q.job != null and q.job.type == "gather" and not is_same(q, v) and is_same(q.job.node, o):
				yn = -int(q.job.get("yn", 1))
				break
	var u: float = YANI[o.k] * (0.7 + 0.3 * float(o.sz)) / 64.0
	var yer := Vector2(o.i + 0.55 + u * yn, o.j + 0.55 - u * yn)
	if v.path.is_empty():
		v.path = [yer]
	else:
		v.path[-1] = yer
	return yn

func try_farm(v: Dictionary) -> bool:
	var c := bld.filter(func(b): return b.k == "field" and b.done and b.cl < 1 and (b.stage == "ripe" or (b.stage == "empty" and not b.rest and not b.get("yk", false) and ekilecek(b) != "")))
	c.sort_custom(func(a, b): return (-50.0 if a.stage == "ripe" else 0.0) + d2(a.i, a.j, v.x, v.y) < (-50.0 if b.stage == "ripe" else 0.0) + d2(b.i, b.j, v.x, v.y))
	for f in c:
		if go_to(v, f.i + (int(f.w) - 1) / 2, f.j + (int(f.h) - 1) / 2):
			f.cl += 1
			v.job = {"type": "farm", "b": f, "ph": "go"}
			return true
	return false

func try_hunt(v: Dictionary) -> bool:
	var best = null
	var bt := "deer"
	var bd := 1e9
	for d in deer:
		var q := d2(d.x, d.y, v.x, v.y)
		if q < bd and is_seen(d.x, d.y):
			bd = q
			best = d
			bt = "deer"
	var hn := vil.filter(func(o): return o.role == "hunt" and not o.sick).size()
	for a in wild:
		if a.pen != null or not WILDP[a.t].has("meat"):
			continue
		var W: Dictionary = WILDP[a.t]
		if (W.dmg >= 12 and v.hp < 70) or (W.dmg > 0 and v.hp < 40):   # yaralı avcı tehlikeli hayvana gitmez (döngüye girerdi)
			continue
		if (a.t == "mammoth" and hn < 3) or (a.t == "bison" and hn < 2):
			continue
		if not is_seen(a.x, a.y):
			continue
		var q: float = d2(a.x, a.y, v.x, v.y) * (0.8 if a.t == "mammoth" else (2.2 if W.get("sm", false) else 1.3))
		if q < bd:
			bd = q
			best = a
			bt = a.t
	if best != null and bd < 45 * 45 and go_to(v, floori(best.x), floori(best.y)):
		v.job = {"type": "hunt", "deer": best, "pt": bt, "ph": "go", "rt": 1.2, "hit": 0.0}
		return true
	return false

const WOUND_HP := 50   # bu canın altındaki savaşçı geri çekilir, iyileşmeden savaşa dönmez

func try_fight(v: Dictionary) -> bool:
	if v.hp < WOUND_HP:
		return false
	var ww = null
	var bd := 400.0
	for w in hostiles():
		if w.leave:
			continue
		var q := d2(w.x, w.y, v.x, v.y)
		if q < bd:
			bd = q
			ww = w
	if ww != null and go_to(v, floori(ww.x), floori(ww.y)):
		v.job = {"type": "fight", "wolf": ww, "ph": "go", "rt": 0.8, "hit": 0.0}
		return true
	return false

func try_fish(v: Dictionary) -> bool:
	var huts := bld.filter(func(b): return b.k == "fish" and b.done)
	if huts.is_empty():
		return false
	var taken := []
	for o in vil:
		if o != v and o.job != null and o.job.type == "fish":
			taken.append(o.job.spot)
	var c := shore.filter(func(sp): return not taken.has(sp) and walk(sp.i, sp.j) and bld_at[(sp.j + sp.wb) * N + sp.i + sp.wa] == null and huts.any(func(h): return d2(h.i, h.j, sp.i, sp.j) <= 49))
	# kışın açık duran deliğe dönülür; balığı azalan su en sona kalır
	var puan := []
	for q in c:
		puan.append([d2(q.i, q.j, v.x, v.y) - (60.0 if not delik.is_empty() and Buz.acik(self, q) else 0.0) + (1.0 - Bal.hiz(self, q.i + q.wa, q.j + q.wb)) * 220.0, q])
	puan.sort_custom(func(a, b): return a[0] < b[0])
	c = puan.map(func(e): return e[1])
	for n in mini(3, c.size()):
		if go_to(v, c[n].i, c[n].j):
			v.job = {"type": "fish", "spot": c[n], "ph": "go"}
			return true
	return false

func try_potter(v: Dictionary) -> bool:
	if st.yk < 1:
		return false   # fırın yakacak ister
	var ws := bld.filter(func(b): return b.k == "pottery" and b.done)
	if ws.is_empty():
		return false
	ws.sort_custom(func(a, b): return d2(a.i, a.j, v.x, v.y) < d2(b.i, b.j, v.x, v.y))
	var w = ws[0]
	var c := shore.filter(func(sp): return walk(sp.i, sp.j) and d2(sp.i, sp.j, w.i, w.j) < 400)
	c.sort_custom(func(a, b): return d2(a.i, a.j, w.i, w.j) < d2(b.i, b.j, w.i, w.j))
	for n in mini(3, c.size()):
		if go_to(v, c[n].i, c[n].j):
			v.job = {"type": "clay", "w": w, "spot": c[n], "ph": "go"}
			return true
	return false

func start_flee(v: Dictionary) -> void:
	release(v)
	v.hidden = false
	var best = null
	var bd := 1e9
	var foes := hostiles().filter(func(w): return not w.leave)
	for b in bld:
		if not b.done or (b.k != "hut" and b.k != "fire"):
			continue
		var bx: float = b.i + 0.5
		var by: float = b.j + 0.5
		var d := sqrt(d2(bx, by, v.x, v.y))
		# düşmana yakın sığınak cezalı: köylü akıncının kucağına koşmasın
		var near := 99.0
		for w in foes:
			near = minf(near, sqrt(d2(bx, by, w.x, w.y)))
		var sc := d + (12.0 if near < 3.0 else 0.0) - minf(near, 8.0) * 0.4
		if sc < bd:
			bd = sc
			best = b
	v.job = null
	var yer := halka(v, true) if best != null and best.k == "fire" else {}
	if not yer.is_empty() or (best != null and go_to(v, best.i, best.j)):
		v.job = {"type": "flee", "b": best, "ph": "go"}
		v.job.merge(yer)
	else:
		v.job = null   # kaçacak yer yok: bırakılan eski iş sahipsiz sürmesin (hasat iki kez alınmasın)
		v.path = []
	if not first.has("flee"):
		first.flee = 1
		toast.emit("%s tehlikeden kaçıyor!" % v.name, true)

func go_home(v: Dictionary) -> bool:
	# herkes kendi evinde yatar (evler.gd); evi olmayan ocağın başında
	for home in [Ev.ev(self, v), fire()]:
		if home == null:
			continue
		var yer := halka(v, true) if home.k == "fire" else {}
		if not yer.is_empty() or go_to(v, home.i, home.j):
			v.job = {"type": "sleep", "b": home, "ph": "go"}
			v.job.merge(yer)
			return true
	return false

func decide(v: Dictionary) -> void:
	var pblk: String = v.get("blk", "")
	v.blk = ""   # erken dönen (işini bulan ya da olağan bekleyen) köylüde eski uyarı kalmasın
	KuleOk.birak(self, v)
	if v.carry != null and st.has(str(v.carry.get("r", ""))):
		to_drop(v)   # işi iptal olmuş (depo yıkıldı vb.): yükü kaybetme
		return
	if v.role == "guard" and not v.sick and not v.child:
		if KuleOk.biten(self) > 0:
			if hostile_active() and count("tower") <= KuleOk.biten(self) and int(st.ok) <= 0 and try_fight(v):
				return   # hiçbir kulede ok yok: kendi silahıyla iner
			if KuleOk.dene(self, v):
				return
		if try_watch(v):
			return
	var guard: bool = (v.role == "hunt" or (alarm and not v.child)) and hostile_active() and not v.sick
	if camp != null and camp.atk and not v.sick and not v.child and (v.role == "hunt" or v.role == "guard" or alarm) and not hostile_near(v, 20.0) and try_assault(v):
		return
	if guard and try_fight(v):
		return
	if v.sick:
		if not Sifa.yat(self, v) and not go_home(v):
			v.cool = 2.0
		return
	if v.get("cr", "") != "" and not v.child:
		crisis_act(v)
		return
	if hearth_time() and not guard and not hostile_active() and wk() != "rain" and try_hearth(v):
		return   # akşam: ateşin başında toplanma
	if is_night() and not guard:
		if not go_home(v):
			v.cool = 2.0
		return
	if senlik_vakti() and not hostile_active() and not hearth_time() and try_dance(v):
		return   # şenlik: ateşin çevresinde halka dansı
	if not v.child and float(v.get("fat", 0.0)) >= 100.0 and not guard and not hostile_active():
		if not Sus.otur(self, v):
			v.job = {"type": "rest", "ph": "sit"}   # yoruldu: biraz soluklanır
			v.timer = (6.0 + randf() * 4.0) * SF
		return
	if v.child:
		if randf() < 0.7 and Bos.dinle(self, v):
			return
		if (randf() < 0.4 and Coc.dene(self, v)) or (randf() < 0.75 and Kis.dene(self, v)) or Oyn.dene(self, v) or Kis.dene(self, v) or Coc.dene(self, v):
			return
		var f := fire()
		if go_to(v, floori(f.i + 0.5 + (randf() - 0.5) * 5), floori(f.j + 0.5 + (randf() - 0.5) * 5)):
			v.job = {"type": "wander", "ph": "go"}
		v.cool = 6.0   # 3× akışta iki saniye soluklanır, durmadan koşturmaz
		return
	var r: String = v.role
	if r == "shaman" and try_shaman(v):
		return
	if (not bburn.is_empty() or not burning.is_empty()) and ["", "wood", "yar", "ot", "orman", "ogut", "firin", "derici", "kurut", "doku", "dokum", "stone", "gather", "water", "farm", "herd", "potter", "fish"].has(r) and try_douse(v):
		return
	if not bodies.is_empty() and ["", "wood", "yar", "ot", "orman", "ogut", "firin", "derici", "kurut", "doku", "dokum", "stone", "gather", "water", "farm", "herd", "potter"].has(r) and try_bury(v):
		return
	if not yig.is_empty() and ["", "hunt", "gather", "kurut", "derici"].has(r) and Yig.dene(self, v, 1600.0 if r == "" or r == "hunt" else 400.0):
		return   # av ve ganimet yerde kalmasın
	if r == "" and KuleOk.dene(self, v):
		return
	if r == "hunt" and try_hunt(v):
		return
	if not anma.l.is_empty() and Anma.dene(self, v):
		return   # yakını ölen arada bir mezarına gider
	if (r == "fish" or r == "") and Bal.dene(self, v):
		return   # dolan balık sepeti
	if r == "fish" and (Isk.dene(self, v) or try_fish(v)):
		return
	if r == "potter" and try_potter(v):
		return
	if r == "tool" and KuleOk.biten(self) > 0 and KuleOk.dene(self, v):
		return   # taşıyan yoksa usta kendi götürür
	if (r == "tool" or r == "tailor") and try_craft(v, r):
		return
	if r == "heal" and (try_heal(v) or (want.get("ot", 0) == 0 and st.ot < Sifa.YER_SIFA * GU * count("healer") and Sifa.topla(self, v))):
		return   # otçu yoksa şifacı boş kaldıkça kendi otunu toplar
	if (r == "gather" or r == "ot" or r == "") and Bah.dene(self, v):
		return
	if r == "gather" and Yem.dene(self, v):
		return   # sonbahar: fındık ve mantar
	if r == "ot" and Sifa.topla(self, v):
		return
	# baltacı atanmamışsa oduncu ve boştakiler yarar
	if (r == "yar" or ((r == "wood" or r == "") and (Odun.acil(self) or (want.get("yar", 0) == 0 and prio.wood > 0)))) and Odun.dene(self, v):
		return
	if (r == "herd" or (r == "" and want.get("herd", 0) == 0)) and Agil.dene(self, v):
		return   # çoban yoksa bakımı boştaki biri yapar
	if r == "herd" and try_herd(v):
		return
	if r == "orman" and Orm.dene(self, v):
		return
	if r == "stone" and Mad.dene(self, v):
		return
	if r == "water" and st.wa < wcap() and try_water(v):
		return
	if (r == "" or ROLE_KIND.has(r)) and st.wa < water_need() and water_busy() < maxi(2, vil.size() / 3) and try_water(v):
		return   # su bitmek üzere: boştaki ve toplayıcı köylüler yardıma koşar
	if r == "farm":
		if try_farm(v):
			return
		if season() != 3 and bld.any(func(b): return b.k == "field" and b.done and b.stage == "growing"):
			if Bos.surdur(self, v) or Bos.dene(self, v):
				return
			v.cool = 2.5
			return
	if Zin.Z.has(r) and Zin.dene(self, v, r):
		return
	if r == "" and Zin.yardim(self, v):
		return   # işçisi olmayan taşta, fırında, gergefte boştakilerden biri çalışır
	if ROLE_KIND.has(r) and Yig.bos(self, RK[ROLE_KIND[r]]) > 0:
		if free_count() == 0 and (r == "wood" or r == "stone") and try_build(v):
			return
		if try_gather(v, [ROLE_KIND[r]]):
			return
	# işini yapamıyor: nedeni başında uyarı olarak görünür (art arda 2 kez aynı neden çıkınca)
	var br := blk_reason(v)
	v.blk_n = (int(v.get("blk_n", 0)) + 1) if br != "" and br == pblk else (1 if br != "" else 0)
	v.blk = br
	if r == "" and not imece.tap.is_empty() and Ime.dene(self, v):
		return   # imece: boştakilerin yarıdan çoğu tapınakta
	if free_tail(v):
		return
	if Bos.surdur(self, v):
		return   # iş yok: sohbetine, oyununa kaldığı yerden döner
	if randf() < 0.75 and Bos.dene(self, v):
		return
	if randf() < 0.35 and try_visit(v):
		return   # boşta: dostunu, eşini ya da çocuğunu görmeye gider
	var c := N / 2.0
	if go_to(v, floori(c + (randf() - 0.5) * 6), floori(c + (randf() - 0.5) * 6)):
		v.job = {"type": "wander", "ph": "go"}
	v.cool = 2.0

## kışın yakacak kalmadı: ocak sönük
func sonuk() -> bool:
	return sonuk_d == day and st.yk <= 0

## köylü rolündeki işi neden yapamıyor ("" = sorun yok ya da olağan bekleme)
func blk_reason(v: Dictionary) -> String:
	var r: String = v.role
	match r:
		"wood", "stone", "gather":
			var k: String = ROLE_KIND[r]
			if Yig.bos(self, RK[k]) <= 0:
				return "Depo dolu, yeni depo kur"
			if r == "gather" and season() == 3:
				return ""
			return {"tree": "Yakında kesilecek ağaç yok", "rock": "Yakında kırılacak kaya yok", "bush": "Yakında meyveli çalı yok"}[k]
		"hunt":
			return "" if hostile_active() else "Yakında av hayvanı yok"
		"fish":
			return "Balıkçı kulübesinin yanında boş kıyı yok"
		"potter":
			if st.yk < 1:
				return "Çömlek fırınına yakacak gerekli" + ("" if count("odunluk") > 0 or Odun.bekliyor(self) else " (Odunluk kur)")
			return "Çömlekevinin yakınında kil (su kıyısı) yok"
		"tool", "tailor":
			var cr := craft_ready(r)
			if cr == "full" or cr == "ok":
				return ""
			return "%s gerekli%s" % [cr.substr(0, 1).to_upper() + cr.substr(1), _deri_notu(cr)]
		"herd":
			if not bld.any(func(b): return b.k == "pen" and b.done and pen_load(b) < 4):
				return ""   # ağıllar dolu: yalnız günlük bakım
			return "Yakında keçi ya da koyun yok"
		"water":
			return "" if st.wa >= wcap() else "Su alınacak yer yok"
		"ogut", "firin", "derici", "kurut", "doku", "dokum":
			return Zin.neden(self, r)
		"orman":
			return "" if season() == 3 else "Alanda dikecek yer ya da kesecek ağaç yok"
		"yar":
			return "Yarılacak odun az" if st.yk < Odun.hedef(self) and not Odun.gerek(self) else ""
		"ot":
			return "" if season() == 3 or st.ot >= Sifa.yer(self) else "Yakında toplanacak şifalı ot kalmadı"
		"farm":
			if season() == 3:
				return ""
			if seeds_all() <= 0:
				return "Tohum kalmadı: yabani ekin topla ya da tüccardan al"
			return "Ekilecek ya da biçilecek tarla yok"
	return ""

## başında uyarı gösterilecekse nedeni
func blocked(v: Dictionary) -> String:
	if v.child or v.sick or int(v.get("blk_n", 0)) < 2:
		return ""
	if v.job != null and v.job.type != "wander" and v.job.type != "bos":
		return ""
	return v.get("blk", "")

func free_tail(v: Dictionary) -> bool:
	# boştaki köylü: öncelik tablosuna göre inşaat, su, toplama
	var pb: int = prio.build
	var pw: int = prio.water
	if pw == 2 and st.wa < wcap() * 0.8 and water_busy() < maxi(2, vil.size() / 4) and try_water(v):
		return true
	if pb == 2 and try_build(v):
		return true
	if (prio.food == 2 or prio.wood == 2 or prio.stone == 2) and try_gather(v, pick_kinds()):
		return true
	if pb == 1 and try_build(v):
		return true
	# su sıkıntısında boştakiler köyün dörtte biri su taşıyana dek yardım eder (eskiden 2 kişi taşıyorsa hiç)
	var wneed := water_need()
	if pw >= 1 and st.wa < wneed * 2 and water_busy() < (maxi(2, vil.size() / 4) if st.wa < wneed else 2) and try_water(v):
		return true
	if prio.food > 0 and randf() < 0.5 and Yem.dene(self, v):
		return true
	if try_gather(v, pick_kinds()):
		return true
	if pb == 0 and try_build(v):
		return true
	return false

# ---------------- bölgeler ----------------
func zone_rebuild() -> void:
	zmask = PackedByteArray()
	zmask.resize(N * N)
	has_gz = false
	for z in zones:
		var bit := 1 if z.k == "nocut" else 2
		if bit == 2:
			has_gz = true
		for j in range(z.j0, z.j1 + 1):
			for i in range(z.i0, z.i1 + 1):
				zmask[j * N + i] |= bit

func add_zone(k: String, a: int, b: int, c: int, d: int) -> Dictionary:
	var z := {"k": k, "i0": clampi(mini(a, c), 0, N - 1), "j0": clampi(mini(b, d), 0, N - 1), "i1": clampi(maxi(a, c), 0, N - 1), "j1": clampi(maxi(b, d), 0, N - 1)}
	zones.append(z)
	zone_rebuild()
	return z

func del_zone_at(i: int, j: int) -> bool:
	for k in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[k]
		if i >= z.i0 and i <= z.i1 and j >= z.j0 and j <= z.j1:
			zones.remove_at(k)
			zone_rebuild()
			return true
	return false

func advice() -> Array:
	# danışman: şu an en önemli birkaç iş
	var out := []
	var fc := forecast()
	var pop := vil.size()
	if not great.get("plan", {}).is_empty():
		var gk: String = great.plan.k
		out.append({"g_buzul": "Büyük soğuk geliyor: yakacak ve yiyecek biriktir, kışlık dik.", "g_kurak": "Kurak yıl geliyor: su biriktir, kuyu kaz, çömlek yap.", "g_deprem": "Yer sarsılabilir: yapı ustalarını hazır tut.", "g_goc": "Büyük göç geliyor: yer ve yiyecek ayır.", "g_savas": "İki komşu savaşacak: hangisinin yanında olacağını düşün.", "g_tutulma": "Gökte işaret var: biraz yiyecek ayır, şaman ritüel isteyecek.", "g_bolluk": "Bereketli bir bahar geliyor: avcı ve toplayıcıları hazırla."}.get(gk, "Büyük bir olay yaklaşıyor."))
	var sn := Sinav.simdi(self)
	if not sn.is_empty():
		for q in Sinav.isler(self, sn.k):
			if not Sinav.tamam(q):
				out.append("%s (%s): %s %d/%d. %s" % [Sinav.T[sn.k].n, Sinav.kalan(self, sn), q[0], q[1], q[2], q[5]])
				break
	if saga.ph == "is" and saga.tk.t == "yer" and Saga.git_neden(self) == "":
		out.append("Hikâye: %s. Mor işaretli yere dokun ya da Kabile › Durum'dan yola çıkar." % saga.tk.ad)
	var yku := Odun.uyari(self) if count("odunluk") == 0 or season() >= 1 else ""
	if yku != "" and season() >= 2 and fc.to_winter <= 5:
		out.append(yku)   # kış kapıda ya da geldi: en başta
	if fc.food_days < gs(4):
		out.append("Yiyecek %d gün yeter: İşçiler'den toplayıcı, avcı ya da çiftçi ekle." % fc.food_days)
	if st.wa < water_need() * 2:
		out.append("Su azalıyor: sucu ata%s." % ("" if count("well") > 0 else " ya da Gelişim'den kuyu kazmayı öğren"))
	if season() < 3 and fc.cap_short:
		out.append("Kışın yiyeceği depoya sığmaz (%d gerekir, yer %d): depo kur ya da ambara yükselt." % [fc.store_need, scap()])
	if season() < 3 and count("field") > 0 and seeds_all() * 2 < count("field"):
		out.append("Tohum az (%d): yabani arpa, buğday topla ya da tüccardan tohum al." % seeds_all())
	var fs := field_short()
	if fs > 0:
		out.append("Tarla az: %d kişiye %d kare tarla var, en az %d gerek. Kışa yiyecek yetmeyebilir: yeni tarla aç ya da tarlaya dokunup Boyutlandır." % [pop, count("field") * 4, (count("field") + fs) * 4])
	if yku != "" and not out.has(yku):
		out.append(yku)
	elif count("odunluk") > 0 and fc.winter_wood > Odun.yer(self) * 1.2:
		out.append("Bir kışlık yakacak Odunluğa sığmaz (%d gerek, yer %d): bir Odunluk daha kur." % [fc.winter_wood, Odun.yer(self)])
	if season() < 3 and fc.to_winter <= 10 and not (fc.ok_food and fc.ok_wood):
		out.append("Kışa %d gün var, %s eksik: Kabile panelinden kış kuralını aç." % [fc.to_winter, "yiyecek" if not fc.ok_food else "yakacak"])
	if pop >= cap() and not bld.any(func(b): return b.k == "hut" and not b.done):
		out.append("Kulübelerde yer kalmadı (%d/%d): yeni kulübe kur ya da uzun eve yükselt." % [pop, cap()])
	var sick := vil.filter(func(x): return x.sick).size()
	if sick > 0 and want.get("heal", 0) == 0:
		out.append("%d hasta var: şifacı ata (Gelişim: Şifalı otlar)." % sick)
	if count("healer") > 0 and season() < 3 and st.ot < maxi(3, pop / 8):
		out.append("Şifalı ot az (%d): %s Kışın ot yetişmez." % [st.ot, "otçu ata." if count("otcu") > 0 else "Otçu kulübesi kur, hastalar otla kesin iyileşir."])
	if st.hd >= 2 and count("gergi") == 0 and tech.has("deri"):
		out.append("%d ham deri bekliyor: Deri germe yeri kur, işlenmeden giysi olmaz." % st.hd)
	if tech.has("ekmek") and st.ta >= 20 and (count("ogut") == 0 or count("firin") == 0):
		out.append("%d tahıl var: %s kur. Ekmek lapadan bir buçuk kat çok doyurur." % [st.ta, "Öğütme taşı" if count("ogut") == 0 else "Fırın"])
	var fa := Zin.firin_az(self)
	if fa > 0:
		out.append("Herkes lapa yiyor: %d fırın daha kur (öğütme taşı ve fırıncı da ekle). Ekmek yetince köy büyür." % fa)
	elif lapa > 0.5 and tech.has("ekmek") and st.ta >= pop * 4 * GU and pop >= 30 and count("firin") > 0:
		out.append("Herkes lapa yiyor, bebek de doğmuyor: İşçiler'den öğütücü ve fırıncı ekle.")
	var cold := vil.filter(func(x): return x.cold).size()
	if cold > 0 and season() >= 2:
		out.append("%d köylünün giysisi yok: dikimevi kur, dikişçi ata." % cold)
	if Bal.ortalama(self) >= Bal.AZ:
		out.append("Kulübenin suyunda balık azaldı: balıkçıların birini başka işe ver ya da başka kıyıya kulübe kur.")
	if not bodies.is_empty() and count("grave") == 0:
		out.append("%d ölü gömülmeyi bekliyor: mezarlık kur." % bodies.size())
	if KuleOk.biten(self) > 0:
		out.append(KuleOk.uyari(self))
	var dl := Yig.dolu(self)
	if not dl.is_empty():
		out.append("Depo doldu (%s): bir depo daha kur%s, yoksa yenisi yerde kalır." % [", ".join(dl.slice(0, 3)), " ya da ambara yükselt" if tech.has("ambar") else ""])
	if tech.has("bakir") and st.cu >= 1 and count("dokum") == 0:
		out.append("%d bakır cevheri bekliyor: Döküm ocağı kur, külçesiz bakır uç ve alet yapılmaz." % st.cu)
	if tech.has("dokuma") and st.li >= 4 and count("tezgah") == 0:
		out.append("%d lif bekliyor: Dokuma tezgâhı kur, kumaş olmadan giysi dikilmez." % st.li)
	if st.et >= 15 and count("rack") == 0 and tech.has("kurutma"):
		out.append("%d çiğ et var, çabuk kokar: Kurutma çardağı kur." % st.et)
	if prep_why() == "":
		out.append("Çağ şartlarından yalnız kış kaldı: Gelişim › Gelenekler'den %s ile %d kış kazan (%s)." % [PREP[prep_age()].n, PREP_W, prep_cost_txt(prep_age())])
	for q in istek.l:
		var qv = vil_by_id(int(q.v))
		if qv != null and Ist.yeter(self, q):
			out.append("%s %s istiyor, elinde var: Kabile › Durum'dan ver." % [qv.name, Ist.ne(self, q).to_lower()])
			break
	var cheap := 99
	for x in TECH:
		if tech_avail(x):
			cheap = mini(cheap, x.cost)
	if Ara.hazir(self):
		out.append("Ustaların bir önerisi var: Gelişim › Arayışlar'dan bir yol seç, küçük ama kalıcı bir kazanç getirir.")
	if kp >= cheap:
		out.append("%d bilgi puanın var: Gelişim panelinden bir buluş öğren." % kp)
	elif TRAD.keys().any(func(tk): return trad_why(tk) == ""):
		out.append("%d bilgi puanın var: Gelişim panelinin başındaki Gelenekler'den birini güçlendir." % kp)
	elif age >= 1 and kp >= 24 and count("shaman") > 0:
		out.append("%d bilgi birikti: Gelişim › Gelenekler'den Masallar ile kültüre çevir (%d bilgiyle +%d kültür)." % [kp, masal_kp(), 5 * masal_kp()])
	if Don.ogut(self) != "":
		out.append(Don.ogut(self))
	var fr := free_count() - Ime.calisan(self)
	var imo := Ime.oneri(self)
	if imo != "":
		out.append(imo)
	elif fr >= 3:
		out.append("%d köylü boşta: İşçiler panelinden iş ver." % fr)
	if hostile_active():
		out.append("Tehlike var: \"Silah başı!\" ile herkesi savaşa çağırabilirsin.")
	elif camp != null and fighters() < 4:
		out.append("Akıncı kampı yakında ama savaşçın az: avcı ekle, duvar ve kule kur.")
	for x in TECH:
		if x.has("up") and x.up == age + 1 and not tech.has(x.k):
			var miss := age_reqs(x).filter(func(q): return not q[1]).map(func(q): return "%s %d/%d" % [q[0], q[2], q[3]])
			if not miss.is_empty() and _age_done(age) >= int(x.get("need", 0)):
				out.append("%s için köy hazırlanıyor: %s." % [AGES[x.up], ", ".join(miss)])
	if age >= 4 and scen == "" and count("anit") == 0 and not bld.any(func(b): return b.k == "anit"):
		out.append("Taş anıt kabilenin mirasıdır: 200 odun, 500 taş ve 30 tunç külçe biriktir (şimdi %d külçe)." % int(st.tn))
	if age >= 3 and scen == "":
		if not tech.has("ticaret"):
			out.append("Gelişim'den Ticaret yollarını öğren: kervanlar ve ittifaklar geç oyunun yoludur.")
		elif count("market") == 0:
			out.append("Pazar yeri kur: komşularla ticaret yolu açılır.")
		else:
			var tbx = null
			for tb in tribes:
				if tb.found and not tb.get("al", false) and (tbx == null or tb.rel > tbx.rel):
					tbx = tb
			if tbx != null:
				if not tbx.get("tr", false) and tbx.rel >= 10:
					out.append("%s ile ticaret yolu aç (Kabile › Komşular)." % tbx.n)
				elif tbx.rel < ALLY_REL:
					out.append("%s ile ittifak için ilişki %d olmalı (şimdi %d): hediye gönder." % [tbx.n, ALLY_REL, tbx.rel])
				else:
					out.append("%s ittifaka hazır: Kabile › Komşular › İttifak." % tbx.n)
	if day >= 8 and exped == null and not specs.any(func(sp): return sp.found):
		out.append("Çevre hâlâ bilinmiyor: bir köylüyü keşfe gönder.")
	if epic_on() and out.size() < 4:
		var en := epic_next()
		if not en.is_empty():
			var ep := epic_prog(en.k)
			out.append("Destan (%s): %s · %d/%d." % [epic_title(), en.n, mini(ep[0], ep[1]), ep[1]])
	if out.is_empty():
		out.append("Her şey yolunda. Sıradaki hedefler bu panelin başında.")
	return out.slice(0, 4)

func release(v: Dictionary) -> void:
	var j = v.job
	if j == null or j.get("rel", false):
		return
	j.rel = true
	if j.type == "shaman" and str(j.get("rit", "")) != "" and rit_q == "":
		rit_q = j.rit   # parası ödenmiş ritüel sıraya döner
	if j.type == "okt":
		KuleOk.birak(self, v)
	if j.has("node"):
		j.node.cl = maxi(0, j.node.cl - 1)
	if j.type == "farm":
		j.b.cl = maxi(0, j.b.cl - 1)
	if j.type == "bury":
		j.body.cl = false
		if v.carry != null and v.carry.r == "body":
			v.carry = null
			j.body.x = v.x
			j.body.y = v.y

func to_drop(v: Dictionary) -> void:
	var b = nearest_drop(v)
	if b != null and go_to(v, b.i, b.j):
		if b.k == "fire" and not v.path.is_empty():   # ateşin içine değil, taş kenarına kadar
			var on: Vector2 = v.path[-2] if v.path.size() > 1 else Vector2(v.x, v.y)
			v.path[-1] = v.path[-1].move_toward(on, minf(0.85, on.distance_to(v.path[-1])))
		v.job = {"type": "carry", "b": b, "ph": "go"}
	else:
		deposit(v)
		v.job = null

func deposit(v: Dictionary) -> void:
	var c = v.carry
	v.carry = null
	if c == null or not st.has(c.r):
		return
	if Yig.SOFRA.has(c.r):
		food_today[c.k if c.get("k", "") != "" else "berry"] = 1
	var n: int = c.n
	if pack and not c.get("yig", false) and (c.r == "et" or c.r == "w" or c.r == "s" or c.r == "f" or c.r == "ta" or c.r == "wa"):
		n += int(n * 0.45 + randf())   # sırt yükü: yarıya yakın fazla
	if c.r == "wa":
		water_src[c.get("k", "river")] = int(water_src.get(c.get("k", "river"), 0)) + n
		n = mini(n, maxi(0, wcap() - st.wa))
	n = Yig.koy(self, c.r, n, v.x, v.y)
	if Yig.SOFRA.has(c.r) and not c.get("yig", false):
		Ilk.say(self, v, "f", n)
	for ek in c.get("ek", {}):   # aynı yükle gelenler: geyiğin derisi, tarlanın samanı…
		Yig.koy(self, ek, int(c.ek[ek]), v.x, v.y)
	if n > 0:
		pop(v.x, v.y, c.r, n)

## depoya bırakılan malın üstündeki "+N"; aynı yere az önce gelen aynı mal tek sayıda birleşir
func pop(x: float, y: float, r: String, n: int) -> void:
	for e in fx:
		if e.k == "pop" and e.r == r and t - float(e.get("g", -99.0)) < 1.5 and d2(e.x, e.y, x, y) < 2.6:
			e.n = int(e.n) + n
			return
	if fx.size() < 40:
		fx.append({"k": "pop", "x": x, "y": y, "r": r, "n": n, "t": -1.0, "g": t})

const DEATHN := {"aclik": "Açlık", "susuz": "Susuzluk", "sefer": "Seferde kayıp", "soguk": "Soğuk", "hastalik": "Hastalık", "kurt": "Kurtlar", "ayi": "Ayı", "akin": "Akıncılar", "av": "Av hayvanları", "yas": "Yaşlılık", "diger": "Diğer"}

static func death_kind(why: String) -> String:
	if "açlık" in why: return "aclik"
	if "susuz" in why: return "susuz"
	if "sefer" in why: return "sefer"
	if "soğuk" in why: return "soguk"
	if "hastalık" in why: return "hastalik"
	if "kurt" in why: return "kurt"
	if "ayı" in why: return "ayi"
	if "akıncı" in why: return "akin"
	if "yaşlılık" in why: return "yas"
	if "tarafından" in why: return "av"
	return "diger"

func kill_vil(v: Dictionary, why: String) -> void:
	last_death = day
	Ilk.oldu(self, v)
	stats.deaths = stats.get("deaths", 0) + 1
	var dk := death_kind(why)
	if not stats.has("dc"):
		stats.dc = {}
	stats.dc[dk] = int(stats.dc.get(dk, 0)) + 1
	release(v)
	if v.role != "":
		want[v.role] = maxi(0, want[v.role] - 1)
	var i := vil.find(v)
	if i < 0:
		return
	vil.remove_at(i)
	Don.birak(self, v)
	if not vil.is_empty() and tore.has("yak") and st.yk >= 8:
		st.yk -= 8   # töre: ölü yerinde yakılır
		vlog(vil[0], "%s ateşe verildi." % v.name)
	elif not vil.is_empty():
		bodies.append({"x": v.x, "y": v.y, "name": v.name, "d": day, "cl": false})
		if count("grave") == 0 and not first.has("nograve"):
			first.nograve = 1
			toast.emit("Ölüyü gömecek yer yok. Mezarlık kur: gömülmeyen ölü hastalık ve huzursuzluk getirir.", true)
	var vk := str(v.get("id", 0))
	Anma.oldu(self, v)
	for o in vil:
		o.hap = maxf(0, o.hap - 10)
		var r: int = o.rel.get(vk, 0)
		if r >= FRIEND:
			o.gr = day + gs(5)
			vlog(o, "Dostu %s öldü. Çok üzgün." % v.name)
		o.rel.erase(vk)
	forget(vk)
	add_mood(-5, 3)
	if int(v.get("id", -1)) == chief:
		chief_died(v, why)
	_family_loss(v, false)
	if v.get("ti", "") != "":
		add_mood(-3, 4)
		if chiefs.is_empty() or int(chiefs[-1].id) != int(v.get("id", -1)):   # reisin ölümü ayrıca yazılır (chief_died)
			Oyku.yaz(self, "olum", "%s %s: %s." % [TITLES[v.ti], v.name, why])
	say("%s%s %s. Kabile yasta." % [(TITLES[v.ti] + " ") if v.get("ti", "") != "" else "", v.name, why], true, v.x, v.y)
	assign_roles()
	jobs_changed.emit()
	if vil.is_empty() and exped != null:
		exped_return()   # köyde kimse kalmadı: seferdekiler hemen döner
	if vil.is_empty():
		Ime.hepsi_don(self)
	if vil.is_empty():
		over = true
		if time_limit() > 0 and not won:
			lost = true

## ölen köylünün ilişki kayıtlarını herkesten (seferdekiler dahil) sil
func forget(vk: String) -> void:
	for o in vil:
		o.rel.erase(vk)
	for x in uzaktakiler():
		if x.has("rel"):
			x.rel.erase(vk)
		if str(x.get("mate", -1)) == vk:
			x.mate = -1      # eşi o yokken öldü ya da gitti: dönünce yeniden eş bulabilsin

## seferde ve kervanda olanların kayıtları (vser)
func uzaktakiler() -> Array:
	return (exped.m if exped != null else []) + Ime.uzakta(self)

func built(b: Dictionary) -> void:
	if (b.k == "kopru" or b.k == "iskele"):
		Kop.acildi(self, b)
	reveal(b.i + 0.5, b.j + 0.5, 13 if b.k == "tower" else 5)
	if b.k == "field" and field_group(b.fg).any(func(q): return not q.done):
		upd_wet()        # parsel hazır, ekilebilir; bildirim tarlanın tamamı bitince
		assign_roles()
		jobs_changed.emit()
		return
	# inşaat biterken üstünde duran yabani hayvan binanın içinde kalmasın: en yakın boş kareye çekilir
	if not walk_r(b.i, b.j):
		for a in deer + wild:
			if a.get("pen") == null and floori(a.x) == b.i and floori(a.y) == b.j:
				_nudge_out(a, b.i, b.j)
	if b.k == "trap" and b.get("sprung", false):
		b.sprung = false
		return
	say("%s tamamlandı." % BD[b.k].name, false, b.i + 0.5, b.j + 0.5)
	if fx.size() < 40:
		fx.append({"k": "built", "x": b.i + 0.5, "y": b.j + 0.5, "t": -1.0})
	if b.k == "well" or b.k == "field":
		upd_wet()
	if b.k == "forester":
		Orm.kur(self)
	if b.k == "hut":
		Ev.dagit(self)
	if b.k == "tower" and not bos_uygun("guard").is_empty() and want.get("guard", 0) < slots("guard"):
		want["guard"] = want.get("guard", 0) + 1
		assign_roles()
		jobs_changed.emit()
		toast.emit("Kuleye bir bekçi atandı.", false)
	for e in [["odunluk", "yar", "Odunluğa bir baltacı"], ["otcu", "ot", "Otçu kulübesine bir otçu"], ["ogut", "ogut", "Öğütme taşına bir öğütücü"], ["firin", "firin", "Fırına bir fırıncı"], ["gergi", "derici", "Deri germe yerine bir derici"], ["forester", "orman", "Ormancı kulübesine bir ormancı"], ["rack", "kurut", "Kurutma çardağına bir kurutucu"], ["dokum", "dokum", "Döküm ocağına bir dökümcü"], ["tezgah", "doku", "Dokuma tezgâhına bir dokumacı"], ["pen", "herd", "Ağıla bir çoban"]]:
		if b.k == e[0] and not mgr.on and not bos_uygun(e[1]).is_empty() and want.get(e[1], 0) == 0:
			want[e[1]] = 1
			assign_roles()
			jobs_changed.emit()
			toast.emit("%s atandı." % e[2], false)
	if b.k != "fence" and not first_b.has(b.k):
		first_b[b.k] = 1
		gain_kp(1, "ilk " + BD[b.k].name.to_lower())
	if b.k == "lodge":
		sync_dogs(false)
	assign_roles()
	jobs_changed.emit()

const DINGIN := {"wander": 1, "bos": 1, "hearth": 1, "sleep": 1, "rest": 1, "visit": 1, "dance": 1, "oyun": 1, "kis": 1, "dugun": 1, "yardim": 1, "flee": 1, "hide": 1}   # yormayan işler

const KAR_EN := 10   # bir adımda en çok bu kadar köylü yeni iş seçer
var kar_n := 0
var bos_e = null   # sohbeti, oyunu iş aramak için bölünen köylünün eski işi (bos.gd)

func update_v(v: Dictionary, dt: float) -> void:
	if v.has("kyk") and (v.job == null or v.job.type != "kayik"):
		Isk.karaya(v)   # kayıktaki işi yarıda kaldı: iskeleye döner
	if v.child:
		v.grow += dt / (YEAR * Kisi.COCUKLUK)
		if v.grow >= 1:
			v.child = false
			v.lk = Kisi.gorunus(v.sx, 14.0, LOOKS)   # büyüyünce yetişkin görünüşü
			v.age = 14.0
			_family_skill(v)
			toast.emit("%s büyüdü, artık çalışabilir." % v.name, false)
			vlog(v, "Büyüdü, çalışmaya başladı.")
			jobs_changed.emit()
	else:
		v.age += dt / YEAR * GU   # yaş 15 dakikada bir artar: takvim yavaşladı, kuşakların temposu aynı kaldı
		if v.job != null and not DINGIN.has(v.job.type):
			v.fat = float(v.get("fat", 0.0)) + dt * (100.0 / (DAY * 0.55))
	v.cool -= dt
	if (not wolves.is_empty() or not bears.is_empty() or not raiders.is_empty() or not campers.is_empty()) and (v.role != "hunt" or v.hp < WOUND_HP) and not (alarm and not v.child and v.hp >= WOUND_HP) and not (camp != null and camp.atk and v.role == "guard") and not v.hidden and not (v.job != null and (v.job.type == "flee" or v.job.type == "hide")):
		v.fc = v.get("fc", 0.0) - dt
		if v.fc <= 0:
			v.fc = 0.3
			# akıncılar daha uzaktan fark edilir (ocak onları durdurmaz, kaçmak için erken davranmak gerek)
			if not fire_safe(v.x, v.y) and hostiles().any(func(w): return not w.leave and d2(w.x, w.y, v.x, v.y) < (30.0 if w.kind == "raider" else (20.0 if w.kind == "wolf" or w.kind == "bear" else 10.0))):
				start_flee(v)
				return
	# akşam: işine yeni yola çıkan (elinde yük yok) köylü işi bırakıp ateşin başına gider
	var hf := fmod(t / DAY, 1.0)
	if hf >= AKSAM + (int(v.id) % 32) * 0.0004 and hf < 0.95 and v.job != null and v.carry == null and v.job.get("ph", "") == "go" and HEARTH_CUT.has(v.job.type) and v.role != "guard" and not v.sick:
		if not hostile_active() and wk() != "rain" and int(v.get("hcut", -1)) != day:
			release(v)
			v.job = null
			v.path = []
			v.cool = randf() * 0.6
			if not try_hearth(v):
				v.hcut = day   # ateş başında yer yok: işine dönsün, bu akşam bir daha kesilmesin
	var j = v.job
	if j == null:
		v.hidden = false   # işi dışarıdan bölünen (ritüel, keşif, şenlik) saklanmış köylü görünür olur
		if v.cool <= 0:
			if kar_n >= KAR_EN:
				v.cool = 0.05 + randf() * 0.25   # akın dağılınca herkes aynı anda iş aramasın (60 ms'lik takılma)
				return
			kar_n += 1
			decide(v)
		return
	match j.type:
		"gather":
			var nd = j.node
			if j.ph == "go":
				if nd.amt <= 0:
					release(v)
					v.job = null
					return
				if move(v, dt):
					j.ph = "work"
					v.face = -int(j.get("yn", 1))   # yüzü ağaca
					j.r = uzun(CARRY[nd.k] + (Bas.cali(self) if nd.k == "bush" else 0))
					v.timer = emek(v, GT[nd.k] / mult(v, KIND_SKILL[nd.k]) * (era_k("gather") if nd.k == "bush" else era_k("rock") if nd.k == "rock" else 1.0), j.r, 2.0)
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					var n := mini(nd.amt, yuk(CARRY[nd.k] + (Bas.cali(self) if nd.k == "bush" else 0)))
					nd.amt -= n
					if nd.amt <= 0:
						nd.rg = 0
						nd.pri = false
					release(v)
					xp_sefer(v, KIND_SKILL[nd.k], float(j.get("r", 1.0)))
					if n > 0:
						var tn := int(0.7 * n + randf()) if nd.has("to") else 0   # toplanan her başaktan 0,7 avuç tohum
						if tn > 0:
							add_seed(nd.to, tn, " (yabanisini topladık)")
						v.carry = {"r": RK[nd.k], "n": n, "k": "berry" if nd.k == "bush" else ""}
						if nd.k == "rock" and age >= 1 and randf() < Mad.CAKMAK * n / 2.0:
							v.carry.ek = {"fl": 1}   # kayanın içinden çakmaktaşı çıktı
						to_drop(v)
					else:
						v.job = null
		"carry":
			if move(v, dt):
				deposit(v)
				v.job = null
				v.cool = 0.2
		"build":
			var b = j.b
			if not acik_is(b) or not bld.has(b):
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					j.ph = "work"
					j.hz = insa_hizi(v, Yik.emek(self, b) - float(b.get("ykp", 0.0)) if b.get("yk", false) else (BD[b.dg].work - float(b.get("dgp", 0.0)) if b.get("dg", "") != "" else (UPG[b.k].work - b.uprog if b.up and b.done else work_of(b) - b.prog)))
			elif b.get("yk", false):
				v.an += dt * an_k
				if Yik.sok(self, v, b, dt * float(j.get("hz", 1.0 / SF))):
					v.job = null
			elif b.get("dg", "") != "":
				v.an += dt * an_k
				if Yik.guc_isle(self, v, b, dt * float(j.get("hz", 1.0 / SF))):
					v.job = null
			elif b.up and b.done:
				v.an += dt * an_k
				b.uprog += dt * float(j.get("hz", 1.0 / SF)) * mult(v, "build")
				if b.uprog >= UPG[b.k].work:
					b.up = false
					b.lv = 2
					xp_add(v, "build")
					say("%s tamamlandı (%s)." % [UPG[b.k].name, UPG[b.k].d], false, b.i + 0.5, b.j + 0.5)
					v.job = null
					jobs_changed.emit()
			else:
				v.an += dt * an_k
				b.prog += dt * float(j.get("hz", 1.0 / SF)) * mult(v, "build")
				if b.prog >= work_of(b):
					b.done = true
					cell_dirty(b.i, b.j)
					xp_add(v, "build")
					built(b)
					v.job = null
		"sleep":
			if j.ph == "go":
				if move(v, dt):
					j.ph = "z"
					v.hidden = j.b.k == "hut" or j.b.k == "healer"
			elif (not is_night() and not v.sick) or (v.role == "hunt" and hostile_active() and not v.sick):
				v.hidden = false
				v.job = null
				v.cool = randf() * 1.5
			elif j.has("sx"):
				_halka_kay(v, j, dt)
		"flee":
			if move(v, dt):
				v.hidden = j.b.k == "hut"
				v.job = {"type": "hide", "b": j.b, "ph": "z"}
				if j.has("sx"):
					v.job.merge({"n": j.n, "sx": j.sx, "sy": j.sy})
		"hide":
			if not hostiles().any(func(w): return not w.leave and d2(w.x, w.y, v.x, v.y) < 49):
				if is_night() and j.b.k == "hut":
					v.job = {"type": "sleep", "b": j.b, "ph": "z"}
				else:
					v.hidden = false
					v.job = null
					if v.carry != null and v.carry.r != "clay":
						to_drop(v)
					else:
						v.carry = null
			elif j.has("sx"):
				_halka_kay(v, j, dt)
		"hunt":
			var d = j.deer
			var big: bool = j.pt != "deer"
			if not (wild.has(d) if big else deer.has(d)) or v.role != "hunt":
				v.job = null
				return
			j.rt -= dt
			if j.rt <= 0:
				j.rt = 1.2
				go_to(v, floori(d.x), floori(d.y))
			if big and v.hp < 40:
				v.job = null
				v.path = []
				v.cool = 8.0
				if not first.has("retreat"):
					first.retreat = 1
					toast.emit("%s yaralandı ve avdan çekildi." % v.name, true)
				return
			move(v, dt)
			var dd := d2(d.x, d.y, v.x, v.y)
			if not big and Don.atar(v) and j.get("nis", 1.0) > 0.0 and dd < Don.erisim(v, d, 0.8) + (1.5 if j.has("nis") else 0.0):
				j.nis = j.get("nis", 0.45) - dt   # nişan alır, sonra atar
				v.path = []
				v.an += dt * an_k
				v.face = 1 if (d.x - d.y) > (v.x - v.y) else -1
				if j.nis <= 0.0:
					Don.at(self, v, d.x, d.y)
			elif not big and dd < (Don.erisim(v, d, 0.8) + 2.5 if j.get("nis", 1.0) <= 0.0 else (0.0 if Don.atar(v) else Don.erisim(v, d, 0.8))):
				deer.erase(d)
				Don.yipran(self, v)
				add_hunt_p(1.0)
				xp_add(v, "hunt")
				var gn := roundi(8 * era_k("hunt") * (1.5 if pack else 1.0))
				Ilk.say(self, v, "f", gn)
				Yig.av(self, v, d.x, d.y, {"et": gn, "hd": 1, "b": 2})
				qc_add("hunt")
				if not first.has("hunt"):
					first.hunt = 1
					toast.emit("%s ilk geyiği avladı." % v.name, false)
					gain_kp(1, "ilk av")
			elif big and dd < minf(3.0, Don.erisim(v, d, 1.0)):
				var P: Dictionary = WILDP[j.pt]
				v.path = []
				d.tx = null
				d.wp = []
				d.av = t   # saldırıya uğradı: otlamayı bırakır, avcıya döner (draw_wild)
				d.face = 1 if (v.x - v.y) > (d.x - d.y) else -1
				j.hit -= dt
				v.an += dt * an_k
				v.face = 1 if (d.x - d.y) > (v.x - v.y) else -1
				if j.hit <= 0:
					j.hit = 0.9 / mult(v, "hunt")
					d.hp -= Don.vurus(self, v, Don.hedef(d))
					d.vt = t
					Don.at(self, v, d.x, d.y)
					Don.yipran(self, v)
					if d.hp <= 0:
						wild.erase(d)
						xp_add(v, "hunt", 1 if P.get("sm", false) else (2 if j.pt == "boar" else 4))
						# avcı yüzer, taşıyabildiğini alır; gerisi yerde kalır: ötekiler gelip taşır (yigin.gd)
						var etn: int = roundi(P.meat * era_k("hunt")) + int(P.bonus)
						Yig.av(self, v, d.x, d.y, {"et": etn, "hd": P.h, "b": P.b})
						qc_add("hunt")
						at_hint = Vector2(v.x, v.y)
						if not P.get("sm", false):
							toast.emit("%s bir %s avladı!%s" % [v.name, P.name, (" %d et, %d ham deri, %d kemik taşınacak." % [etn, P.h, P.b]) if P.bonus > 0 else ""], false)
						if not P.get("sm", false):
							stats.big = stats.get("big", 0) + 1
						add_hunt_p(0.4 if P.get("sm", false) else 1.5)
						vlog(v, "Bir %s avladı." % P.name)
						if not first.has("h_" + j.pt) and P.meat >= 10:
							first["h_" + j.pt] = 1
							gain_kp(2 if j.pt == "mammoth" else 1, "ilk " + P.name + " avı")
						return
				d.hit -= dt
				if d.hit <= 0 and P.dmg > 0 and dd < (1.6 if j.pt == "mammoth" else 1.2):
					d.hit = 2.6 if j.pt == "mammoth" else 1.8
					hurt(v, P.dmg)
					if v.hp <= 0:
						kill_vil(v, "avda %s tarafından öldürüldü" % P.name.to_lower())
						return
			elif v.path.is_empty() and j.rt > 0.9:
				v.job = null
		"fight":
			var w = j.wolf
			if not hostiles().has(w) or w.leave:
				v.job = null
				return
			if v.hp < WOUND_HP:
				# ağır yaralı: savaşı bırakıp sığınağa çekilir
				vlog(v, "Ağır yaralandı, savaştan çekildi.")
				if not first.has("wound"):
					first.wound = 1
					say("%s ağır yaralandı ve geri çekiliyor. Yaralılar iyileşene kadar savaşmaz." % v.name, true, v.x, v.y)
				start_flee(v)
				return
			j.rt -= dt
			if j.rt <= 0:
				j.rt = 0.8
				if d2(w.x, w.y, v.x, v.y) < 2.25 and seg_ok(v.x, v.y, w.x, w.y, 0):
					v.path = [Vector2(w.x, w.y)]
				else:
					go_to(v, floori(w.x), floori(w.y))
			move(v, dt)
			var reach := Don.erisim(v, w)
			if d2(w.x, w.y, v.x, v.y) < reach:
				v.path = []
				j.hit -= dt
				v.an += dt * an_k
				v.face = 1 if (w.x - w.y) > (v.x - v.y) else -1
				if j.hit <= 0:
					j.hit = 0.9 / mult(v, "hunt")
					w.hp -= Don.vurus(self, v, Don.hedef(w))
					Don.at(self, v, w.x, w.y)
					Don.yipran(self, v)
					if w.hp <= 0:
						kill_foe(w, v)
						xp_add(v, "hunt", 2)
						v.job = null
						if v.carry != null:
							to_drop(v)
		"fish":
			if j.ph == "go":
				if move(v, dt):
					v.face = 1 if j.spot.wa - j.spot.wb >= 0 else -1
					if Buz.dondu(self) and not Buz.hazir(self, v, j, Buz.KIR / mult(v, "fish")):
						if not first.has("icefish"):
							first.icefish = 1
							say("Su buz tuttu: %s buzu kırıp açtığı delikten balık tutuyor." % v.name, false, v.x, v.y)
						return
					j.ph = "work"
					v.timer = (Buz.TUT if j.has("buz") else (9.0 if season() == 3 else 5.5)) / mult(v, "fish") / Bal.hiz(self, j.spot.i + j.spot.wa, j.spot.j + j.spot.wb)
			elif j.ph == "kir":
				if Buz.kir(self, v, j, dt):
					j.ph = "work"
					v.an = 0.0
					v.timer = Buz.TUT / mult(v, "fish") / Bal.hiz(self, j.spot.i + j.spot.wa, j.spot.j + j.spot.wb)
			else:
				if j.has("buz"):
					Buz.basinda(self, v, j, dt)
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					xp_sefer(v, "fish")
					v.carry = {"r": "et", "n": yuk((4 if age >= 1 else 3) + (1 if tech.has("sal") else 0) + (1 if j.has("isk") else 0)), "k": "fish"}
					Bal.tut(self, j.spot.i + j.spot.wa, j.spot.j + j.spot.wb, v.carry.n)
					qc_add("fish")
					if not first.has("fish"):
						first.fish = 1
						toast.emit("%s ilk balığı tuttu." % v.name, false)
					to_drop(v)
		"scout":
			if j.ph == "go":
				if move(v, dt):
					j.leg += 1
					j.ph = "bak"   # vardığı yerde çevresine bakınır: uzun günde de keşif gününü alır
					v.timer = minf(20.0, emek(v, 2.0))
			else:
				v.timer -= dt
				v.face = 1 if int(v.timer / 2.5) % 2 == 0 else -1
				if v.timer <= 0:
					j.ph = "go"
					if j.leg >= 4 or not scout_leg(v, j.leg):
						vlog(v, "Keşiften döndü.")
						v.job = null
		"paint":
			if j.ph == "go":
				if move(v, dt):
					j.ph = "work"
					v.timer = 12.0 * SF
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					j.sp.done = true
					cult += 5.0
					vlog(v, "Mağara duvarına av sahneleri çizdi.")
					say("%s mağara duvarını resimlerle süsledi. Her gün kültür gelecek." % v.name, false, v.x, v.y)
					v.job = null
		"assault":
			if camp == null or not camp.atk:
				v.job = null
				return
			if move(v, dt):
				v.job = null
				v.cool = 0.3
		"douse":
			var tg: Dictionary = j.o
			if tg.get("burn", 0.0) <= 0.0:
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					j.ph = "work"
					v.timer = 2.0 if st.wa >= 1 else 4.0
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					if st.wa >= 1:
						st.wa -= 1
					tg.burn -= 7.0
					if tg.burn <= 0.0:
						tg.burn = 0.0
						burning.erase(tg)
						bburn.erase(tg)
						if not first.has("douse"):
							first.douse = 1
							say("%s ateşi söndürdü." % v.name, false, v.x, v.y)
						vlog(v, "Bir yangını söndürdü.")
					v.job = null
		"hearth":
			if not hearth_time() or hostile_active() or wk() == "rain" or v.sick:
				v.job = null
				v.cool = randf() * 0.8   # dağılırken herkes aynı anda kalkmasın
				return
			if j.ph == "go":
				if move(v, dt):
					j.ph = "sit"
			elif v.child:
				_child_play(v, j, dt)
				if hearth_d != day and day_frac() >= 0.94:
					_hearth_bond()
			else:
				_halka_kay(v, j, dt)
				v.an += dt * an_k
				if hearth_d != day and day_frac() >= 0.94:
					_hearth_bond()
		"oyun":
			Oyn.adim(self, v, j, dt)
		"dance":
			if not senlik_vakti() or hostile_active() or v.sick or is_night() or hearth_time():
				v.job = null
				v.cool = randf() * 0.8
				return
			var dp := dance_pos(j)
			if j.ph == "go":
				if move(v, dt):
					j.ph = "work"
			else:
				# halkadaki yerine yetiş, sonra halkayla birlikte dön
				var ox: float = v.x
				var oy: float = v.y
				var kk := minf(1.0, dt * 4.0)
				v.x += (dp.x - v.x) * kk
				v.y += (dp.y - v.y) * kk
				if _rot[int(j.ring)]:
					var sxd: float = (v.x - v.y) - (ox - oy)
					if absf(sxd) > 0.0008:
						v.face = 1 if sxd > 0 else -1
				else:
					var ff := fire()
					v.face = 1 if (ff.i - ff.j) > (v.x - v.y) else -1   # halay: yüzü ateşe dönük
				v.an += dt * an_k
		"shaman":
			if not bld.has(j.b):
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					j.ph = "work"
					v.timer = emek(v, (8.0 if j.rit != "" else 10.0) / mult(v, "heal"))
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					xp_add(v, "heal")
					if j.rit != "":
						do_ritual(j.rit, v)
					else:
						cult += 1.0
					v.job = null
		"bury":
			var bd: Dictionary = j.body
			if not bodies.has(bd):
				release(v)
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					v.carry = {"r": "body", "n": 1, "k": "body"}
					if go_to(v, j.g.i, j.g.j):
						j.ph = "back"
					else:
						release(v)
						v.job = null
			elif j.ph == "back":
				bd.x = v.x
				bd.y = v.y
				if not bld.has(j.g):
					release(v)
					v.job = null
				elif move(v, dt):
					j.ph = "dig"
					v.timer = 4.0 * SF
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					v.carry = null
					bodies.erase(bd)
					j.g.gn = int(j.g.get("gn", 0)) + 1
					j.rel = true
					add_mood(6 if tore.has("gom") else 4, 3)
					cult += 3.0 if tore.has("gom") else 1.0
					vlog(v, "%s toprağa verdi." % ek(bd.name, "i"))
					say("%s toprağa verildi. Kabile biraz rahatladı." % bd.name, false, j.g.i + 0.5, j.g.j + 0.5)
					v.job = null
		"water":
			if j.b != null and not bld.has(j.b):
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					var frozen: bool = j.b == null and Buz.dondu(self)
					j.ph = "draw"
					v.timer = (1.5 if j.b != null else (2.6 if frozen else 2.0)) / mult(v, "gather")
					if j.b == null:
						v.face = 1 if j.spot.wa - j.spot.wb >= 0 else -1
					else:   # ip çeken köylü kuyuya döner
						v.face = 1 if (j.b.i - j.b.j) - (v.x - v.y) >= 0 else -1
					if frozen and not first.has("ice"):
						first.ice = 1
						say("Dere dondu: %s buzu kırıp su alıyor, uzun sürüyor. Kuyu kışın da akar." % v.name, false, v.x, v.y)
					if frozen:   # delik kapalıysa önce kırar (ph "kir")
						Buz.hazir(self, v, j, Buz.KIR_SU / mult(v, "gather"))
			elif j.ph == "kir":
				if Buz.kir(self, v, j, dt):
					j.ph = "draw"
					v.timer = 2.6 / mult(v, "gather")
			else:
				if j.has("buz"):
					Buz.basinda(self, v, j, dt)
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					var n := yuk(water_carry())
					if j.b != null:
						n = mini(n, j.b.wy)
						j.b.wy -= n
					xp_sefer(v, "gather")
					if n <= 0:
						v.job = null
						return
					v.carry = {"r": "wa", "n": n, "k": "well" if j.b != null else "river"}
					if not first.has("water"):
						first.water = 1
						say("%s %s su getiriyor." % [v.name, "kuyudan" if j.b != null else "dereden"], false, v.x, v.y)
					to_drop(v)
		"clay":
			if not bld.has(j.w):
				v.job = null
				v.carry = null
				return
			if j.ph == "go":
				if move(v, dt):
					j.ph = "dig"
					v.timer = emek(v, 3.0 / mult(v, "pottery"))
					v.face = 1 if j.spot.wa - j.spot.wb >= 0 else -1
			elif j.ph == "dig":
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					v.carry = {"r": "clay", "n": 1, "k": "clay"}
					if go_to(v, j.w.i, j.w.j):
						j.ph = "back"
					else:
						v.carry = null
						v.job = null
			elif j.ph == "back":
				if move(v, dt):
					j.ph = "shape"
					v.timer = emek(v, 5.0 / mult(v, "pottery"))
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					v.carry = null
					if st.yk < 1:   # bu arada yakacak bitti
						v.job = null
						v.cool = 1.0
						return
					st.p += 1
					st.yk -= 1
					xp_add(v, "pottery")
					if not first.has("pot"):
						first.pot = 1
						toast.emit("İlk çömlek yapıldı: %d yiyecek bozulmaktan korunuyor." % roundi(10 * GU), false)
					v.job = null
		"farm":
			var f = j.b
			if not bld.has(f):
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					if f.stage == "growing" or (f.stage == "empty" and ekilecek(f) == ""):
						release(v)
						v.job = null
						return
					j.ph = "work"
					j.what = "harvest" if f.stage == "ripe" else "plant"
					v.timer = emek(v, (4.0 if j.what == "harvest" else 3.5) * GU * (0.25 + 0.75 * f.u) / mult(v, "farm"), SF, 2.0 if j.what == "harvest" else 1.0)
					j.tt = v.timer
			else:
				v.timer -= dt
				v.an += dt * an_k
				if f.w * f.h > 1:
					# çalışırken sıra boyunca ilerler: önce bir sıra, dönüşte öteki; uzun işte gidip gelmeyi yineler
					var tt: float = maxf(0.01, float(j.get("tt", 4.0)))
					var fr: float = fmod(clampf(1.0 - v.timer / tt, 0.0, 0.999) * maxf(1.0, roundf(tt / 8.0)), 1.0) * 2.0
					var tx: float = f.i + 0.3 + (f.w - 0.6) * (fr if fr < 1.0 else 2.0 - fr)
					var ty: float = f.j + f.h * (0.3 if fr < 1.0 else 0.7)
					if absf(tx - v.x) > 0.02:
						v.face = 1 if tx > v.x else -1
					v.x = move_toward(v.x, tx, dt * 1.2)
					v.y = move_toward(v.y, ty, dt * 1.2)
				if v.timer <= 0:
					release(v)
					xp_add(v, "farm")
					if j.what == "plant":
						f.erase("ns")
						var ek := ekilecek(f)   # tohum ekim bitince düşer (bu arada tükenmiş ya da kış gelmiş olabilir)
						if ek != "":
							st["to_" + ek] -= seed_need(f)
							f.ck = ek
						f.stage = "growing" if ek != "" else "empty"
						f.g = 0.0
						v.job = null
						v.cool = 0.3
					else:
						f.stage = "empty"
						f.g = 0.0
						var ekn := _ck(f)
						var E: Dictionary = EKIN[ekn]
						f.ck = ""
						f.ns = true   # biçilmiş: ekilene dek anız görünür (yalnız görüntü)
						v.carry = {"r": "ta" if E.get("ta", false) else "f", "n": maxi(1, roundi(grain_k() * f.fert * f.u * E.y)), "k": "grain"}
						add_seed(ekn, seed_need(f) + (1 if randf() < 0.5 * f.u else 0))   # tohumluk ayrılır: ekilen kadar, bazen fazlası
						if E.get("ta", false) and count("pen") > 0:
							v.carry.ek = {"sm": maxi(1, v.carry.n / 2)}   # sapından saman
						if E.has("lif"):
							var ln := maxi(1, roundi(E.lif * f.fert * f.u))
							if E.y <= 0.0:
								v.carry = {"r": "li", "n": ln, "k": "lif"}
							else:
								v.carry.ek = {"li": ln}
						qc_add("harvest")
						f.fert = clampf(f.fert - E.so, 0.4, maxf(1.0, f.fert))
						if f.fert < 0.6 and warned.get("fert", -1) <= day:
							warned["fert"] = day + 5
							say("Bir tarlanın toprağı yoruldu. Kartından dinlendir.", false, f.i + 0.5, f.j + 0.5)
						if not first.has("harvest") and (v.carry.r == "f" or v.carry.r == "ta"):
							first.harvest = 1
							toast.emit("İlk hasat yapıldı: %d %s.%s" % [v.carry.n, RESN[v.carry.r], " Tahıl lapa olarak yenir; öğütüp ekmek yaparsan daha çok doyurur." if v.carry.r == "ta" else ""], false)
						to_drop(v)
		"craft":
			if not bld.has(j.b):
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					if craft_ready(j.kind) != "ok":
						v.job = null
						v.cool = 1.0
						return
					j.ph = "work"
					v.timer = emek(v, (6.0 if j.kind == "tool" else 7.0) / mult(v, "craft"))
					if j.kind == "tool" and KuleOk.gerek(self) and KuleOk.yok(self) == "" and (KuleOk.acil(self) or (tool_ready() != "ok" and Don.sirada(self) == null) or randf() < 0.25):
						j.okd = true
					elif j.kind == "tool":
						Don.sec(self, j, tool_ready() == "ok")
						if j.has("gr") and j.gr.t:
							v.timer *= 0.5   # tamir kısa sürer
					else:
						j.item = Giy.sirada(self)
						if j.item == "" or j.item == "?":
							v.job = null
							v.cool = 1.0
							return
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					# malzeme iş bitince harcanır: yarıda kalan iş malzeme yakmaz
					if j.has("okd"):
						if not KuleOk.bitir(self):
							v.job = null
							return
					elif j.has("gr"):
						if not Don.bitir(self, j):
							v.job = null
							return
					elif j.kind == "tool":
						if tool_ready() != "ok":
							v.job = null
							return
						alet_yap()
					else:
						j.bz = Don.bakir_zirh(self)   # zırha bakır pul dikilecek mi (malzemesi birazdan düşer)
						if not (Giy.yeter(self, "tamir") if j.get("item", "c") == "tamir" else Giy.harca(self, j.get("item", "c"))):   # tamirin derisini zirh_onar düşer
							v.job = null
							return
					var bz: bool = j.get("item", "") == "ar" and j.get("bz", false)
					if j.has("gr") or j.has("okd"):
						pass
					elif j.kind == "tool":
						if not first.has("tool"):
							first.tool = 1
							gain_kp(1, "ilk alet yapıldı")
					elif j.get("item", "c") == "tamir":
						Don.zirh_onar(self)
					elif j.get("item", "c") == "ar":
						var zk := "ab" if bz else "ar"
						st[zk] = int(st.get(zk, 0)) + 1
						if not first.has("armor"):
							first.armor = 1
							toast.emit("İlk deri zırh dikildi. Zırhlı avcı ve bekçiler daha az yaralanır.", false)
					elif j.get("item", "c") == "kc":
						st.kc = int(st.get("kc", 0)) + 1
						if not first.has("kislik"):
							first.kislik = 1
							gain_kp(1, "ilk kışlık dikildi")
					else:
						st.c += 1
						if not first.has("cloth"):
							first.cloth = 1
							gain_kp(1, "ilk giysi dikildi")
					xp_add(v, "craft")
					v.job = null
		"zin":
			Zin.isle(self, v, dt)
		"tasi":
			Yig.isle(self, v, dt)
		"okt":
			KuleOk.isle(self, v, dt)
		"dik":
			Orm.isle(self, v, dt)
		"kaz":
			Mad.isle(self, v, dt)
		"bakim":
			Agil.isle(self, v, dt)
		"yar":
			Odun.isle(self, v, dt)
		"ot":
			Sifa.isle(self, v, dt)
		"heal":
			var pt = j.p
			if not vil.has(pt) or not (pt.sick or Sifa.yarali(self, pt)):
				v.job = null
				return
			if j.ph == "go":
				j.rt -= dt
				if j.rt <= 0:
					j.rt = 1.5
					go_to(v, floori(pt.x), floori(pt.y))
				if move(v, dt) and d2(pt.x, pt.y, v.x, v.y) < 2.5:
					j.ph = "work"
					v.timer = emek(v, 4.0 / mult(v, "heal"))
					j.ot = st.ot > 0
			else:
				v.timer -= dt
				v.an += dt * an_k
				if v.timer <= 0:
					Sifa.tedavi(self, v, pt)
					v.job = null
		"tame":
			var an = j.a
			if not wild.has(an) or not bld.has(j.pen) or (an.pen != null and j.ph == "go"):
				if an != null:
					an.follow = null
				v.job = null
				return
			if j.ph == "go":
				j.rt -= dt
				if j.rt <= 0:
					j.rt = 1.5
					go_to(v, floori(an.x), floori(an.y))
				move(v, dt)
				if d2(an.x, an.y, v.x, v.y) < 1:
					v.path = []
					j.ph = "work"
					v.timer = emek(v, 4.0 / mult(v, "herd"))
			elif j.ph == "work":
				v.timer -= dt
				v.an += dt * an_k
				an.tx = null
				an.wp = []
				if v.timer <= 0:
					an.follow = v
					if go_to(v, j.pen.i, j.pen.j, false):
						j.ph = "back"
					else:
						an.follow = null
						v.job = null
			elif move(v, dt):
				an.follow = null
				an.pen = j.pen
				qc_add("tame")
				an.x = j.pen.i + (1.4 if an.t == "bison" else 0.1)
				an.y = j.pen.j + (0.2 if an.t == "bison" else 0.15)
				xp_add(v, "herd")
				if an.t == "bison":
					an.t = "ox"
					an.hp = WILDP.ox.hp
					an.erase("hd")
					toast.emit("%s bir bizonu alıştırdı: artık sabanı öküz çekiyor, hasat artacak." % v.name, false)
				else:
					toast.emit("%s bir %s evcilleştirdi." % [v.name, WILDP[an.t].name], false)
				if not first.has("tame"):
					first.tame = 1
					gain_kp(1, "ilk hayvan evcilleştirildi")
				v.job = null
		"watch":
			if not bld.has(j.b) or v.role != "guard" or v.sick:
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					j.ph = "work"
			else:
				v.an += dt * an_k * 0.3
		"saga":
			Saga.is_yap(self, v, j, dt)
		"imece":
			Ime.is_yap(self, v, j, dt)
		"goto":
			if move(v, dt):
				v.job = null
				v.cool = 5.0
		"wander":
			if move(v, dt):
				v.job = null
				v.cool = 1.0 + randf() * 2
		"devsir":
			Bah.adim(self, v, j, dt)
		"sepet":
			Bal.adim(self, v, j, dt)
		"yemis":
			Yem.isle(self, v, dt)
		"anma":
			Anma.adim(self, v, j, dt)
		"kayik":
			Isk.adim(self, v, j, dt)
		"dugun":
			Dug.adim(self, v, j, dt)
		"kis":
			Kis.adim(self, v, j, dt)
		"yardim":
			Coc.adim(self, v, j, dt)
		"bos":
			Bos.adim(self, v, j, dt)
		"rest":
			if j.ph == "go":
				if move(v, dt):
					j.ph = "sit"
				return
			if j.has("b"):
				var yr := Sus.yer(j.b, int(j.n))
				v.x += (yr.x - v.x) * minf(1.0, dt * 4.0)
				v.y += (yr.y - v.y) * minf(1.0, dt * 4.0)
			v.timer -= dt
			if v.timer <= 0:
				v.fat = 0.0
				v.job = null
		"visit":
			var o = vil_by_id(int(j.o))
			if o == null:
				v.job = null
			elif move(v, dt):
				_visit_done(v, o)
				v.job = null
				v.cool = 2.0 + randf() * 2


# ---------------- gün ----------------
## kışa 3 gün ve 1 gün kala: yiyecek ya da odun yetmeyecekse eksik miktarı söyler
func winter_warn() -> void:
	if season() != 2 or vil.is_empty():
		return
	var fc := forecast()
	if fc.to_winter == 5 and count("odunluk") == 0 and not fc.ok_wood:
		toast.emit("Kışa 5 gün var. " + Odun.uyari(self), true)
	if not (fc.to_winter in [3, 1]):
		return
	var miss := []
	if not fc.ok_food:
		miss.append("%d yiyecek" % (fc.need_food - yiyecek()))
	if not fc.ok_wood:
		miss.append("%d yakacak" % (fc.winter_wood - int(st.yk)))
	if miss.is_empty():
		return
	var w := "yarın" if fc.to_winter == 1 else "%d gün sonra" % fc.to_winter
	toast.emit("Kış %s geliyor ve %s eksik! %s" % [w, " ve ".join(miss), "Toplayıcı, avcı ya da oduncu ekle." if fc.ok_wood or count("odunluk") > 0 else Odun.ogut(self)], true)

func new_day() -> void:
	Ilk.bahar(self)
	Sifa.gun(self)
	tribe_day()
	migrant_day()
	var s := season()
	var pop := vil.size()
	if weather != null and day >= weather.until:
		toast.emit("%s sona erdi." % WEATHER[weather.k], false)
		weather = null
	winter_warn()
	if day % SDAYS == 0:
		toast.emit("Kış geldi. Ocak her gün %d yakacak ister." % Odun.gunluk(self) if s == 3 else "%s başladı." % SEASONS[s], false)
		if s == 0 and day > 0:
			respawn_wild()
		if s == 2:
			var fc := forecast()
			if not fc.ok_food or not fc.ok_wood:
				toast.emit("Kışa hazırlık: bahara kadar %d yiyecek ve %d yakacak gerekiyor." % [fc.need_food, fc.winter_wood], true)
			if fc.cap_short:
				toast.emit("Kışın yiyeceği depoya sığmıyor (%d gerekir, yer %d): depo kur ya da ambara yükselt." % [fc.store_need, scap()], true)
		if s == 0:
			for h in herds.size():
				if hunt_p > 5.0:
					break
				if deer.filter(func(d): return d.h == h).size() < 6:
					for k in 2:
						deer.append(_deer(herds[h].x, herds[h].y, h))
		if weather == null and day > 0:
			var rr := randf()
			if s == 1 and rr < 0.4:
				set_weather("drought", 3 + randi() % 2)
			elif s == 3 and (rr < (0.75 if mtype == "tundra" else 0.45) or scen == "kuzey"):
				set_weather("harsh", SDAYS)
		if s == 3:
			var lost := 0
			for b in bld:
				if b.k == "field" and b.stage != "empty" and not EKIN[_ck(b)].get("ks", false):
					lost += 1
					b.stage = "empty"
					b.g = 0.0
					for v in vil:
						if v.job != null and v.job.type == "farm" and v.job.b == b:
							release(v)
							v.job = null
			if lost:
				toast.emit("Hasat edilmeyen ekinler dondu.", true)
	if weather == null and (s == 0 or s == 2) and day % SDAYS != 0 and randf() < 0.22:
		set_weather("rain", 1 + (1 if randf() < 0.5 else 0))
	upd_pack()
	for q in roundi(GU):   # uzun günde köylüler daha çok görüşür
		social_day()
	culture_day()
	nature_day()
	hist.append([day, vil.size(), yiyecek(), int(st.w), int(st.s)])
	if hist.size() > 400:
		hist = hist.slice(hist.size() - 400)
	var pens: Array = []
	if tech.has("gubre"):
		pens = bld.filter(func(b): return b.k == "pen" and b.done and wild.any(func(a): return a.pen == b))
	if mgr.on and season() < 2:
		var fl := bld.filter(func(b): return b.k == "field" and b.done)
		var nrest := fl.filter(func(b): return b.rest).size()
		for b in fl:
			if nrest * 2 >= fl.size():
				break
			if not b.rest and b.stage == "empty" and b.fert < 0.5:
				b.rest = true
				nrest += 1
				say("Toprağı yorulan bir tarla dinlenmeye bırakıldı.", false, b.i + 0.5, b.j + 0.5)
	for b in bld:
		if b.k != "field" or not b.done:
			continue
		var fmax := 1.0
		# kış nadası: kışın ekim olmaz, toprak kendini toparlar
		var add := (0.12 if b.rest else (0.08 if season() == 3 else 0.02)) if b.stage == "empty" else 0.0
		for p in pens:
			if d2(p.i, p.j, b.i, b.j) < 64:
				add += 0.04
				fmax = 1.2
				break
		if Sel.verimli(self, b.i, b.j):   # taşkının bıraktığı kara çamur
			fmax = Sel.VERIM
		b.fert = minf(fmax, b.fert + add)
		if b.rest and b.fert >= fmax:
			b.rest = false
			say("Dinlenen tarla yeniden ekime hazır.", false, b.i + 0.5, b.j + 0.5)
	var harsh := wk() == "harsh"
	day_water()
	var need := ceili(agiz() * DK * (1.5 if s == 3 else 1.0) * (1.25 if harsh else 1.0) * (1.0 + mini(40, maxi(0, pop - 20)) * 0.01) * tore_food() * diff_food())
	var hungry := false
	var cold := false
	kopek_ac = yiyecek() < need
	var short_n := 0   # bugün aç kalan (derin kıtlıkta ölüm sınırı buna bağlı)
	if yiyecek() >= need:
		Zin.ye(self, need)
		for v in vil:
			v.hunger = maxi(0, v.hunger - 1)
	else:
		# yetmeyen yiyecek paylaştırılır: en aç olanlar önce doyar (eskiden kalan yiyecek silinip herkes aç kalıyordu)
		var fed_n := floori(vil.size() * float(yiyecek()) / float(maxi(1, need)))
		for yr in ["f", "et", "ke", "ta", "un", "fi"]:
			st[yr] = 0
		hungry = true
		short_n = vil.size() - fed_n
		var order := vil.duplicate()
		order.sort_custom(func(a, b): return a.hunger > b.hunger)
		for q in order.size():
			if q < fed_n:
				order[q].hunger = maxi(0, order[q].hunger - 1)
			else:
				order[q].hunger += 1
		if fed_n > 0:
			toast.emit("Yiyecek yetmedi: %d kişi aç kaldı!" % (vil.size() - fed_n), true)
		else:
			toast.emit("Yiyecek bitti. Kabile aç!", true)
	# iş aletleri kullanıldıkça eskir: eldeki her alet günde 1/ömür, ömrü dolan kırılır
	tw += mini(int(st.t), adults().size()) / TOOL_OM[clampi(roundi(tq), 0, 3)]
	while tw >= 1.0:
		tw -= 1.0
		st.t = maxi(0, st.t - 1)
	if s == 3:
		Giy.eskit(self)
	var cig := false   # ocak sönük: yemek çiğ yenir, hastalık artar
	if s != 3 and not Odun.yak(self, Odun.pisir(self)):
		cig = true
		sonuk_d = day
		if warned.get("cig", -1) <= day:
			warned["cig"] = day + gs(3)
			toast.emit("Yakacak bitti: yemek pişmedi, çiğ yenince hastalık artar.%s" % (" " + Odun.ogut(self)), true)
	if s == 3:
		if not Odun.yak(self, Odun.gunluk(self)):   # yalnız yakacak: düz odun yanmaz
			cold = true
			sonuk_d = day
			short_n = vil.size()
			for v in vil:
				v.hunger += 1
			cig = true
			toast.emit("Yakacak bitti, ocak söndü. Kabile üşüyor!%s" % (" " + Odun.ogut(self)), true)
	var rate := (0.1 if s == 1 else (0.02 if s == 3 else 0.06)) * (0.5 if Mad.tuzla(self) else 1.0) * (1.0 - 0.1 * trad_lv("ocak")) * Ara.eksi(self, "is") * Zor.bozul(self)
	var etl := ceili(int(st.et) * minf(1.0, rate * 4.0))   # çiğ et çabuk kokar: ya yenir ya kurutulur
	st.et -= etl
	if etl >= 4 and warned.get("et", -1) <= day:
		warned["et"] = day + gs(5)
		toast.emit("%d çiğ et koktu.%s" % [etl, " Kurutucu ata, et kurutulsun." if count("rack") > 0 else (" Kurutma çardağı kur." if tech.has("kurutma") else " Gelişim: Yiyecek kurutma.")], false)
	var loss := floori(maxi(0, st.f - roundi(korunan())) * rate)
	if loss > 0:
		st.f -= loss
		if (not first.has("decay") and loss >= 3) or loss >= 6:
			first.decay = 1
			toast.emit("%d yiyecek bozuldu.%s" % [loss, " Çömlek yap!" if st.p < 3 else " Daha çok çömlek gerek."], false)
	var n_cold := Giy.dagit(self)
	if s == 3:
		if n_cold and day % SDAYS == 0:
			toast.emit("%d köylü giysisiz, soğuktan hastalanabilir.%s" % [n_cold, " Dikimevinde giysi dik." if tech.has("deri") else " Gelişim: Deri giysiler."], true)
	Bah.gun(self)
	Bal.gun(self)
	Yem.gun(self)
	Anma.gun(self)
	Kpk.gun(self)
	var variety := 0
	var suslu := Sus.huzur(self)
	for k in food_today:
		variety += 1
	for k in food_yest:
		if not food_today.has(k):
			variety += 1
	Ev.dagit(self)
	var shelter := pop <= cap()   # ocağın başında iki kişilik yer var; fazlası açıkta
	var old_bodies := bodies.filter(func(bd): return day - bd.d >= gs(2)).size()
	# herkese ortak pay bir kez hesaplanır (kalabalık köyde gün başı takılmasın)
	var ortak: float = 40 - beklenti() - mini(3, old_bodies) * (4 if tore.has("gom") else 3) + cesit_hap(variety) + suslu - (15 if cold else (5 if cig else 0)) - (6 if harsh else 0) - (3 if wk() == "drought" else 0) + (6 if yiyecek() > pop * 8 * GU else 0) - (roundi(6.0 * lapa) if tech.has("ekmek") else 0) + (3 if st.p > 0 else 0) + faith_bonus() + mood_bonus() + chief_hap() + Ara.etki(self, "ezgi") + Key.mevsim(self)
	var ham := 0.0
	var alisik := Key.pay(self)
	for v in vil:
		if v.hunger == 0 and v.th == 0:
			v.hp = mini(100, v.hp + 25)
		var target: float = ortak - v.th * 15 + social_hap(v) + (8 if int(v.ev) >= 0 else (0 if shelter else -12)) - v.hunger * 15 + ((8 if int(v.get("oyd", -9)) >= day - 1 else 5) if v.child else 0) - (12 if v.cold else 0) - (10 if v.sick else 0) + trait_hap(v) + (4 if int(v.get("hd", -9)) >= day - 1 else 0) + tore_hap(v) + mem_hap(v)
		ham += target
		target = Key.hedef(self, target, alisik)
		v.hap = clampf(v.hap + (target - v.hap) * gp(0.35), 0, 100)
	hap_ham = ham / maxf(1.0, vil.size())
	Key.gun(self, hap_ham)
	cesit = variety
	food_yest = food_today
	food_today = {}
	# bulaşma hasta oranıyla büyür: kalabalık köyde tek hasta salgın başlatmasın
	var any_sick: float = minf(0.04, 0.1 * vil.filter(func(v): return v.sick).size() / maxf(1.0, vil.size()))
	var wr: int = water_src.get("river", 0)
	var wt: int = wr + int(water_src.get("well", 0))
	var dirty: float = (0.015 * float(wr) / wt * (1.6 if wk() == "drought" else 1.0)) if wt > 0 else 0.0
	dirty += 0.012 * bodies.filter(func(bd): return day - bd.d >= gs(2)).size()
	if buffs.get("sifa", -1) >= day:
		dirty *= 0.5
	water_src = {}
	var soguk := Zor.soguk_al(self)
	var hk: float = (0.5 if buffs.get("sifa", -1) >= day else 1.0) * Zor.hasta(self) * (0.5 if struggling() else 1.0) * (1.0 - 0.1 * trad_lv("sifa")) * Ara.eksi(self, "merhem") * (0.7 if tore.has("kapali") else 1.0) * chief_sick() * (0.5 + 0.5 * safe_k())
	for v in vil.duplicate():
		if v.sick:
			v.sick_d += 1
			if v.sick_d >= gs(3) and randf() < gp(0.5):
				v.sick = 0
				v.sick_d = 0
				toast.emit("%s kendi kendine iyileşti." % v.name, false)
				vlog(v, "Hastalığı geçti.")
			elif v.sick_d >= gs(2) and day >= FIRST_SAFE and randf() < gp((0.05 if count("healer") > 0 else 0.09) * (0.65 if tech.has("bitki") else 1.0) * safe_k() * Sinav.olum(self) * Zor.olum(self)):
				kill_vil(v, "hastalıktan öldü")
				if over:
					return
		else:
			var ch: float = hk * (0.4 if v.get("tr", "") == "dayanikli" else 1.0) * ((0.12 if v.cold else 0.0) + dirty + (0.012 if variety <= 1 else 0.0) + soguk + any_sick + (0.03 if cig else 0.0) + (0.04 if harsh and not v.get("kg", false) else 0.0))
			if randf() < gp(ch) and int(v.get("bag", -1)) < day:   # otla iyileşen bir süre hastalanmaz
				v.sick = 1
				v.sick_d = 0
				at_hint = Vector2(v.x, v.y)
				vlog(v, "Hastalandı.")
				if dirty > 0.008 and not first.has("dirty"):
					first.dirty = 1
					toast.emit("Dere suyu hastalık taşıyabilir. Kuyu suyu temizdir.%s" % ("" if tech.has("kuyu") else " Gelişim: Kuyu kazma."), true)
				toast.emit("%s hastalandı.%s" % [v.name, "" if count("healer") else (" Şifacı kulübesi kur." if tech.has("otlar") else " Gelişim: Şifalı otlar.")], true)
	Agil.gun(self)
	Yig.gun(self)
	for m in [6, 8, 10, 12, 15, 20]:
		if vil.size() >= m and not first.has("pop%d" % m):
			first["pop%d" % m] = 1
			gain_kp(1, "nüfus %d oldu" % m)
	if day > 0 and day % (SDAYS * 4) == 0:
		gain_kp(roundi(GU), "bir yıl daha atlatıldı")
		Oyku.yil(self)
		if seeds_all() < 4 and count("field") > 0:   # tarla tohumsuz kalıp köy kilitlenmesin
			add_seed("arpa", 4)
			toast.emit("Tohum bitmişti: yaşlılar kırdan 4 avuç yabani arpa topladı.", false)
		var fs := field_short()
		if fs > 0:
			toast.emit("Tarla az: %d kişiye %d kare tarla. Bu yıl %d kare daha açılmazsa kışa yiyecek yetmeyebilir." % [vil.size(), count("field") * 4, fs * 4], true)
	if day % gs(8) == 0 and count("totem"):
		gain_kp(mini(2, count("totem")), "atalara saygı")
	age_day()
	if tech.has("muhur") and day % 5 == 0:
		gain_kp(roundi(GU), "mühürlü kayıtlar")
	if day % gs(10) == gs(10) / 2 and vil.any(func(v): return v.age >= 45):
		gain_kp(1, "yaşlılar bilgilerini aktarıyor")
	# patikalar her gün biraz silinir (çoğu kare hiç çiğnenmemiştir); eşiğin altına inenin yol ağırlığı da düzelir
	var g0: AStarGrid2D = _grids[0] if not _wdirty and _grids.size() == 3 else null
	var sil := pow(0.9, GU)
	for k in wear.size():
		var w := wear[k]
		if w == 0.0:
			continue
		wear[k] = w * sil
		var on := 1 if wear[k] > 25 else 0
		if g0 != null and on != _wst[k]:
			_wst[k] = on
			g0.set_point_weight_scale(Vector2i(k % N, k / N), _w0(k))
	moods = moods.filter(func(m): return m.until > day)
	stats.maxpop = maxi(stats.get("maxpop", 0), vil.size())
	if trader != null and day >= trader.until:
		say("Tüccar kafilesi yola çıktı.", false, trader.x, trader.y)
		trader_walk(trader, true)
		trader = null
		trader_next = day + gs((5 + randi() % 3 if age >= 3 else 10 + randi() % 6) - (2 if saga.perk.has("kehribar") else 0))
	elif trader == null and day >= trader_next:
		spawn_trader()
	great_day()
	Sinav.gun(self)
	Ara.gun(self)
	Ist.gun(self)
	Bas.gun(self)
	chief_day()
	Saga.gun(self)
	if event == null and succ and not adults().is_empty():
		event = make_event("reis")
	elif event == null and Sef.sira(self):
		event = Sef.kart(self)
	elif event == null and Bas.sira(self):
		event = Bas.kart(self)
		last_event = day
	elif event == null and faith_ask:
		faith_ask = false
		event = make_event("inanc")
	elif event == null and day > 0 and vil.size() >= 3 and not hostile_active() and (tut < 0 or day >= SDAYS * 4) and sofra() >= senlik_bedel() * 2 and (s == 2 and day % SDAYS == SDAYS - 1):   # yılda bir, hasatta (bahar şenliği hasadın 6 gün ardından geliyordu: çok sıktı)   # kurt/akın varken şenlik önerilmez
		event = make_event("senlik")
		last_event = day
	elif event == null and Saga.sira(self):
		event = Saga.kart(self)
		last_event = day
	elif event == null and Ime.sira(self):
		event = Ime.kart(self)
		last_event = day
	elif event == null and _story_pop():
		last_event = day
	elif event == null and day >= gs(4) and (tut < 0 or day >= SDAYS * 4) and day - last_event >= gs(EV_GAP) and randf() < gp(EV_P):
		roll_event()
	if diff > 0 and day >= gs(45) and age >= 2 and horde_at < 0:
		horde_at = day + gs(20 + randi() % 15)
	var hg: int = Sinav.akin_once(self) if Sinav.olur(self) else gs(5)   # hazırlık listesi de bu gün açılır
	if horde_at > 0 and horde_at - day == hg:
		toast.emit("Gözcüler haber getirdi: büyük bir akıncı ordusu %d gün içinde burada olacak! Avcı, silah ve kule hazırla.%s" % [hg, " Hazırlık listesi sağ üstte." if Sinav.olur(self) else ""], true)
	elif horde_at > 0 and horde_at - day > 0 and horde_at - day <= 2:
		toast.emit("Büyük akına %d gün kaldı!" % (horde_at - day), true)
	if raid_at < 0 and diff > 0 and raid_ready():
		raid_at = day + gs(5 + randi() % 5)
	if raid_at >= 0 and day == raid_at - 1 and struggling():
		raid_at += gs(3)   # köy zor durumda: akın birkaç gün gecikir
	elif raid_at >= 0 and day == raid_at - 1:
		var rt0 = raid_tribe()
		if rt0 != null and rt0.found and rt0.rel < Zor.dost(self):
			toast.emit("%s savaşçıları yola çıktı. Yarın akın olabilir!" % rt0.n, true)
		elif rt0 == null or rt0.rel < Zor.dost(self):
			toast.emit("Uzakta yabancı bir kabilenin dumanı görüldü. Yarın akın olabilir!", true)
	if diff > 0 and day >= (gs(8) if scen in ["kosu", "gunluk"] else SDAYS * 4) and s < 2 and bears.is_empty() and not struggling() and randf() < gp(0.12 if diff == 1 else 0.2):
		spawn_bear()
	# açlık (≥3) ve susuzlukta günde bir ölüm; yiyeceğin yetmediği günlerde büyük köyde her 30 kişiye bir
	# (en aç olanlar önce): 120 kişilik köyde kıtlık 40 gün süren bir erime olmasın. Açlığı 5'i geçen herkesi
	# öldürmek (ya da aç kalanların %15'ini) ölçümde dört koşudan üçünde köyü bitirdi: kışa eksik yiyecekle
	# giren köy baharda ekin yetişene kadar ölüm sarmalına giriyordu
	var lim := 1 if short_n == 0 else maxi(1, vil.size() / DEEP_PER)
	var dq := vil.duplicate()
	dq.shuffle()
	dq.sort_custom(func(a, b): return a.hunger > b.hunger)
	var died := 0
	for v in dq:
		if over or died >= lim or v.hunger < 3:
			break
		died += 1
		kill_vil(v, "soğuktan öldü" if cold and not hungry else "açlıktan öldü")
	if died == 0 and not over:
		for v in vil.duplicate():
			if v.th >= 3:
				kill_vil(v, "susuzluktan öldü")
				break
	if over:
		return
	for v in vil.duplicate():
		if not v.child and randf() < gp(old_death_p(v)):
			_elder_legacy(v)
			kill_vil(v, "yaşlılıktan öldü")
			break
	if over:
		return
	var ah := avg_hap()
	# doğum: kışa yetecek yiyecek yoksa bebek olmaz (köy kendi yiyeceğinden hızlı büyüyüp çökmesin)
	# ayrıca çocuklar yetişkinlerden çok olmaz ve su kıtken doğum olmaz (bebekler işgücünü bitirip kabileyi çökertmesin)
	var nkids := vil.filter(func(o): return o.child).size()
	var ngrown := vil.size() - nkids
	if vil.size() < cap() and day > int(sinav.agir_g) and s != 3 and yiyecek() >= vil.size() * 6 and (s < 2 or yiyecek() >= forecast().need_food * 0.85) and day >= int(stats.get("dogum_s", -9)) and not (lapa > 0.5 and tech.has("ekmek") and vil.size() >= 30) and ah >= 40 and nkids < maxi(2, ngrown) and st.wa >= water_need():
		var f := fire()
		var v := add_vil(f.i + 0.5, f.j + 1.2, true)
		var pr := _birth_parents(v)
		stats.born = int(stats.get("born", 0)) + 1
		stats.dogum = day
		var ar := dogum_ara()
		stats.dogum_s = day + maxi(1, floori(ar) + (1 if randf() < ar - floorf(ar) else 0))   # 1,5 gün: kimi bir, kimi iki gün
		if pr.is_empty():
			say("Yeni bir bebek doğdu: %s" % v.name, false, v.x, v.y)
		else:
			say("%s ile %s bebeği doğdu: %s" % [pr[0].name, ek(pr[1].name, "in"), v.name], false, v.x, v.y)
		vlog(v, "Ocağın başında doğdu.")
		jobs_changed.emit()
	elif vil.size() >= cap() and day % 3 == 0:
		toast.emit("Yeni doğum için kulübe gerek.", false)
	mind_day()
	if s != 3 and wk() != "drought":
		var add := ceili(((1 if s == 2 else 2) + (1 if wk() == "rain" else 0)) * DK)
		for o in res_k.bush:
			if o.amt < o.max and not o.has("fld"):   # fld: tarlanın altında kaldı
				o.amt = mini(o.max, o.amt + add)
	Orm.gun(self)

func update(dt: float) -> void:
	t += dt
	eg_t += dt * an_k
	# görsel: kar birikir/erir, yağmurda su birikintisi
	if season() == 3:
		snow = minf(1.0, snow + dt / (DAY * 1.5))
	elif snow > 0.0:
		snow = maxf(0.0, snow - dt / (DAY * 1.2))
	if wk() == "rain":
		wet = minf(1.0, wet + dt / (DAY * 0.5))
	elif wet > 0.0:
		wet = maxf(0.0, wet - dt / (DAY * 0.8))
	var d := int(t / DAY)
	if d != day:
		day = d
		new_day()
		if over:
			return
	var f := day_frac()
	if day >= gs(3) and f >= 0.72 and f < 0.8 and wolf_roll != day:
		wolf_roll = day
		# kurtlar kışın sık gelir; gözetleme kuleleri onları uzak tutar
		var ch: float = ([0.08, 0.1, 0.22, 0.3][season()] + (0.2 if wk() == "harsh" else 0.0)) * Zor.kurt(self) * (0.3 if struggling() else 1.0) * (1.0 - 0.2 * mini(3, count("tower")) - 0.05 * mini(4, count("trap"))) * (0.75 if saga.perk.has("bekci") else 1.0) * (0.85 if saga.perk.has("coban") else 1.0)
		if diff == 0 and day < SDAYS * 4:
			ch = 0.0   # huzurlu: ilk yıl kurt yok
		if randf() < gp(ch):
			spawn_wolves(wolf_pack())
	var gm := 1.5 if wk() == "rain" else (0.5 if wk() == "drought" else 1.0)
	var gw := 1.5 if wk() == "rain" else (0.9 if wk() == "drought" else 1.2)
	var kis := season() == 3
	for b in bld:
		if b.k == "field" and b.stage == "growing":
			var E: Dictionary = EKIN[_ck(b)]
			if kis and not E.get("ks", false):
				continue
			var hz: float = gw if b.wet else (1.0 if E.get("dr", false) and gm < 1.0 else gm)
			b.g += dt / DAY * hz * (1.1 if tech.has("takvim") else 1.0) / E.gt * (0.5 if kis else 1.0) * (0.5 if E.get("su", false) and not b.wet else 1.0)
			if b.g >= GROW:
				b.stage = "ripe"
	kar_n = 0
	for v in vil.duplicate():
		update_v(v, dt)
		if over:
			return
	update_deer(dt)
	update_wolves(dt)
	if over:
		return
	update_wild(dt)
	update_bears(dt)
	update_caravans(dt)
	if over:
		return
	update_raiders(dt)
	if over:
		return
	update_dogs(dt)
	if not burning.is_empty() or not bburn.is_empty():
		fire_t -= dt
		if fire_t <= 0:
			fire_t = 0.5
			fire_tick()
	fog_t -= dt
	if fog_t <= 0:
		fog_t = 0.5
		for v in vil:
			var lt := floori(v.x) * 1000 + floori(v.y)
			if v.get("lt", -1) != lt:
				v.lt = lt
				reveal(v.x, v.y, (9 if v.job != null and v.job.type == "scout" else 6) + (3 if faith == "kartal" else 0))
	war_t -= dt
	if war_t <= 0:
		war_t = 0.25
		war_tick()
	if not campers.is_empty():
		update_campers(dt)
	soc_t -= dt
	if soc_t <= 0:
		soc_t = 0.25
		social_tick()
	if mgr.on:
		mgr_t -= dt
		if mgr_t <= 0:
			mgr_t = 6.0
			mgr_tick()
	auto_t -= dt
	if auto_t <= 0:
		auto_t = 5.0
		auto_tick()
	if horde_at > 0 and day >= horde_at and f >= 0.3 and f < 0.7 and raid_on == 0:
		horde_at = day + gs(60 + randi() % 20)
		spawn_horde()
	elif raid_at >= 0 and day >= raid_at and f >= 0.3 and f < 0.7 and raid_on == 0:
		# uzun oyun: Normal ortalama ~12 günde bir (çağ akını büyütür, sıklaştırmaz)
		raid_at = day + gs(maxi(8, (18 if diff == 1 else 12) + randi() % (12 if diff == 1 else 10)) * (1.5 if tore.has("baris") else 1.0))
		var rt = raid_tribe()
		if rt != null and rt.rel >= Zor.dost(self):
			toast.emit("Bütün komşularla barış içindeyiz; akın gelmedi.", false)
		else:
			spawn_raid()
	update_towers(dt)
	goal_t -= dt
	if goal_t <= 0:
		goal_t = 2.0
		check_goals()
		Saga.yokla(self)
		check_win()
		epic_check()


func set_weather(k: String, days: int) -> void:
	weather = {"k": k, "until": day + days}
	var msg := {"rain": "Yağmur başladı: tarlalar hızlı büyür, köylüler yavaş yürür.", "drought": "Kuraklık! Çalılar meyve vermiyor, tarlalar yavaş büyüyor.", "harsh": "Sert kış! Yakacak ve yiyecek daha çok gidiyor, kurtlar aç."}
	toast.emit(msg[k], k != "rain")

func update_deer(dt: float) -> void:
	var c := N / 2.0
	for hi in herds.size():
		var h: Dictionary = herds[hi]
		h.tm -= dt
		if h.tm <= 0:
			h.tm = 15 + randf() * 15
			for k in 20:
				var so := side_off(14.0)
				var i := floori(h.x + so.x)
				var j := floori(h.y + so.y)
				var d := Vector2(i - c, j - c).length()
				if walk_a(i, j) and d > 6 and d < 45.0 * N / 128.0 and seg_ok(h.x, h.y, i + 0.5, j + 0.5, 3):
					h.x = i + 0.5
					h.y = j + 0.5
					for dd in deer:   # sürü birlikte yola çıkar
						if dd.h == hi and dd.tx == null:
							dd.wait = randf() * 1.5
					break
	for d in deer:
		if d.tx == null:
			d.wait -= dt
			if d.wait <= 0:
				var h: Dictionary = herds[d.h]
				for k in 10:
					# son denemede sürüden kopmuşsa dolaşarak yol arar
					var o := side_off(3.2)
					if aim(d, h.x + o.x, h.y + o.y, k == 9):
						break
				d.wait = 2 + randf() * 5
		else:
			amble(d, dt, 0.9)

## büyük haritada kurtlar kenardan değil, köye 18-26 kare uzaktaki yerlerden gelir
func _wolf_spot(r0: float, r1: float) -> Variant:
	var f := fire()
	for k in 60:
		var a := randf() * TAU
		var rr := r0 + randf() * (r1 - r0)
		var i := floori(f.i + 0.5 + cos(a) * rr)
		var j := floori(f.j + 0.5 + sin(a) * rr)
		if walk_w(i, j):
			return Vector2i(i, j)
	return null

func spawn_wolves(n: int) -> void:
	var sp = _wolf_spot(18, 26)
	if sp == null:
		return
	for k in n:
		wolves.append({"kind": "wolf", "x": sp.x + 0.2 + randf() * 0.6, "y": sp.y + 0.2 + randf() * 0.6, "hp": 3, "path": [], "rt": randf(), "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "ag": 0.0, "ad": 0.0})
	var hunters := vil.filter(func(v): return v.role == "hunt").size()
	# uluma: kurtların yakınında, ocaktan uzakta çalışan savaşmayanlar hemen sığınağa döner
	# (ölümlerin çoğu alacakaranlıkta uzakta işteki köylülerdi)
	for v in vil:
		if v.hidden or v.role == "hunt" or v.role == "guard" or fire_safe(v.x, v.y):
			continue
		if v.job != null and (v.job.type == "flee" or v.job.type == "hide"):
			continue
		if d2(v.x, v.y, sp.x, sp.y) < 22.0 * 22.0:
			start_flee(v)
	at_hint = Vector2(sp.x + 0.5, sp.y + 0.5)
	toast.emit("%d kurt uluyarak köye yaklaşıyor!%s" % [n, " Avcılar savunmaya çıkıyor, uzaktakiler eve dönüyor." if hunters else " Köylüler ateşe ve kulübelere sığınacak."], true)
	if not first.has("wolf"):
		first.wolf = 1
		toast.emit("Kurtlar ateşe yaklaşamaz ve çitleri geçemez.", false)

func update_wolves(dt: float) -> void:
	var f := day_frac()
	var daytime := f > 0.2 and f < 0.7
	for w in wolves.duplicate():
		w.rt -= dt
		w.bite -= dt
		w.ag = float(w.get("ag", 0.0)) + dt
		# gün uzadı: kurtlar eskisi gibi ~15 sn kalır (gece daha uzun sürse de)
		if (daytime or w.ag > 15.0) and not w.leave:
			w.leave = true
			w.rt = 0.0
			w.tgt = null
			w.life = 25.0
		if w.leave:
			w.life -= dt
			if w.rt <= 0:
				w.rt = 99.0
				var sp = _wolf_spot(28, 34)
				var p = astar(floori(w.x), floori(w.y), sp.x, sp.y, 1, true) if sp != null else null
				if p == null:
					wolves.erase(w)
					continue
				w.path = p
			if step_path(w, dt, 1.8) or w.life <= 0:
				wolves.erase(w)
			continue
		if w.rt <= 0:
			w.rt = 1.0
			var tg = null
			var bd := 196.0
			for v in vil:
				if v.hidden or fire_safe(v.x, v.y):
					continue
				var q := d2(v.x, v.y, w.x, w.y)
				if q < bd:
					bd = q
					tg = v
			w.tgt = null
			if tg == null:   # avlanacak köylü yok: açıkta kalan ağıla yönelir
				var ah = Agil.kurt_hedef(self, w)
				if ah != null:
					if d2(ah.i + 0.5, ah.j + 0.5, w.x, w.y) < 1.2:
						if Agil.kurt_kap(self, ah.b):
							w.leave = true
							w.rt = 0.0
							w.life = 25.0
							continue
					else:
						var p = astar(floori(w.x), floori(w.y), ah.i, ah.j, 1, true)
						if p != null:
							w.path = p
							w.rt = 2.0
							step_path(w, dt, 1.8)
							continue
			if tg != null:
				if bd < 2.25 and dry_line(w.x, w.y, tg.x, tg.y):
					w.path = [Vector2(tg.x, tg.y)]
					w.tgt = tg
				else:
					var p = astar(floori(w.x), floori(w.y), floori(tg.x), floori(tg.y), 1, true)
					if p != null:
						w.path = p
						w.tgt = tg
			if w.tgt == null and w.path.is_empty():
				var sp = _wolf_spot(4, 10)
				if sp != null:
					var p = astar(floori(w.x), floori(w.y), sp.x, sp.y, 1, true)
					if p != null:
						w.path = p
		saldir_yuru(w, dt, 2.1 if w.tgt != null else 1.3)
		var t2 = w.tgt
		if t2 != null and vil.has(t2) and not t2.hidden and not fire_safe(t2.x, t2.y) and d2(t2.x, t2.y, w.x, w.y) < 0.5 and w.bite <= 0:
			w.bite = 1.5
			hurt(t2, wolf_dmg())
			w.nb = int(w.get("nb", 0)) + 1
			if w.nb >= wolf_bites():
				# iki ısırıktan sonra (Zor'da üç) kurt çekilir: kurt sürüsü köyü yıpratır, kolay kolay öldürmez
				w.leave = true
				w.rt = 0.0
				w.tgt = null
				w.life = 25.0
			if t2.hp <= 0:
				kill_vil(t2, "kurtların saldırısında öldü")
			elif t2.role != "hunt" and t2.get("tr", "") != "cesur" and not (t2.job != null and t2.job.type == "flee"):
				start_flee(t2)
			if over:
				return


# ---------------- inşa ----------------
func can_place(i: int, j: int, k := "") -> bool:
	if k == "kopru":
		return not Kop.bul(self, i, j).is_empty()
	if k == "iskele":
		return not Isk.bul(self, i, j).is_empty()
	if k == "sepet":
		return not Bal.bul(self, i, j).is_empty()
	if k == "kapi" and Kapi.donusur(self, i, j):
		return true
	return inb(i, j) and (seen.size() != N * N or seen[j * N + i] == 1) and not spec_at.has(j * N + i) and not Saga.iz_yakin(self, i, j) and (tribes.is_empty() or not tribe_near(i, j)) and T(i, j).t != "w" and not T(i, j).get("hl", false) and res_at[j * N + i] == null and bld_at[j * N + i] == null and (k != "fish" or near_water(i, j))

## yer neden uygun değil: oyuncuya tek cümle
func place_why(i: int, j: int, k := "") -> String:
	if k == "kopru":
		return Kop.neden(self, i, j)
	if k == "iskele":
		return Isk.neden(self, i, j)
	if k == "sepet":
		return Bal.neden(self, i, j)
	if not inb(i, j):
		return "Harita dışı."
	var q := j * N + i
	if seen.size() == N * N and seen[q] != 1:
		return "Burası henüz keşfedilmedi."
	if T(i, j).t == "w":
		return "Suya inşa edilemez."
	if T(i, j).get("hl", false):
		return "Kayalık tepeye inşa edilemez."
	if bld_at[q] != null:
		return "Burada zaten bir yapı var."
	if res_at[q] != null:
		var o = res_at[q]
		return {"tree": "Burada ağaç var: önce kesilmeli.", "rock": "Burada kaya var: önce kırılmalı.", "bush": "Burada çalı var: önce toplanmalı."}.get(o.k, "Burası dolu.")
	if spec_at.has(q):
		return "Burası özel bir yer: üstüne inşa edilemez."
	if Saga.iz_yakin(self, i, j):
		return "Burası hikâyemizin yeri: üstüne inşa edilemez."
	if not tribes.is_empty() and tribe_near(i, j):
		return "Komşu kabilenin topraklarına çok yakın."
	if k == "fish" and not near_water(i, j):
		return "Balıkçı kulübesi su kenarına kurulmalı."
	return "Buraya inşa edilemez."

func afford(k: String) -> bool:
	var c: Dictionary = BD[k].cost
	return st.w >= c.w and st.s >= c.s and int(st.get("tn", 0)) >= int(c.get("tn", 0))

func place(k: String, i: int, j: int) -> Variant:
	if not can_place(i, j, k):
		if (WALLS.has(k) or k == "road") and inb(i, j) and bld_at[j * N + i] != null and bld_at[j * N + i].k == k:
			return null
		toast.emit(place_why(i, j, k), false)
		return null
	if not afford(k):
		toast.emit("Yeterli kaynak yok.", false)
		return null
	st.w -= BD[k].cost.w
	st.s -= BD[k].cost.s
	st.tn = int(st.get("tn", 0)) - int(BD[k].cost.get("tn", 0))
	if k == "kopru":
		var s := Kop.bul(self, i, j)
		return Kop.ekle(self, s.i, s.j, s.w, s.h, s.yon, false)
	if k == "iskele":
		var ib := Isk.bul(self, i, j)
		return Isk.ekle(self, ib.i, ib.j, ib.w, ib.h, ib.yon, ib.ky, false)
	if k == "sepet":
		return Bal.ekle(self, Bal.bul(self, i, j), false)
	if k == "kapi":
		return Kapi.kur(self, i, j)
	var b := add_bld(k, i, j, false)
	if k == "odunluk" and count("odunluk") == 0:
		b.pri = true   # ilk odunluk öncelikli: kış yakacaksız geçmez
	if k != "field" and k != "road" and not WALLS.has(k):
		for v in vil:
			if v.path.is_empty() or v.job == null or v.job.type == "sleep":
				continue
			var last: Vector2 = v.path[v.path.size() - 1]
			go_to(v, floori(last.x), floori(last.y))
	return b


# ---------------- kayıt ----------------
func ser() -> Dictionary:
	var rr := []
	var fdl := []   # dikilmiş kütükler
	for k in res.size():
		if not res[k].has("yeni"):   # sonradan dikilenler listenin sonunda, "fid" içinde
			rr.append([res[k].amt, res[k].rg])
			if res[k].has("fd"):
				fdl.append(k)
	var bb := []
	for b in bld:
		bb.append({"k": b.k, "i": b.i, "j": b.j, "prog": b.prog, "done": b.done, "stage": b.stage, "g": b.g, "pri": b.pri, "lv": b.lv, "up": b.up, "uprog": b.uprog, "fert": b.fert, "rest": b.rest, "moved": b.get("moved", false), "wy": b.get("wy", 0), "gn": b.get("gn", 0)})
		if b.k == "tower":
			bb[-1].ok = int(b.ok)
		if b.get("yk", false):
			bb[-1].yk = snappedf(float(b.get("ykp", 0.0)), 0.01)
		if b.get("dg", "") != "":
			bb[-1].dg = [b.dg, snappedf(float(b.get("dgp", 0.0)), 0.01)]
		if (b.k == "kopru" or b.k == "iskele"):
			for q in ["w", "h", "yon"]:
				bb[-1][q] = b[q]
		for q in ["ky", "bal", "dk", "el", "ey", "wa", "wb", "bk"]:
			if b.has(q):
				bb[-1][q] = b[q]
		if b.k == "pen":
			bb[-1].ac = int(b.get("ac", 0))
			bb[-1].bak = int(b.get("bak", -1))
		if b.k == "field":
			for q in ["w", "h", "u", "fg", "wk", "cr", "ck"]:
				bb[-1][q] = b[q]
	var vv := []
	for v in vil:
		vv.append(vser(v))
	return {"v": 2, "dl": DAY, "gu": GU, "yakv": 1, "zv": 2, "fid": Orm.yaz(self), "fdl": fdl, "yig": Yig.yaz(self), "tq": tq, "alis": snappedf(alis, 0.1), "agil_gun": agil_gun, "lapa": snappedf(lapa, 0.01), "sonuk_d": sonuk_d, "n": N, "gv": gv, "seed": seed, "t": t, "day": day, "st": st, "want": want, "speed": speed, "name_idx": name_idx, "ad_k": ad_k.keys(),
		"first": first, "food_today": food_today, "food_yest": food_yest, "res": rr, "bld": bb, "vil": vv,
		"weather": weather, "wolf_roll": wolf_roll, "herds": herds, "deer": deer.map(func(d): return [d.x, d.y, d.h]),
		"log": elog, "auto": auto, "auto_add": auto_add, "pri": range(res.size()).filter(func(k): return res[k].pri),
		"scen": scen, "won": won, "stats": stats, "moods": moods, "last_event": last_event, "trader_next": trader_next,
		"trader": trader, "event": event, "lost": lost, "hist": hist, "daily_key": daily_key, "daily_g": daily_g,
		"bodies": bodies, "fest_day": fest_day, "dugun": dugun, "sel": sel, "kardan": kardan.map(func(o): return [o.i, o.j, o.p]), "hearth_d": hearth_d, "rit_q": _pending_rit(), "rit_kp": rit_kp, "prep": prep, "prep_cd": prep_cd, "epic": epic, "rit_cd": rit_cd, "buffs": buffs, "faith": faith, "faith_ask": faith_ask, "cult": cult, "hunt_p": hunt_p, "camp": camp, "horde_at": horde_at, "mtype": mtype, "exped": exped, "prio": prio, "zones": zones,
		"seen": Marshalls.raw_to_base64(seen.compress(FileAccess.COMPRESSION_DEFLATE)) if not seen.is_empty() else "", "wear": _wear_b64(), "specs": specs.map(func(sp): return [sp.found, sp.done]),
		"diff": diff, "goals": goals_done, "quests": quests, "qc": qc, "mgr": mgr, "tribes": tribes, "story": story, "saga": saga, "imece": imece, "marks": marks, "otlar": otlar.map(func(o): return [o.i, o.j, o.k, o.r]), "yemis": yemis.map(func(o): return [o.i, o.j, o.k, o.r, int(o.get("al", 0))]), "balik": balik, "anma": anma, "kopek": Kpk.yaz(self), "gear": gear, "tw": tw, "great": great, "sinav": sinav, "arayis": arayis, "istek": istek, "tut": tut, "last_death": last_death,
		"kp": kp, "tech": tech, "age": age, "tool_tier": tool_tier, "raid_at": raid_at, "first_b": first_b,
		"ad": ad, "oyku": oyku, "oyku_o": oyku_o, "gok": gok, "vid_next": vid_next, "trad": trad, "tore": tore, "tore_next": tore_next, "chief": chief, "chiefs": chiefs, "succ": succ, "raid_live": 2 if horde_on else (1 if raid_on > 0 else 0),
		# yangın ve kamp savunucuları: kaydet/yükle ile söndürülemesin, dirilmesin
		"burn": burning.map(func(o): return [res.find(o), o.burn]), "bburn": bburn.map(func(b): return [bld.find(b), b.burn]),
		"camp_left": campers.size() if camp != null and camp.get("sp", false) else -1,
		"wild": wild.map(func(a): return [a.t, a.x, a.y, bld.find(a.pen) if a.pen != null else -1, a.hp] + ([a.mig.x, a.mig.y] if a.has("mig") else []))}

func load_data(d: Dictionary) -> bool:
	if d.get("v", 0) != 2 or not d.has("seed"):
		return false
	seed = int(d.seed)
	N = int(d.get("n", 128))
	gv = int(d.get("gv", 1))
	var dl0 := maxf(1.0, float(d.get("dl", 45.0)))
	yuk_k = DAY / dl0   # günün süresi başkayken alınan kayıt: aynı günün aynı saatinden sürer
	tak_k = GU / float(d.get("gu", maxf(1.0, dl0 / 45.0)))   # günlük yeme içme o günden beri kaç kat arttı (45 → 90 saniyede iki kat; 270'te değişmedi)
	t = float(d.t) * yuk_k
	day = int(d.day)
	st = {"w": 0, "s": 0, "f": 0, "p": 0, "h": 0, "b": 0, "fl": 0, "t": 0, "c": 0}
	for k in d.st:
		st[k] = int(d.st[k])
	st["cu"] = int(d.st.get("cu", 0))
	st["sn"] = int(d.st.get("sn", 0))
	st["ar"] = int(d.st.get("ar", 0))
	for lk in ["fi", "li", "yu", "kc", "yk", "ot", "ta", "un", "hd", "et", "ke", "ok", "sm", "tz", "km", "bk", "tn", "ab"]:
		st[lk] = int(d.st.get(lk, 0))
	for lk in RESN:   # sonradan eklenen her kaynak (bal gibi) eski kayıtta sıfırdan başlar
		if not st.has(lk):
			st[lk] = 0
	st["wa"] = int(d.st.get("wa", 25))
	want = {"wood": 0, "stone": 0, "gather": 0, "water": 0, "farm": 0, "hunt": 0, "fish": 0, "potter": 0, "tool": 0, "tailor": 0, "heal": 0, "herd": 0}
	_reset_p3()
	kp = int(d.get("kp", 0))
	tech = d.get("tech", {})
	age = int(d.get("age", 0))
	tool_tier = int(d.get("tool_tier", 0))
	tq = float(d.get("tq", tool_tier if st.t > 0 else 0))   # eski kayıt: aletler buluşa göre sayılıyordu
	agil_gun = int(d.get("agil_gun", -1))
	Yig.oku(self, d.get("yig"))
	lapa = float(d.get("lapa", 0.0))
	raid_at = int(d.get("raid_at", -1))
	first_b = d.get("first_b", {})
	_reset_p4()
	_reset_p5()
	_reset_p6()
	scen = d.get("scen", "")
	won = d.get("won", false)
	lost = d.get("lost", false)
	hist = []
	for h in d.get("hist", []):
		hist.append(h.map(func(x): return int(x)))
	bodies = []
	for bd in d.get("bodies", []):
		bodies.append({"x": float(bd.x), "y": float(bd.y), "name": bd.name, "d": int(bd.d), "cl": false})
	fest_day = int(d.get("fest_day", -1))
	dugun = Dug.oku(d.get("dugun"))
	sel = Sel.yukle(d.get("sel"))
	Sel.kur(self)
	kardan = Kis.oku(d.get("kardan"))
	hearth_d = int(d.get("hearth_d", -1))
	rit_q = d.get("rit_q", "")
	rit_kp = int(d.get("rit_kp", 8))
	prep = {}
	var pd: Dictionary = d.get("prep", {})
	for pk in pd:
		prep[str(pk)] = int(pd[pk])
	prep_cd = int(d.get("prep_cd", -1))
	epic = d.get("epic", {})
	if not epic.is_empty():
		epic.done = Array(epic.get("done", [])).map(func(x): return str(x))
		for ek in ["san", "r0", "ac", "ac_day", "d0"]:
			epic[ek] = int(epic.get(ek, 0))
	rit_cd = {}
	for q in d.get("rit_cd", {}):
		rit_cd[q] = int(d.rit_cd[q])
	buffs = {}
	for q in d.get("buffs", {}):
		buffs[q] = int(d.buffs[q])
	faith = d.get("faith", "")
	faith_ask = d.get("faith_ask", false)
	cult = float(d.get("cult", 0.0))
	hunt_p = float(d.get("hunt_p", 0.0))
	camp = d.get("camp", null)
	if camp != null:
		camp = {"x": float(camp.x), "y": float(camp.y), "atk": false, "sp": false, "camp": true}
	horde_at = int(d.get("horde_at", -1))
	daily_key = d.get("daily_key", "")
	daily_g = int(d.get("daily_g", 0))
	for k in d.get("stats", {}):
		if k == "dc":
			stats.dc = {}
			for q in d.stats.dc:
				stats.dc[q] = int(d.stats.dc[q])
		elif typeof(d.stats[k]) == TYPE_ARRAY or typeof(d.stats[k]) == TYPE_DICTIONARY:
			stats[k] = d.stats[k]
		else:
			stats[k] = int(d.stats[k])
	moods = d.get("moods", [])
	alis = float(d.get("alis", -1.0))
	last_event = int(d.get("last_event", 0))
	trader_next = int(d.get("trader_next", gs(12)))
	trader = d.get("trader", null)
	if trader != null:
		trader.until = int(trader.until)
		for o in trader.offers:
			for q in ["gn", "gt", "left"]:
				o[q] = int(o[q])
	event = d.get("event", null)
	if event != null:
		for k in event:
			if typeof(event[k]) == TYPE_FLOAT and event[k] == floorf(event[k]):
				event[k] = int(event[k])
	diff = int(d.get("diff", 1))
	goals_done = d.get("goals", [])
	quests = d.get("quests", [])
	for q in quests:
		for k in ["n", "b0", "until", "kp", "exp"]:
			if q.has(k):
				q[k] = int(q[k])
	qc = d.get("qc", {})
	mgr = d.get("mgr", {"on": false, "f": "denge"})
	tribes = d.get("tribes", [])
	caravans = []
	story = d.get("story", [])
	saga = Saga.yukle(d.get("saga"))
	marks = d.get("marks", []).map(func(m): return {"i": int(m.i), "j": int(m.j), "hk": str(m.hk)})
	sinav = Sinav.yukle(d.get("sinav"))
	arayis = Ara.yukle(d.get("arayis"))
	istek = Ist.yukle(d.get("istek"), day)
	var gd = d.get("great", {})
	if gd is Dictionary and gd.has("next"):
		great = gd
		great.next = int(gd.next)
		great.n = int(gd.get("n", 0))
		if not gd.get("plan", {}).is_empty():
			great.plan.at = int(gd.plan.at)
		if not gd.get("on", {}).is_empty():
			great.on.until = int(gd.on.until)
	else:
		great_reset()
		great.next = day + gs(20 + randi() % 10)
	for sq in story:
		sq.at = int(sq.at)
	for tb in tribes:
		for k in ["id", "i", "j", "pop", "rel", "cd", "gd", "ad"]:
			tb[k] = int(tb.get(k, 0))
	tut = int(d.get("tut", -1))
	if tut >= 4 and not d.has("yakv"):
		tut += 1   # öğreticiye Odunluk adımı girdi
	last_death = int(d.get("last_death", -99))
	elog = d.get("log", [])
	for e in elog:
		e.d = int(e.d)
	if d.has("auto"):
		auto = d.auto
		if not auto.has("water"):
			auto.water = {"on": false, "thr": 20}
		if not auto.has("winter"):
			auto.winter = {"on": false}
		for k in ["wood", "stone", "food", "water"]:
			auto[k].thr = int(auto[k].thr)
	auto_add = d.get("auto_add", {})
	for k in d.want:
		want[k] = int(d.want[k])
	speed = int(d.speed)
	if speed > 1 or (speed == 1 and int(d.get("dl", 45)) < int(DAY)):
		speed = HIZLI   # kısa günlü eski kayıt: 1×, 2× ve 4× yerine 3× (köyün eski temposu)
	name_idx = int(d.name_idx)
	first = d.first
	food_today = d.food_today
	food_yest = d.food_yest
	over = false
	weather = d.get("weather")
	if weather != null:
		weather.until = int(weather.until)
	wolf_roll = int(d.get("wolf_roll", -1))
	wolves = []
	herds = d.get("herds", [])
	deer = []
	for x in d.get("deer", []):
		deer.append(_deer(x[0], x[1], int(x[2])))
	mtype = d.get("mtype", "vadi")
	gen_world(seed)
	var sf: Array = d.get("specs", [])
	for k in mini(sf.size(), specs.size()):
		specs[k].found = sf[k][0]
		specs[k].done = sf[k][1]
	seen = PackedByteArray()
	if d.has("seen") and str(d.seen) != "":
		seen = Marshalls.base64_to_raw(d.seen).decompress(N * N, FileAccess.COMPRESSION_DEFLATE)
	if seen.size() != N * N:
		seen = PackedByteArray()
		seen.resize(N * N)
		seen.fill(1)
	# çiğnenen patikalar (eski kayıtta yok)
	if str(d.get("wear", "")) != "" and wear.size() == N * N:
		var wb := Marshalls.base64_to_raw(d.wear).decompress(N * N, FileAccess.COMPRESSION_DEFLATE)
		if wb.size() == N * N:
			for q in N * N:
				wear[q] = float(wb[q])
	fog_new = []
	fog_ver += 1
	fog_full = true
	exped = Sef.yukle(d.get("exped", null))
	imece = Ime.yukle(d.get("imece"))
	Ime.engel_kur(self)
	snow = 1.0 if season() == 3 else 0.0
	wet = 0.0
	prio = {"build": 1, "water": 1, "food": 1, "wood": 1, "stone": 1}
	for pk in d.get("prio", {}):
		prio[pk] = int(d.prio[pk])
	zones = []
	for z in d.get("zones", []):
		zones.append({"k": z.k, "i0": int(z.i0), "j0": int(z.j0), "i1": int(z.i1), "j1": int(z.j1)})
	zone_rebuild()
	# komşu köy alanları yeni oyundaki gibi temizlenir; yoksa kayıttaki miktarlar başka kaynaklara kayar.
	# Bu hata düzeltilmeden önce yazılmış kayıtlar temizlenmemiş (uzun) listeyle yazıldı: onlarda önce miktar, sonra temizlik.
	var old_list: bool = d.res.size() == res.size()
	if not old_list:
		for tb in tribes:
			_clear_tribe_area(int(tb.i), int(tb.j))
	for k in res.size():
		if k < d.res.size():
			res[k].amt = int(d.res[k][0])
			res[k].rg = int(d.res[k][1])
	for k in d.get("fdl", []):
		if int(k) < res.size():
			res[int(k)].fd = true
	Orm.oku(self, d.get("fid"))
	for k in d.get("pri", []):
		if int(k) < res.size():
			res[int(k)].pri = true
	if old_list:
		for tb in tribes:
			_clear_tribe_area(int(tb.i), int(tb.j))
	bld = []
	bld_at = []
	bld_at.resize(N * N)
	fres = {}
	fg_next = 1
	_wdirty = true
	for b in d.bld:
		var n: Dictionary
		if b.k == "field" and b.has("fg"):
			if _parsel_dolu(b):
				continue
			n = add_parcel(int(b.i), int(b.j), int(b.w), int(b.h), int(b.fg), b.done)
			n.u = float(b.u)
			n.wk = float(b.wk)
			n.cr = b.get("cr", "arpa") if EKIN.has(b.get("cr", "arpa")) else "arpa"
			n.ck = b.get("ck", "")
		elif (b.k == "kopru" or b.k == "iskele"):
			if b.k == "iskele":
				n = Isk.ekle(self, int(b.i), int(b.j), int(b.w), int(b.h), int(b.yon), int(b.ky), b.done)
			else:
				n = Kop.ekle(self, int(b.i), int(b.j), int(b.w), int(b.h), int(b.yon), b.done)
		elif b.k == "sepet":
			n = Bal.ekle(self, b, b.done)
		else:
			n = add_bld(b.k, int(b.i), int(b.j), b.done)
		n.prog = b.prog
		n.stage = b.stage
		for q in ["dk", "el", "ey"]:
			if b.has(q):
				n[q] = int(b[q])
		if b.has("bal"):
			n.bal = float(b.bal)
		n.g = b.g
		n.pri = b.get("pri", false)
		n.lv = int(b.get("lv", 1))
		n.up = b.get("up", false)
		n.uprog = float(b.get("uprog", 0.0))
		n.fert = float(b.get("fert", 1.0))
		n.rest = b.get("rest", false)
		n.moved = b.get("moved", false)
		n.wy = int(b.get("wy", 30))
		n.gn = int(b.get("gn", 0))
		if b.k == "tower":
			n.ok = int(b.get("ok", KuleOk.YER))
		if b.has("yk"):
			n.yk = true
			n.ykp = float(b.yk)
		if b.get("dg") is Array and WALLS.has(b.dg[0]) and WALLS.has(b.k):
			n.dg = str(b.dg[0])
			n.dgp = float(b.dg[1])
		if b.k == "pen":
			n.ac = int(b.get("ac", 0))
			n.bak = int(b.get("bak", -1))
	Kapi.say(self)
	Orm.kur(self)
	if not d.st.has("to_arpa"):   # tohumdan önceki kayıt: tarlaları ekecek kadar arpa
		st["to_arpa"] = 10 + field_u() * 2
	vil = []
	for x in d.vil:
		vload(x)
	vid_next = maxi(vid_next, int(d.get("vid_next", 0)))
	ad_k = {}
	for an in d.get("ad_k", vil.map(func(v): return v.name)):
		ad_k[str(an)] = 1
	if not d.has("ad_k"):   # eski kayıt: ak saçlı görünüş yalnız yaşlılarda kalır
		for v in vil:
			if not v.child and v.age < Kisi.AK_YAS and int(v.lk) in Kisi.AK[v.sx]:
				v.lk = Kisi.gorunus(v.sx, v.age, LOOKS)
		Kisi.adas(self)
	trad = {}
	for tk in d.get("trad", {}):
		if TRAD.has(tk):
			trad[tk] = clampi(int(d.trad[tk]), 0, 5)
	tore = {}
	for tk in d.get("tore", {}):
		if TORE.has(tk):
			tore[tk] = int(d.tore[tk])
	tore_next = int(d.get("tore_next", gs(15)))
	chief = int(d.get("chief", -1))
	chiefs = []
	for c in d.get("chiefs", []):
		if c is Dictionary:
			chiefs.append({"id": int(c.get("id", -1)), "n": str(c.get("n", "?")), "sx": str(c.get("sx", "m")), "d0": int(c.get("d0", 0)), "d1": int(c.get("d1", -1)), "sk": str(c.get("sk", "")), "tr": str(c.get("tr", "")), "why": str(c.get("why", ""))})
	succ = bool(d.get("succ", false))
	for x in uzaktakiler():   # seferdekilerin kimlikleri yeni doğanlara verilmesin
		vid_next = maxi(vid_next, int(x.get("id", 0)) + 1)
	# eski sürümün otomatik kuralı istenen işçi sayısını sessizce büyütüyordu: gerçek sayının en çok 2 üstü
	for k in want:
		want[k] = mini(want[k], (vil + uzaktakiler()).filter(func(v): return str(v.get("role", "")) == k).size() + 2)
	name_idx = int(d.name_idx)
	Don.yukle(self, d.get("gear"))
	otlar = []
	for o in d.get("otlar", []):
		otlar.append({"i": int(o[0]), "j": int(o[1]), "k": int(o[2]) % 3, "r": int(o[3])})
	if otlar.is_empty():
		Sifa.ser(self)   # eski kayıt
	yemis = []
	for o in d.get("yemis", []):
		yemis.append({"i": int(o[0]), "j": int(o[1]), "k": int(o[2]) % 3, "r": int(o[3]), "al": int(o[4])})
	if yemis.is_empty():
		Yem.ser(self)
	balik = {}
	for q in d.get("balik", {}):
		balik[int(q)] = float(d.balik[q])
	anma = Anma.bos()
	for q in d.get("anma", {}).get("l", []):
		anma.l.append({"v": int(q.v), "ad": str(q.ad), "d": int(q.d), "son": int(q.son)})
	for q in d.get("anma", {}).get("c", []):
		anma.c.append([int(q[0]), int(q[1]), int(q[2]), int(q[3]), int(q[4])])
	Giy.dagit(self)
	tw = float(d.get("tw", 0.0))
	upd_pack()
	upd_wet()
	if vil.is_empty():
		return false
	if herds.is_empty():
		spawn_herds(rng_from(seed + 7))
	if d.has("wild"):
		for x in d.wild:
			var pi := int(x[3])
			var a := _wild(x[0], x[1], x[2], bld[pi] if pi >= 0 and pi < bld.size() else null)
			a.hp = int(x[4])
			if x.size() >= 7:   # göç eden mamut yolunu sürdürür
				a.mig = Vector2(float(x[5]), float(x[6]))
			wild.append(a)
		regroup_wild()
	else:
		spawn_wild(rng_from(seed + 11))
	sync_dogs(true)
	Kpk.oku(self, d.get("kopek", []))
	upd_pack()
	# akın sürerken kaydedilmişse akıncılar yüklenince yeniden gelir (kaydet/yükle ile kaçılmasın)
	match int(d.get("raid_live", 0)):
		1:
			raid_at = day
		2:
			horde_at = day
	for x in d.get("burn", []):
		var ri := int(x[0])
		if ri >= 0 and ri < res.size() and res[ri].amt > 0:
			res[ri].burn = float(x[1])
			burning.append(res[ri])
	for x in d.get("bburn", []):
		var bi := int(x[0])
		if bi >= 0 and bi < bld.size():
			bld[bi].burn = float(x[1])
			bburn.append(bld[bi])
	var cl := int(d.get("camp_left", -1))
	if camp != null and cl >= 0:
		camp.sp = true
		for k in cl:
			var cq := land_near(camp.x, camp.y, 3.0, func() -> float: return randf())
			campers.append({"kind": "camper", "no": campers.size(), "x": cq.x, "y": cq.y, "hp": 4 + age / 2 + (1 if tech.has("deri_zirh") else 0), "path": [], "rt": randf(), "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "loot": null, "brk": 0.0, "fz": null})
	sonuk_d = int(d.get("sonuk_d", -1))
	if not d.has("yakv"):
		Odun.eski_kayit(self)
	if not d.has("zv"):
		_eski_zincir()
	Ev.dagit(self)
	assign_roles()
	ad = str(d.get("ad", ""))
	gok = d.get("gok", {}) if d.get("gok") is Dictionary else {}
	oyku_o = int(d.get("oyku_o", 0))
	Oyku.yukle(self, d.get("oyku"))
	if tak_k > 1.0:
		_takvim_cevir()
	yuk_k = 1.0
	tak_k = 1.0
	return true

## kısa günlü eski kayıt: önceden yazılmış ileri günler (akın, kervan, istek, hikâye…) aynı süre sonra gelsin;
## günlük tüketilen mallar da aynı sayıda günü taşısın (kış uzadı: köy kışın ortasında açılırsa aç ve soğukta kalmasın)
func _takvim_cevir() -> void:
	for k in ["f", "et", "ke", "ta", "un", "bl", "tz", "yk", "wa", "sm"]:
		if st.has(k):
			st[k] = roundi(int(st[k]) * tak_k)
	var kis := func(x) -> int: return int(x) if int(x) <= day else day + maxi(1, ceili((int(x) - day) / tak_k))
	raid_at = kis.call(raid_at)
	horde_at = kis.call(horde_at)
	trader_next = kis.call(trader_next)
	tore_next = kis.call(tore_next)
	prep_cd = kis.call(prep_cd)
	for k in prep:
		prep[k] = ceili(prep[k] / tak_k)
	for q in [stats, saga, istek, great, sinav, arayis]:
		for k in {"mig_next": 1, "next": 1, "agir_g": 1, "bit": 1}:
			if q.has(k):
				q[k] = kis.call(q[k])
	saga.at = kis.call(saga.at)
	for q in istek.l:
		q.bit = kis.call(q.bit)
	for q in rit_cd:
		rit_cd[q] = kis.call(rit_cd[q])
	for q in buffs:
		buffs[q] = kis.call(buffs[q])
	for q in quests:
		if q.has("exp"):
			q.exp = kis.call(q.exp)
	for q in moods:
		q.until = kis.call(q.until)
	for q in story:
		q.at = kis.call(q.at)
	for q in tribes:
		q.cv = kis.call(q.get("cv", 0))
	for q in otlar:
		q.r = kis.call(q.r)
	for v in vil:
		v.bag = kis.call(v.bag)
		for m in v.mem:
			m[2] = kis.call(m[2])
	if exped != null:
		exped.ret = kis.call(exped.ret)
		if exped.has("ol"):
			exped.ol = exped.ol.map(func(x): return kis.call(x))



## külçe, saman, öküz ve taşımadan önceki kayıt: köy ilk günlerde aksamasın diye bir başlangıç payı
func _eski_zincir() -> void:
	Agil.eski_kayit(self)
	st.sm = 20 * count("pen")
	if age >= 3:
		st.bk += 4
	if age >= 4:
		st.tn += 6
	if count("odunluk") > 0:
		st.yk = maxi(int(st.yk), Odun.pisir(self) * 4)
	else:
		st.yk = maxi(int(st.yk), 10)

# ---------------- gelişim ----------------
## köyün adı; adı konmamış eski köylerde "Kabilemiz"
## köylünün şimdiki adı (ölmüşse ya da gitmişse bilinen son adı)
func ad_no(no: int, bilinen: String) -> String:
	var v = vil_by_id(no)
	return v.name if v != null else bilinen

func kabile() -> String:
	return ad if ad != "" else "Kabilemiz"

## köylünün adını değiştirir; aynı adda biri varsa olmaz
func ad_ver(v: Dictionary, yeni: String) -> bool:
	if yeni == "" or vil.any(func(o): return o != v and o.name == yeni):
		return false
	if v.name != yeni:
		vlog(v, "Adı artık %s (eskiden %s)." % [yeni, v.name])
		v.name = yeni
		for c in chiefs:
			if int(c.id) == int(v.id):
				c.n = yeni
	return true

## gökyüzünde görülen güzellik (gok.gd): ilki öyküye yazılır
const GOK := {"kusak": "Yağmurdan sonra köyün üstünde gökkuşağı belirdi.", "isik": "Kış gecesi gökte yeşil ışıklar dans etti, kar renk renk parladı."}
func gok_gor(k: String) -> void:
	if gok.has(k):
		return
	gok[k] = 1
	Oyku.yaz(self, "gok", GOK[k])
	toast.emit(GOK[k], false)

func gain_kp(n: int, why: String) -> void:
	kp += n
	Oyku.bilgi(self, why)
	toast.emit("+%d bilgi: %s" % [n, why], false)

func tech_def(k: String) -> Dictionary:
	for x in TECH:
		if x.k == k:
			return x
	return {}

func _age_done(a: int) -> int:
	var n := 0
	for x in TECH:
		if x.age == a and not x.has("up") and tech.has(x.k):
			n += 1
	return n

## Çağ hazırlığı: öteki çağ şartları bitince yalnız kış bekleniyordu (Bakır'dan Tunç'a ~860 gün).
## Bekleyen köy büyük bir işle (odun, taş, yiyecek, bilgi) kış şartından 1 kış düşer; gs(PREP_GAP) günde bir,
## bir çağ geçişinde kış farkının en çok yarısı. Hiç yapılmazsa süre eskisi gibi.
const PREP := {2: {"n": "Büyük tarla açımı", "d": "Ormanlık bir yamaç temizlenip toprağa hazırlanır."},
	3: {"n": "Maden arayışı", "d": "Ustalar dağlarda yeşil taşlı damarları arar."},
	4: {"n": "Döküm ocağı", "d": "Bakırı ve kalayı eritecek büyük ocak yapılır."}}
const PREP_GAP := 10   # gs() ile
const PREP_W := 1
## çağın istediği kış: 45 saniyelik günde 4, 20, 50, 75 idi (yıl 15 dakikaydı, şimdi 30)
const KIS_SART := [0, 2, 10, 25, 38]

func prep_got(a: int) -> int:
	return int(prep.get(str(a), 0))

func prep_cap(a: int) -> int:
	return [0, 0, 4, 7, 6][clampi(a, 0, 4)]   # kış farkının yarısı

func prep_cost(a: int) -> Dictionary:
	return {"w": 150 * a, "s": 150 * a, "f": 50 * a, "kp": 5 * a}

func prep_cost_txt(a: int) -> String:
	var c := prep_cost(a)
	return "%d odun, %d taş, %d yiyecek, %d bilgi" % [c.w, c.s, c.f, c.kp]

## hazırlığın hedef çağı (yoksa -1): bir sonraki çağın gelişimi
func prep_age() -> int:
	var a := age + 1
	if a < 2 or a > 4 or scen in ["kosu", "gunluk"] or age_free:
		return -1
	return a

func prep_why() -> String:
	var a := prep_age()
	if a < 0:
		return "bu çağda hazırlık yok" if age < 1 or age >= 4 else "bu oyunda çağ şartı yok"
	var x := {}
	for t2 in TECH:
		if t2.has("up") and int(t2.up) == a:
			x = t2
	var miss := []
	var wdone := false
	for r in age_reqs(x):
		if r[0].begins_with("Kış"):
			wdone = r[1]
		elif not r[1]:
			miss.append(r[0])
	if wdone:
		return "kış şartı tamam"
	if not miss.is_empty():
		return "önce öteki şartlar: " + ", ".join(miss)
	if prep_got(a) >= prep_cap(a):
		return "bu çağ için hazırlık sınırı doldu (%d kış)" % prep_cap(a)
	if prep_cd > day:
		return "%d gün sonra yeniden" % (prep_cd - day)
	var c := prep_cost(a)
	if st.w < c.w or st.s < c.s or sofra() < c.f or kp < c.kp:
		return "yeterli malzeme ve bilgi gerek"
	return ""

func prep_do() -> bool:
	if prep_why() != "":
		return false
	var a := prep_age()
	var c := prep_cost(a)
	st.w -= c.w
	st.s -= c.s
	sofra_al(c.f)
	kp -= c.kp
	prep[str(a)] = prep_got(a) + PREP_W
	prep_cd = day + gs(PREP_GAP)
	cult += 10.0
	add_mood(4, 3)
	toast.emit("%s tamamlandı: %s çağ şartından %d kış düştü." % [PREP[a].n, AGES[a], PREP_W], false)
	return true

# Çağ atlamak için köyün durumu: [ad, tamam mı, şimdiki, gereken]. Koşu ve günlükte yok.
func age_reqs(x: Dictionary) -> Array:
	if not x.has("up") or scen in ["kosu", "gunluk"] or age_free:
		return []
	var winters := day / (SDAYS * 4) + prep_got(int(x.up))   # çağ hazırlığıyla sayılan kışlar da
	var out := []
	var hut_n := count("hut")
	match int(x.up):
		1:
			out.append(["Bu çağdan gelişim", _age_done(0) >= 6, _age_done(0), 6])
			out.append(["Kış atlat", winters >= KIS_SART[1], winters, KIS_SART[1]])
			out.append(["Nüfus", vil.size() >= 12, vil.size(), 12])
			out.append(["Kulübe", hut_n >= 4, hut_n, 4])
			if not tore.has("yak"):
				out.append(["Mezarlık", count("grave") >= 1, count("grave"), 1])
			out.append(["Şaman çadırı", count("shaman") >= 1, count("shaman"), 1])
			out.append(["Totem dik (çağın büyük işi)", count("totem") >= 1, count("totem"), 1])
		2:
			out.append(["Bu çağdan gelişim", _age_done(1) >= 5, _age_done(1), 5])
			out.append(["Kış atlat", winters >= KIS_SART[2], winters, KIS_SART[2]])
			out.append(["Nüfus", vil.size() >= 25, vil.size(), 25])
			out.append(["Ağıl", count("pen") >= 2, count("pen"), 2])
			out.append(["Gözetleme kulesi", count("tower") >= 1, count("tower"), 1])
			out.append(["Kültür", cult >= 400, int(cult), 400])
			out.append(["2 dikili taş (çağın büyük işi)", count("menhir") >= 2, count("menhir"), 2])
		3:
			var lh := count_lv("hut", 2)
			var am := count_lv("store", 2)
			out.append(["Bu çağdan gelişim", _age_done(2) >= 4, _age_done(2), 4])
			out.append(["Kış atlat", winters >= KIS_SART[3], winters, KIS_SART[3]])
			out.append(["Nüfus", vil.size() >= 40, vil.size(), 40])
			out.append(["Tarla karesi", count("field") >= 8, count("field") * 4, 32])
			out.append(["Kuyu", count("well") >= 1, count("well"), 1])
			out.append(["Ambar", am >= 2, am, 2])
			out.append(["4 uzun ev (çağın büyük işi)", lh >= 4, lh, 4])
		4:
			var lh4 := count_lv("hut", 2)
			out.append(["Bu çağdan gelişim", _age_done(3) >= 2, _age_done(3), 2])
			out.append(["Kış atlat", winters >= KIS_SART[4], winters, KIS_SART[4]])
			out.append(["Nüfus", vil.size() >= 55, vil.size(), 55])
			out.append(["Kültür", cult >= 5000, int(cult), 5000])
			out.append(["Uzun ev", lh4 >= 6, lh4, 6])
			out.append(["Gözetleme kulesi", count("tower") >= 2, count("tower"), 2])
			out.append(["2 alet atölyesi (çağın büyük işi)", count("workshop") >= 2, count("workshop"), 2])
	return out

# yaşam biçimi çarpanları
func era_k(what: String) -> float:
	match what:
		"gather": return [0.8, 0.9, 1.0, 1.0, 1.0][age]   # toplama süresi
		"hunt": return [1.25, 1.25, 1.0, 1.0, 1.0][age]   # et
		"farm": return [0.7, 0.85, 1.0, 1.0, 1.0][age]    # hasat
		"rock": return 0.75 if age >= 3 else 1.0     # taş kırma süresi (Bakır ve Tunç)
	return 1.0

func age_ready(x: Dictionary) -> bool:
	return age_reqs(x).all(func(r): return r[1])

func tech_avail(x: Dictionary) -> bool:
	if tech.has(x.k) or x.age > age:
		return false
	if x.has("req") and not tech.has(x.req):
		return false
	if x.has("need") and _age_done(x.age) < x.need:
		return false
	if st.get("cu", 0) < x.get("cu", 0) or st.get("sn", 0) < x.get("sn", 0):
		return false
	if not age_ready(x):
		return false
	return true

func tech_why(x: Dictionary) -> String:
	if tech.has(x.k):
		return ""
	if x.age > age:
		return "Önce " + AGES[x.age]
	if x.has("req") and not tech.has(x.req):
		return "Önce: " + tech_def(x.req).name
	if x.has("need") and age_reqs(x).is_empty():   # köy şartları varsa sayı orada
		var n := _age_done(x.age)
		if n < x.need:
			return "Önce bu çağdan %d gelişim (%d/%d)" % [x.need, n, x.need]
	if st.get("cu", 0) < x.get("cu", 0):
		return "%d bakır cevheri gerekli (%d/%d, tüccardan)" % [x.cu, st.get("cu", 0), x.cu]
	if st.get("sn", 0) < x.get("sn", 0):
		return "%d kalay gerekli (%d/%d, tüccardan ya da seferden)" % [x.sn, st.get("sn", 0), x.sn]
	for r in age_reqs(x):
		if not r[1]:
			return "Köy henüz hazır değil"
	return ""

func research(k: String) -> bool:
	var x := tech_def(k)
	if x.is_empty() or not tech_avail(x) or kp < x.cost:
		return false
	if x.has("up") and int(x.up) >= cag_sinir:
		tam_gerek.emit()
		return false
	kp -= x.cost
	tech[k] = 1
	st.cu -= x.get("cu", 0)
	st.sn = st.get("sn", 0) - x.get("sn", 0)
	if k == "yuk" or k == "evcil":
		upd_pack()
	if x.has("up"):
		age = x.up
		age_new = age   # arayüz çağ törenini gösterir
		Yollar.cag(self)
		Oyku.yaz(self, "cag", "%s başladı." % AGES[age])
		toast.emit("Yeni çağ: %s! Yaşam biçimi: %s. %s" % [AGES[age], ERA[age].n, ERA[age].d], false)
		if age == 1:
			warm_fauna(func() -> float: return randf())
			toast.emit("İklim ısınıyor: keçi, koyun ve yaban domuzu sürüleri göründü.", false)
		if age == 3:
			toast.emit("Kabilen Bakır Çağı'na ulaştı! Sırada Tunç Çağı ve taş anıt var.", false)
		if age == 4:
			cult += 20.0
			toast.emit("Ocaklarda tunç eriyor! Kabilen Tunç Çağı'na ulaştı.", false)
	else:
		toast.emit("%s öğrenildi. %s" % [x.name, x.d], false)
	if k == "kemik":
		tool_tier = maxi(tool_tier, 1)
	if k == "cakmak":
		tool_tier = maxi(tool_tier, 2)
	if k == "tunc_alet":
		tool_tier = 3
	if k == "kopek":
		sync_dogs(false)
	if k == "ruhlar" and faith == "":
		faith_ask = true
		toast.emit("Yaşlılar kabilenin yolunu konuşuyor. Yarın bir inanç seçeceksin.", false)
	jobs_changed.emit()
	return true

const ALET_M := {1: "b", 2: "fl", 3: "tn"}
## eldeki malzemeyle yapılabilecek en iyi alet (0 = malzeme yok)
func alet_kademe() -> int:
	for l in range(tool_tier, 0, -1):
		if int(st.get(ALET_M[l], 0)) >= 1:
			return l
	return 0

## usta bir alet yapar; köyde yeterince varsa en kötüsünün yerine geçer
func alet_yap() -> void:
	var l := alet_kademe()
	st.w -= 1
	st[ALET_M[l]] -= 1
	if st.t < adults().size() + 2:
		tq = (tq * st.t + l) / (st.t + 1.0)
		st.t += 1
	else:
		tq += (l - tq) / maxf(1.0, st.t)

func alet_ad() -> String:
	return TOOLN[clampi(roundi(tq), 0, 3)] if st.t > 0 else TOOLN[tool_tier]

func tool_mult() -> float:
	if tool_tier == 0:
		return 1.0
	return 1.0 + 0.15 * tq * minf(1.0, float(st.t) / maxi(1, adults().size()))

func faith_bonus() -> int:
	var n := count("totem")
	return (0 if n == 0 else 6 + (3 if n > 1 else 0)) + (6 if count("anit") > 0 else 0) + mini(3, count("menhir")) * 2

func hostiles() -> Array:
	return wolves + bears + raiders + campers

## köyde savunma gereken bir düşman var mı. Dağılmış baskından kampta kalan akıncılar sayılmaz:
## yoksa kamp durdukça köy savaşta sanılır, ne ocak başı ne şenlik ne av olurdu
func hostile_active() -> bool:
	return (wolves + bears + raiders + (campers if camp != null and camp.atk else [])).any(func(w): return not w.leave)

## oyuncunun bakması gereken an: düşman geldi ya da köy yanıyor (kendiliğinden yavaşlama)
func tehlike() -> bool:
	return not bburn.is_empty() or hostile_active()


# ---------------- zanaat, şifa, çobanlık ----------------
func nearest_b(v: Dictionary, k: String) -> Variant:
	var best = null
	var bd := 1e9
	for b in bld:
		if b.k != k or not b.done:
			continue
		var d := d2(b.i, b.j, v.x, v.y)
		if d < bd:
			bd = d
			best = b
	return best

func tool_ready() -> String:
	var l := alet_kademe()
	if st.t >= adults().size() + 2 and l < tq + 0.3:
		return "full"   # herkesin aleti var, eldeki malzeme daha iyisine yetmiyor
	if st.w < 1:
		return "odun"
	if l > 0:
		return "ok"
	return ["kemik", "kemik", "çakmaktaşı ya da kemik", "tunç külçe, çakmaktaşı ya da kemik"][tool_tier]

func craft_ready(kind: String) -> String:
	if kind == "tool":
		var tr := tool_ready()
		if tr == "ok" or Don.sirada(self) != null or (KuleOk.gerek(self) and KuleOk.yok(self) == ""):
			return "ok"
		var ek := Don.eksik(self)
		return Don.yok(self, ek[0][2], ek[0][3], ek[0][4] if ek[0].size() > 4 else 0) if tr == "full" and not ek.is_empty() else tr
	var gs := Giy.sirada(self, false)
	return "full" if gs == "" else ("deri" if gs == "?" else "ok")

func _deri_notu(r: String) -> String:
	if r == "deri" and st.hd >= 2:
		return " (ham deri var: %s)" % ("Deri germe yeri kur" if count("gergi") == 0 else "derici ata")
	return " (avcılar getirir)" if r == "kemik" or r == "deri" else ""

func try_craft(v: Dictionary, kind: String) -> bool:
	var b = nearest_b(v, "workshop" if kind == "tool" else "tailor")
	if b == null:
		return false
	var r := craft_ready(kind)
	if r != "ok":
		var key := kind + r
		if r != "full" and warned.get(key, -1) <= day:
			warned[key] = day + 3
			toast.emit("%s bekliyor: %s gerekli%s." % ["Alet ustası" if kind == "tool" else "Dikişçi", r, _deri_notu(r)], false)
		return false
	if go_to(v, b.i, b.j):
		v.job = {"type": "craft", "kind": kind, "b": b, "ph": "go"}
		return true
	return false

func try_heal(v: Dictionary) -> bool:
	var taken := []
	for o in vil:
		if o.job != null and o.job.type == "heal":
			taken.append(o.job.p)
	var c := Sifa.bakilacak(self, v).filter(func(o): return not taken.any(func(w): return is_same(w, o)))
	c.sort_custom(func(a, b): return a.sick > b.sick if a.sick != b.sick else d2(a.x, a.y, v.x, v.y) < d2(b.x, b.y, v.x, v.y))
	for n in mini(3, c.size()):
		if go_to(v, floori(c[n].x), floori(c[n].y)):
			v.job = {"type": "heal", "p": c[n], "ph": "go", "rt": 1.5}
			return true
	return false

func pen_count(b: Dictionary) -> int:
	return wild.filter(func(a): return a.pen == b).size()

## ağıldaki hayvanlar + yolda getirilenler
func pen_load(b: Dictionary) -> int:
	return pen_count(b) + vil.filter(func(o): return o.job != null and o.job.type == "tame" and is_same(o.job.pen, b)).size()

func try_herd(v: Dictionary) -> bool:
	var oku := Agil.okuz_gerek(self) and wild.any(func(a): return a.t == "bison" and a.pen == null)
	var pens := bld.filter(func(b): return b.k == "pen" and b.done and ((Agil.say(Agil.hayvan(self, b), "ox") == 0) if oku else pen_load(b) < 4))
	pens.sort_custom(func(a, b): return pen_load(a) < pen_load(b))
	if pens.is_empty():
		return false
	# başka bir çobanın peşine düştüğü hayvan seçilmez (iki kez evcilleştirme olmasın)
	var tam := []
	for o in vil:
		if o.job != null and o.job.type == "tame":
			tam.append(o.job.get("a"))
	var ok2 := oku   # saban için bir bizon alıştırılır, ağılda öküz olur
	var c := wild.filter(func(a): return ((a.t == "bison") if ok2 else (a.t == "goat" or a.t == "sheep")) and a.pen == null and a.follow == null and not tam.any(func(q): return is_same(q, a)))
	c.sort_custom(func(a, b): return d2(a.x, a.y, v.x, v.y) < d2(b.x, b.y, v.x, v.y))
	for n in mini(3, c.size()):
		if go_to(v, floori(c[n].x), floori(c[n].y)):
			v.job = {"type": "tame", "a": c[n], "pen": pens[0], "ph": "go", "rt": 1.5}
			return true
	return false


# ---------------- yaban hayvanları ----------------
func _wild(tp: String, x: float, y: float, pen = null) -> Dictionary:
	return {"t": tp, "x": x, "y": y, "hx": x, "hy": y, "tx": null, "ty": null, "wait": randf() * 3, "face": 1, "an": 0.0,
		"hp": WILDP[tp].hp, "pen": pen, "follow": null, "hit": 0.0}

func spawn_group(tp: String, n: int, r: Callable) -> void:
	var c := N / 2.0
	for tries in 400:
		var i := floori(r.call() * N)
		var j := floori(r.call() * N)
		var d := Vector2(i - c, j - c).length()
		if d < 12 or d > 50.0 * N / 128.0 or not walk(i, j):
			continue
		# dağ keçisi tepede, kunduz su kıyısında yaşar
		if tp == "ibex" and not (T(i, j).get("hl", false) or tries > 300):
			continue
		if tp == "beaver" and not near_water(i, j):
			if tries > 300:
				return
			continue
		var rr := 0.8 if tp == "beaver" else (4.0 if WILDP[tp].get("sm", false) else 2.0)
		var hd = null
		if HERD_R.has(tp) and n > 1:
			hd = {"x": i + 0.5, "y": j + 0.5, "tm": 10.0 + r.call() * 30.0, "t": tp}
			wherds.append(hd)
		for k in n:
			var q := land_near(i + 0.5, j + 0.5, rr, r)
			var a := _wild(tp, q.x, q.y)
			if hd != null:
				a.hd = hd
			wild.append(a)
		return

## yüklenen oyunda sürüler: aynı türden yakın hayvanlar yeniden bir sürü olur
func regroup_wild() -> void:
	wherds = []
	for a in wild:
		if a.pen != null or a.has("hd") or not HERD_R.has(a.t) or a.has("mig"):
			continue
		var hd := {"x": a.x, "y": a.y, "tm": 5.0 + randf() * 30.0, "t": a.t}
		var mem := 0
		for b in wild:
			if b.t == a.t and b.pen == null and not b.has("hd") and not b.has("mig") and d2(a.x, a.y, b.x, b.y) < 36.0:
				b.hd = hd
				mem += 1
		if mem > 1:
			wherds.append(hd)
		else:
			a.erase("hd")

## sürü merkezi arada bir yana doğru birkaç kare yer değiştirir; üyeler peşinden birlikte yürür
func herd_tick(dt: float) -> void:
	var c := N / 2.0
	for h in wherds:
		h.tm -= dt
		if h.tm > 0:
			continue
		h.tm = 25.0 + randf() * 35.0
		var sd := 1.0 if randf() < 0.5 else -1.0
		for k in 22:
			var st := Vector2(1, -1) * sd * (4.0 + randf() * 5.0) + Vector2(1, 1) * (randf() - 0.5) * 3.0
			if k >= 5:
				st = -st
			if k >= 10:   # yan yol kapalıysa (sık orman, kayalık): her yöne, daha kısa
				var ang := randf() * TAU
				st = Vector2(cos(ang), sin(ang)) * (2.0 + randf() * 3.5)
			var nx: float = h.x + st.x
			var ny: float = h.y + st.y
			var dc := Vector2(nx - c, ny - c).length()
			if walk_a(floori(nx), floori(ny)) and dc > 9 and dc < 55.0 * N / 128.0 and seg_ok(h.x, h.y, nx, ny, 3):
				h.x = nx
				h.y = ny
				h.nm = int(h.get("nm", 0)) + 1
				for a in wild:
					if is_same(a.get("hd"), h) and a.tx == null:
						a.wait = randf() * 1.5
				break

func spawn_wild(r: Callable) -> void:
	spawn_group("mammoth", 4, r)
	spawn_group("mammoth", 3, r)
	spawn_group("mammoth", 3, r)
	spawn_group("rhino", 2, r)
	spawn_group("rhino", 2, r)
	if N > 128:   # büyük harita: daha çok sürü, aynı sıklık
		spawn_group("mammoth", 3, r)
		spawn_group("mammoth", 3, r)
		spawn_group("rhino", 2, r)
	ice_fauna(r, 1 if N <= 128 else 2)
	if age >= 1:
		warm_fauna(r)

## Buz Çağı'nın öbür hayvanları: at, bizon, ren geyiği, dev geyik ve küçükler (k: harita büyüklüğü katı)
func ice_fauna(r: Callable, k: int) -> void:
	for n in k:
		spawn_group("horse", 5, r)
		spawn_group("bison", 4, r)
		if age < 2:
			spawn_group("rein", 5, r)
			spawn_group("mega", 2, r)
		for m in 3:
			spawn_group("hare", 2, r)
		spawn_group("fox", 1, r)
		spawn_group("fox", 1, r)
		spawn_group("ibex", 3, r)
		spawn_group("beaver", 2, r)

func warm_fauna(r: Callable) -> void:
	for tp in (["goat", "sheep", "boar", "goat", "sheep", "boar", "goat", "sheep"] if N > 128 else ["goat", "sheep", "boar", "goat", "sheep"]):
		spawn_group(tp, 3, r)

func respawn_wild() -> void:
	wherds = wherds.filter(func(h): return wild.any(func(a): return is_same(a.get("hd"), h)))
	if hunt_p > 5.0:
		toast.emit("Aşırı avdan ürken hayvanlar bu bahar geri dönmedi.", true)
		return
	var rf := func() -> float: return randf()
	var fk := 1 if N <= 128 else 2   # büyük haritada daha çok hayvan
	var cnt := func(tp: String) -> int: return wild.filter(func(a): return a.t == tp and a.pen == null).size() / fk
	if age < 2:
		if cnt.call("mammoth") < 4:
			spawn_group("mammoth", 3, rf)
		if cnt.call("rhino") < 2:
			spawn_group("rhino", 2, rf)
	elif not first.has("mam_end"):
		first.mam_end = 1
		wild = wild.filter(func(a): return a.pen != null or not (a.t in ["mammoth", "rhino", "rein", "mega"]))
		toast.emit("Mamutlar, yünlü gergedanlar, ren geyikleri ve dev geyikler kuzeye çekildi. Buz Çağı sona erdi.", false)
	if age < 2:
		if cnt.call("rein") < 4:
			spawn_group("rein", 4, rf)
		if cnt.call("mega") < 2:
			spawn_group("mega", 2, rf)
	if cnt.call("horse") < 4:
		spawn_group("horse", 4, rf)
	if cnt.call("bison") < 3:
		spawn_group("bison", 3, rf)
	for tp in ["hare", "hare", "fox", "ibex", "beaver"]:
		if cnt.call(tp) < 3:
			spawn_group(tp, 2, rf)
	if age >= 1:
		if cnt.call("boar") < 2:
			spawn_group("boar", 3, rf)
		for tp in ["goat", "sheep"]:
			if cnt.call(tp) < 3:
				spawn_group(tp, 3, rf)

var _gone := false   # göçen hayvan harita kıyısına vardı: bir sonraki adımda listeden çıkar

func update_wild(dt: float) -> void:
	if _gone:
		_gone = false
		wild = wild.filter(func(a): return not a.get("gone", false))
	herd_tick(dt)
	for a in wild:
		if a.pen != null:
			if a.t != "ox":
				a.pk = move_toward(float(a.get("pk", 1.0)), Agil.BOY, dt * 0.4)
			a.hx = a.pen.i + (1.5 if a.t == "ox" else 0.5)   # öküz ağılın yanında bağlı durur
			a.hy = a.pen.j + (0.1 if a.t == "ox" else 0.5)
			a.erase("hd")
		elif a.has("pk"):   # ağıl yıkıldı: doğal boyuna döner
			a.pk = float(a.pk) + dt * 0.4
			if a.pk >= 1.0:
				a.erase("pk")
		elif a.has("hd"):
			a.hx = a.hd.x
			a.hy = a.hd.y
		if a.follow != null:
			var fo: Dictionary = a.follow
			var fj = fo.job
			if not vil.has(fo) or fj == null or fj.type != "tame" or fj.get("a") != a:
				a.follow = null
				continue
			var dx: float = fo.x - a.x
			var dy: float = fo.y - a.y
			var l := sqrt(dx * dx + dy * dy)
			if l > 0.9:
				var sp := minf(l - 0.8, 1.9 * dt)
				a.x += dx / l * sp
				a.y += dy / l * sp
				a.an += dt * an_k
				a.ad = float(a.get("ad", 0.0)) + _ayak(a, dx, dy, 1.9) * sp / l
				if absf(dx - dy) > 0.01:
					a.face = 1 if dx - dy > 0 else -1
			continue
		if a.has("mig") and a.tx == null:
			var mg: Vector2 = a.mig
			var to := Vector2(mg.x - a.x, mg.y - a.y)
			if to.length() < 3.0:
				a.gone = true
				_gone = true
				continue
			var stp := to.normalized() * minf(5.0, to.length())
			for k in 6:
				if aim(a, a.x + stp.x + (randf() - 0.5) * 3, a.y + stp.y + (randf() - 0.5) * 3, k == 5):
					break
			if a.tx != null:
				a.stuck = 0
			else:
				# önü kapalı (su, bina): birkaç denemeden sonra sürü göçü bırakıp orada kalır
				a.stuck = int(a.get("stuck", 0)) + 1
				if a.stuck > 4:
					a.erase("mig")
					a.hx = a.x
					a.hy = a.y
			continue
		var W: Dictionary = WILDP[a.t]
		if W.get("fl", false) and a.pen == null:
			# ürkek hayvan: yakına gelen köylüden bir an kaçar, sonra dinlenir (avcı yine yetişebilir)
			a.fc = float(a.get("fc", randf() * 0.5)) - dt
			if a.fc <= 0.0:
				a.fc = 0.5
				if float(a.get("fl", 0.0)) <= -4.0:
					for v in vil:
						var ddx: float = a.x - v.x
						var ddy: float = a.y - v.y
						if ddx * ddx + ddy * ddy < 6.25:
							var l := maxf(0.1, sqrt(ddx * ddx + ddy * ddy))
							# kaçış yönü ekranda yana yakın (köylüden uzağa)
							var sx := 1.0 if ddx - ddy >= 0.0 else -1.0
							var fd := (Vector2(sx, -sx) * 0.75 + Vector2(ddx, ddy) / l * 0.5).normalized()
							if _flee(a, fd) and a.has("hd"):
								var h: Dictionary = a.hd
								for b in wild:
									if is_same(b.get("hd"), h) and b != a and float(b.get("fl", 0.0)) <= 0.0:
										_flee(b, fd)
								var hnx: float = h.x + fd.x * 5.0
								var hny: float = h.y + fd.y * 5.0
								var hdc := Vector2(hnx - N / 2.0, hny - N / 2.0).length()
								# kaçan sürünün merkezi suyu aşmasın, haritanın ucuna (komşu köylere) kaymasın
								if walk_a(floori(hnx), floori(hny)) and hdc > 9 and hdc < 55.0 * N / 128.0 and seg_ok(h.x, h.y, hnx, hny, 3):
									h.x += fd.x * 5.0
									h.y += fd.y * 5.0
							break
			a.fl = maxf(-5.0, float(a.get("fl", 0.0)) - dt)
		if a.tx == null:
			a.wait -= dt
			if a.wait <= 0:
				for k in 8:
					if a.pen != null:
						var ay: Vector2 = Agil.yer(self, a) if a.t != "ox" else Vector2(a.hx, a.hy) + Vector2(randf() - 0.5, randf() - 0.5) * 0.6
						if a.t != "ox" and d2(ay.x, ay.y, a.x, a.y) < 0.02:   # yerinde: olduğu yerde otlar, bakınır
							a.face = Agil.YUZ[a.ky]
							break
						a.tx = ay.x
						a.ty = ay.y
						a.wp = []
						break
					var o := side_off(HERD_R[a.t] if a.has("hd") else WROAM.get(a.t, 5.0))
					var x: float = a.hx + o.x
					var y: float = a.hy + o.y
					if aim(a, x, y, k == 7):
						break
				a.wait = (4.0 if a.t == "mammoth" else 2.0) + randf() * 5
				if a.pen == null and not a.has("hd") and randf() < 0.05 and a.t != "beaver" and a.t != "ibex":
					var nx: float = a.hx + (randf() - 0.5) * 10
					var ny: float = a.hy + (randf() - 0.5) * 10
					var dc := Vector2(nx - N / 2.0, ny - N / 2.0).length()
					if walk_a(floori(nx), floori(ny)) and dc > 9 and dc < 55.0 * N / 128.0 and seg_ok(a.hx, a.hy, nx, ny, 3):
						a.hx = nx
						a.hy = ny
		else:
			amble(a, dt, W.sp * (3.4 if float(a.get("fl", 0.0)) > 0.0 else 1.0))


# ---------------- tehlikeler: ayı, akıncılar, köpekler ----------------
func _spot(r0: float, r1: float, m: int) -> Variant:
	var f := fire()
	for k in 80:
		var a := randf() * TAU
		var rr := r0 + randf() * (r1 - r0)
		var i := floori(f.i + 0.5 + cos(a) * rr)
		var j := floori(f.j + 0.5 + sin(a) * rr)
		if _ok(m, i, j):
			return Vector2i(i, j)
	return null

func _leave_path(w: Dictionary, m: int) -> Variant:
	var sp = _spot(30, 36, m)
	return astar(floori(w.x), floori(w.y), sp.x, sp.y, m, true) if sp != null else null

# zırh ve "cesur" özelliği her hasarda (kurt, ayı, akıncı, av hayvanı) geçerli
func hurt(tg: Dictionary, dmg: int) -> void:
	var dm := float(dmg)
	dm *= Don.korun(self, tg)
	if tg.get("tr", "") == "cesur":
		dm *= 0.75
	var hp0: int = tg.hp
	tg.hp -= roundi(dm)
	if hp0 >= 40 and tg.hp < 40 and tg.hp > 0:
		vlog(tg, "Ağır yaralandı.")

## saldıran, hedefinin üstüne çıkmaz: yarım kare yanında durur, yüzünü ona döner (ısırma ve vurma uzaklığı bundan geniş)
func saldir_yuru(w: Dictionary, dt: float, spd: float) -> void:
	var tg = w.tgt
	if tg != null and not tg.hidden and d2(tg.x, tg.y, w.x, w.y) < (0.45 if w.get("chief", false) or w.kind == "bear" else 0.3):
		w.an += dt * an_k
		w.du = true   # yolu var ama duruyor: çizimde bacaklar yerde
		var sx: float = (tg.x - w.x) - (tg.y - w.y)
		if absf(sx) > 0.08:
			w.face = 1 if sx > 0.0 else -1
		return
	w.du = false
	step_path(w, dt, spd)

## akıncı yolu karelerin tam ortasından değil, kendi şeridinden geçer (kare içinde kalır): kalabalık tek sıra üst üste yürümez
func _serit(w: Dictionary, p: Array) -> Array:
	var no: int = w.get("no", 0)
	var o := Vector2.from_angle(no * 2.4) * 0.38 * sqrt((no % 12 + 0.5) / 12.0)
	var son := Vector2(w.x, w.y)
	for k in p.size():
		var q: Vector2 = p[k] + o
		if seg_ok(son.x, son.y, q.x, q.y):   # şerit kıyı köşesini sıyırıyorsa karenin ortasından geçer
			p[k] = q
		son = p[k]
	return p

## arkadaşı iteleyince yolundan kayan akıncı kıyı köşesini sudan kesmesin: suya girecekse kıyı boyunca kayar
func _kiyida(w: Dictionary, ox: float, oy: float) -> void:
	var i := floori(w.x)
	var j := floori(w.y)
	if not inb(i, j) or kuru(i, j):
		return
	var i0 := floori(ox)
	var j0 := floori(oy)
	if not inb(i0, j0) or not kuru(i0, j0):
		return
	if kuru(i0, j):
		w.x = clampf(w.x, i0 + 0.02, i0 + 0.98)
	elif kuru(i, j0):
		w.y = clampf(w.y, j0 + 0.02, j0 + 0.98)
	else:
		w.x = ox
		w.y = oy

## birbirine 0,45 kareden yakın duranlar usulca ayrılır
func _ayril(L: Array, dt: float) -> void:
	var n := L.size()
	var it := minf(1.0, dt * 5.0) * 0.5
	for i in n:
		var a: Dictionary = L[i]
		for j in range(i + 1, n):
			var b: Dictionary = L[j]
			var o := Vector2(b.x - a.x, b.y - a.y)
			var m := o.length()
			if m >= 0.45:
				continue
			o = (o / m if m > 0.001 else Vector2.from_angle(j * 2.4)) * (0.45 - m) * it
			if walk_r(floori(a.x - o.x), floori(a.y - o.y)):
				a.x -= o.x
				a.y -= o.y
			if walk_r(floori(b.x + o.x), floori(b.y + o.y)):
				b.x += o.x
				b.y += o.y

func bite_check(w: Dictionary, dmg: int, cool: float, why: String) -> void:
	var tg = w.tgt
	if tg != null and vil.has(tg) and not tg.hidden and not fire_safe(tg.x, tg.y) and d2(tg.x, tg.y, w.x, w.y) < (VUR_R if w.has("no") else 0.6) and w.bite <= 0:
		w.bite = cool
		hurt(tg, roundi(dmg * Sinav.vurus(self)) if w.kind == "raider" else dmg)
		if tg.hp <= 0:
			kill_vil(tg, why)
		elif tg.role != "hunt" and tg.get("tr", "") != "cesur" and not (tg.job != null and tg.job.type == "flee"):
			start_flee(tg)

# akıncılar yan yana durunca hasar bölünüp akın kolaylaşıyordu (ölüm 2,7 → 0,3): üçü birlikte eski zorluğu verir (ölçüm: tests/akin_olc.gd)
const BIRLIK := 0.1      # arkadaşının dövüştüğü kişi bu katla yakın sayılır
const BIRLIK_N := 8      # bir kişiye en çok bu kadarı yönelir
const VUR_R := 1.1       # silahın erişimi (kare, karesi): arkadakiler de yetişir
const DAG := 0.3         # akın bu kadar dağınık çıkar
func chase(w: Dictionary, m: int, radius: float) -> Variant:
	var tg = null
	var bd := radius * radius
	# akıncılar birlikte saldırır: arkadaşının dövüştüğü kişi daha yakın sayılır (yan yana dururlar ama hasar bölünmez)
	var ark := {}
	if m == 2:
		for o in (raiders if w.kind == "raider" else campers):
			if o.tgt != null and not is_same(o, w):
				ark[o.tgt.id] = int(ark.get(o.tgt.id, 0)) + 1
	for v in vil:
		if v.hidden or (m != 2 and fire_safe(v.x, v.y)):
			continue
		var q := d2(v.x, v.y, w.x, w.y)
		var r2 := q
		# akıncı yağma peşinde: kaçanı uzağa kovalamaz, yalnız dibindekine saldırır
		if m == 2 and q > 2.25 and v.job != null and v.job.type == "flee":
			continue
		if r2 > radius * radius:
			continue
		if ark.has(v.id) and int(ark[v.id]) < BIRLIK_N:
			q *= BIRLIK
		if q < bd:
			bd = q
			tg = v
	w.tgt = null
	if tg != null:
		if d2(tg.x, tg.y, w.x, w.y) < 2.25 and dry_line(w.x, w.y, tg.x, tg.y):   # düz koşu suyu kesmesin (akıncı suya düşüp takılıyordu)
			w.path = [Vector2(tg.x, tg.y)]
			w.tgt = tg
		else:
			var p = astar(floori(w.x), floori(w.y), floori(tg.x), floori(tg.y), m, true)
			if p != null:
				w.path = _serit(w, p) if m == 2 else p
				w.tgt = tg
	return w.tgt

func spawn_bear() -> void:
	var sp = _spot(16, 24, 1)
	if sp == null:
		return
	bears.append({"kind": "bear", "x": sp.x + 0.5, "y": sp.y + 0.5, "hp": 6, "path": [], "rt": 0.0, "bite": 0.0, "an": 0.0, "ad": 0.0, "face": 1, "leave": false, "tgt": null, "life": 45.0})
	say("Bir mağara ayısı köyün yakınında dolaşıyor! Yakındakiler kaçıyor, avcılar onu durdurabilir.", true, sp.x + 0.5, sp.y + 0.5)
	# kükreme: ayının yakınında, ocaktan uzaktaki savaşmayanlar hemen sığınağa döner
	for v in vil:
		if v.hidden or v.role == "hunt" or v.role == "guard" or fire_safe(v.x, v.y):
			continue
		if v.job != null and (v.job.type == "flee" or v.job.type == "hide"):
			continue
		if d2(v.x, v.y, sp.x + 0.5, sp.y + 0.5) < 14.0 * 14.0:
			start_flee(v)
	if not first.has("bear_seen"):
		first.bear_seen = 1
		gain_kp(1, "ilk kez ayı görüldü")

func update_bears(dt: float) -> void:
	for w in bears.duplicate():
		w.rt -= dt
		w.bite -= dt
		w.life -= dt
		if w.life <= 0 and not w.leave:
			w.leave = true
			w.rt = 0.0
			w.life = 30.0
		if w.leave:
			if w.rt <= 0:
				w.rt = 99.0
				var p = _leave_path(w, 1)
				if p == null:
					bears.erase(w)
					continue
				w.path = p
			if step_path(w, dt, 1.2) or w.life <= 0:
				bears.erase(w)
			continue
		if w.rt <= 0:
			w.rt = 1.2
			if chase(w, 1, 4.5) == null and w.path.is_empty():
				for k in 6:
					var i := floori(w.x + (randf() - 0.5) * 8)
					var j := floori(w.y + (randf() - 0.5) * 8)
					if walk_w(i, j) and Vector2(i - N / 2.0, j - N / 2.0).length() > 6:
						var p = astar(floori(w.x), floori(w.y), i, j, 1, true)
						if p != null:
							w.path = p
							break
		saldir_yuru(w, dt, 1.6 if w.tgt != null else 0.7)
		var bb: float = w.bite
		bite_check(w, 35, 2.0, "mağara ayısının saldırısında öldü")
		if w.bite > bb and not w.leave:
			# ısırdı: üç ısırıktan sonra ayı ormana çekilir
			w.nb = int(w.get("nb", 0)) + 1
			if w.nb >= 3:
				w.leave = true
				w.rt = 0.0
				w.tgt = null
				w.life = 30.0
		if over:
			return

func spawn_raid() -> void:
	if camp == null and diff > 0:
		make_camp()
	var sp = null
	var tb = raid_tribe()
	if tb != null:
		var f0 := fire()
		var dv := Vector2(tb.i - f0.i, tb.j - f0.j).normalized()
		for k in 40:
			var q := Vector2(f0.i + 0.5, f0.j + 0.5) + dv * (22.0 + randf() * 6.0) + Vector2(randf() - 0.5, randf() - 0.5) * 8
			if walk_r(floori(q.x), floori(q.y)):
				sp = Vector2i(floori(q.x), floori(q.y))
				break
	if sp == null and camp != null:
		var f := fire()
		var mid := Vector2(camp.x, camp.y).lerp(Vector2(f.i + 0.5, f.j + 0.5), 0.4)
		for k in 30:
			var q := mid + Vector2(randf() - 0.5, randf() - 0.5) * 6
			if walk_r(floori(q.x), floori(q.y)):
				sp = Vector2i(floori(q.x), floori(q.y))
				break
	if sp == null:
		sp = _spot(20, 28, 2)
	if sp == null:
		return
	var n := raid_size()
	var hp := 4 + age / 2 + (1 if tech.has("deri_zirh") else 0) + (2 if tech.has("bakir_silah") else 0)
	for k in n:
		var rq := land_near(sp.x + 0.5, sp.y + 0.5, 1.0 + DAG * sqrt(n), func() -> float: return randf())
		raiders.append({"kind": "raider", "no": k, "x": rq.x, "y": rq.y, "hp": hp, "hpm": hp, "path": [], "rt": randf(), "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "loot": null, "brk": 0.0, "fz": null, "life": 40.0})
	raid_on = n
	raid_killed = 0
	raid_stole = false
	raid_base = {"f": yiyecek(), "w": int(st.w)}
	at_hint = Vector2(sp.x + 0.5, sp.y + 0.5)
	raid_src = int(tb.id) if tb != null else -1
	toast.emit(("%s kabilesinden akın! " % tb.n if tb != null and tb.found else "Akın! ") + "%d yabancı savaşçı köye saldırıyor.%s" % [n, " Avcılar savunmaya çıkıyor." if vil.any(func(v): return v.role == "hunt") else " Köylüler kulübelere sığınacak."], true)

func steal(w: Dictionary) -> void:
	# akıncı başına %12 (en çok 30×DK), ama bir akın toplamda stokun en çok %35'ini götürür
	if raid_base.is_empty():
		raid_base = {"f": yiyecek(), "w": int(st.w), "tf": 0, "tw": 0}
	var f := mini(floori(yiyecek() * 0.12), maxi(0, floori(raid_base.f * 0.35) - int(raid_base.get("tf", 0))))
	var wd := mini(floori(st.w * 0.12), maxi(0, floori(raid_base.w * 0.35) - int(raid_base.get("tw", 0))))
	f = mini(f, roundi(30 * DK))   # bir akıncı sırtında en çok bu kadar taşır
	wd = mini(wd, roundi(30 * DK))
	raid_base.tf = int(raid_base.get("tf", 0)) + f
	raid_base.tw = int(raid_base.get("tw", 0)) + wd
	var f1 := mini(f, sofra())   # önce hazır yiyecek, sonra tahıl çuvalları
	sofra_al(f1)
	var f2 := mini(f - f1, int(st.ta))
	st.ta -= f2
	var f3 := mini(f - f1 - f2, int(st.un))
	st.un -= f3
	st.fi = maxi(0, int(st.fi) - (f - f1 - f2 - f3))
	st.w -= wd
	w.loot = {"f": f, "w": wd}
	if f + wd > 0:
		raid_stole = true
	if f + wd > 0:
		say("Akıncılar %d yiyecek ve %d odun çaldı!" % [f, wd], true, w.x, w.y)
	if horde_on:
		Sinav.yak(self, w)
	w.leave = true
	w.rt = 0.0

func remove_bld(b: Dictionary) -> void:
	bld.erase(b)
	_fr_day = -1
	for c in bld_cells(b):
		bld_at[c.y * N + c.x] = null
		_unbury_res(c.y * N + c.x)
		cell_dirty(c.x, c.y)
	for v in vil:
		var j = v.job
		if j != null and (j.get("b") == b or j.get("w") == b or j.get("pen") == b):
			v.hidden = false
			release(v)
			v.job = null
			v.path = []
	for a in wild:
		if a.pen == b:
			a.pen = null
			a.hx = a.x
			a.hy = a.y
	if b.k == "iskele":
		Isk.kalkti(self, b)
	if (b.k == "kopru" or b.k == "iskele"):
		Kop.bosalt(self, b)
	if b.k == "kapi":
		Kapi.say(self)
	# yıkılan binanın etkileri hemen kalksın
	if b.k == "well" or b.k == "field":
		upd_wet()
	if b.k == "pen":
		upd_pack()
	if b.k == "forester":
		Orm.kur(self)
	if b.k == "tower":
		st.ok += int(b.ok)
	if b.k == "hut":
		Ev.dagit(self)
	if b.k == "lodge":
		while dogs.size() > dog_target():
			dogs.pop_back()

const AKIN_SN := 45.0   # akıncılar en çok bu kadar kalır (gün uzadı, akın uzamadı); akşam olunca zaten çekilirler

func update_raiders(dt: float) -> void:
	if raid_on and raiders.is_empty():
		# üçte biri düşürülürse ya da hiçbir şey çalamadan dönerlerse püskürtülmüş sayılır
		var won := raid_killed * 3 >= raid_on or not raid_stole
		raid_on = 0
		toast.emit("Akın püskürtüldü!" if won else "Akıncılar yağmalayıp çekildi. Daha çok avcı, kule ve duvar gerek.", not won)
		if won:
			stats.raids = stats.get("raids", 0) + 1
			# püskürtülen akın caydırır: bir sonraki geç gelir
			if raid_at >= 0 and not horde_on:
				raid_at += 6
		var rtb = tribe_by_id(raid_src)
		if rtb != null:
			tribe_rel(rtb, -5 if won else 3)
			if won:
				rtb.pop = maxi(4, int(rtb.pop) - 1)
		raid_src = -1
		if horde_on:
			horde_on = false
			if won:
				gain_kp(3, "büyük akın püskürtüldü")
				cult += 10.0
				add_mood(8, 6)
				stats.horde = stats.get("horde", 0) + 1
				toast.emit("Büyük akın püskürtüldü! Kabilenin adı dört bir yana yayıldı.", false)
				Oyku.yaz(self, "savas", "Büyük akın püskürtüldü.")
		if won and not first.has("raid"):
			first.raid = 1
			gain_kp(2, "ilk akın püskürtüldü")
	var fr := day_frac()
	var late := fr > 0.8 or fr < 0.15
	_ayril(raiders, dt)
	for w in raiders.duplicate():
		w.rt -= dt
		w.bite -= dt
		w.ag = float(w.get("ag", 0.0)) + dt
		if (late or w.ag > AKIN_SN) and not w.leave:
			w.leave = true
			w.rt = 0.0
			w.tgt = null
		if w.leave:
			w.life -= dt
			if w.rt <= 0:
				w.rt = 99.0
				w.fz = null
				var p = _leave_path(w, 2)
				if p == null:
					raiders.erase(w)
					continue
				w.path = _serit(w, p)
			var cx: float = w.x
			var cy: float = w.y
			if step_path(w, dt, 1.7) or w.life <= 0:
				raiders.erase(w)
			_kiyida(w, cx, cy)
			continue
		if w.fz != null:
			if not bld.has(w.fz):
				w.fz = null
				w.rt = 0.0
			else:
				w.brk -= dt
				w.an += dt * an_k
				if w.brk <= 0:
					remove_bld(w.fz)
					say("Akıncılar bir %s kırdı!" % {"fence": "çiti", "wall": "kazık duvarı", "swall": "taş duvarı"}.get(w.fz.k, "çiti"), true, w.x, w.y)
					w.fz = null
					w.rt = 0.0
				continue
		if w.rt <= 0:
			w.rt = 1.0
			if chase(w, 2, 5.0) == null:
				var tbs := bld.filter(func(b): return b.done and (b.k == "store" or b.k == "fire"))
				tbs.sort_custom(func(a, b): return d2(a.i, a.j, w.x, w.y) < d2(b.i, b.j, w.x, w.y))
				if not tbs.is_empty():
					var tb: Dictionary = tbs[0]
					if d2(tb.i + 0.5, tb.j + 0.5, w.x, w.y) < 2.3:
						steal(w)
						continue
					var p = astar(floori(w.x), floori(w.y), tb.i, tb.j, 2)
					if p != null:
						w.path = _serit(w, p)
					else:
						var fs := bld.filter(func(b): return WALLS.has(b.k))
						fs.sort_custom(func(a, b): return d2(a.i, a.j, w.x, w.y) < d2(b.i, b.j, w.x, w.y))
						if not fs.is_empty():
							var fz: Dictionary = fs[0]
							if d2(fz.i + 0.5, fz.j + 0.5, w.x, w.y) < 2.3:
								w.fz = fz
								w.brk = {"fence": 9.0 if tech.has("kazik") else 3.0, "wall": 20.0, "swall": 45.0}[fz.k]
								w.path = []
							else:
								var q = astar(floori(w.x), floori(w.y), fz.i, fz.j, 2)
								if q != null:
									w.path = _serit(w, q)
		var ox: float = w.x
		var oy: float = w.y
		saldir_yuru(w, dt, 1.9 if w.tgt != null else 1.5)
		_kiyida(w, ox, oy)
		bite_check(w, 20 + (6 if age >= 3 else 0), 1.3, "akıncılar tarafından öldürüldü")
		if over:
			return

func kill_foe(w: Dictionary, v) -> void:
	var who: String = v.name if v != null else ""
	if v != null:
		vlog(v, {"bear": "Bir mağara ayısını öldürdü.", "raider": "Bir akıncıyı yere serdi."}.get(w.kind, "Bir kurdu öldürdü."))
	if w.kind == "bear":
		bears.erase(w)
		Yig.birak(self, w.x, w.y, {"et": 15, "hd": 2, "b": 3})
		toast.emit("%s mağara ayısını öldürdü!" % (who if who != "" else "Köpekler"), false)
		if not first.has("bear"):
			first.bear = 1
			gain_kp(1, "ilk ayı avı")
	elif w.kind == "camper":
		campers.erase(w)
		if randf() < 0.5:
			Yig.birak(self, w.x, w.y, {"fl": 1})
	elif w.kind == "raider":
		raiders.erase(w)
		raid_killed += 1
		if w.get("chief", false):
			say("Akıncı reisi düştü!", false, w.x, w.y)
			for o in raiders:
				o.leave = true
				o.rt = 0.0
		elif Sinav.bozgun(self):
			say("Akıncılar bozguna uğradı, kaçıyorlar!", false, w.x, w.y)
			for o in raiders:
				o.leave = true
				o.rt = 0.0
		var gm := {"f": 0, "w": 0, "fl": 1 if randf() < 0.5 else 0}
		if w.loot != null:   # yağma düştüğü yerde kalır, geri taşınır
			gm.f = int(w.loot.f)
			gm.w = int(w.loot.w)
		Yig.birak(self, w.x, w.y, gm)
	else:
		wolves.erase(w)
		Yig.birak(self, w.x, w.y, {"hd": 1})
		if not first.has("wolfkill"):
			first.wolfkill = 1
			toast.emit("%s bir kurdu öldürdü." % (who if who != "" else "Bir köpek"), false)
			gain_kp(1, "ilk kurt öldürüldü")

## köpek sayısı: av kulübesi başına bir (köpek gelişimiyle) + kartla alınan kurt yavruları (stats.pup)
func dog_target() -> int:
	return (count("lodge") if tech.has("kopek") else 0) + int(stats.get("pup", 0)) + int(stats.get("yav", 0))

func kopek_yap(x: float, y: float) -> Dictionary:
	return {"x": x, "y": y, "path": [], "rt": 0.0, "an": 0.0, "face": 1, "bite": 0.0, "run": false, "ad": 0.0}

func sync_dogs(silent: bool) -> void:
	while dogs.size() < dog_target():
		var b = null
		for x in bld:
			if x.k == "lodge" and x.done:
				b = x
				break
		if b == null or dogs.size() >= (count("lodge") if tech.has("kopek") else 0):
			var f := fire()   # yavrular ocağın yanında
			dogs.append(Kpk.kur(self, kopek_yap(f.i + 0.5, f.j + 1.5)))
			continue
		dogs.append(Kpk.kur(self, kopek_yap(b.i + 0.5, b.j + 1.2)))
		if not silent:
			toast.emit("Av kulübesine bir köpek geldi: %s." % dogs[-1].nm, false)

## sofradaki ağız sayısı: çocuk ve köpek yarım
func agiz() -> float:
	var kids := vil.filter(func(v): return v.child).size()
	return vil.size() - kids * 0.5 + dogs.size() * 0.5

func update_dogs(dt: float) -> void:
	if dogs.is_empty():
		return
	var hunters := []
	for v in vil:
		if v.role == "hunt":
			hunters.append(v)
	for k in dogs.size():
		var d: Dictionary = dogs[k]
		d.rt -= dt
		d.bite -= dt
		var ufak := Kpk.kucuk(self, d)
		var own = Kpk.pes(self, d) if ufak else (hunters[k % hunters.size()] if not hunters.is_empty() else null)
		var foe = null
		var bd := 30.0
		for w in hostiles():
			if w.leave or kopek_ac or ufak:
				continue
			var q := d2(w.x, w.y, d.x, d.y)
			if q < bd:
				bd = q
				foe = w
		if foe != null:
			d.run = true
			if bd < 0.7:
				d.path = []
				if d.bite <= 0:
					d.bite = 1.1
					foe.hp -= 1
					if foe.hp <= 0:
						kill_foe(foe, null)
			elif d.rt <= 0:
				d.rt = 0.6
				if bd < 2.25 and dry_line(d.x, d.y, foe.x, foe.y):
					d.path = [Vector2(foe.x, foe.y)]
				else:
					var p = astar(floori(d.x), floori(d.y), floori(foe.x), floori(foe.y), 0, false, false)
					d.path = p if p != null else []
			step_path(d, dt, 2.4)
			continue
		d.run = false
		if not walk_r(floori(d.x), floori(d.y)):
			d.path = []
			_nudge_out(d, floori(d.x), floori(d.y))   # durduğu yere bina kuruldu ya da yol binada bitti
		if own != null and not own.get("hidden", false):
			var tx: float = own.x - 0.6
			var ty: float = own.y + 0.5
			if d2(tx, ty, d.x, d.y) > 2.5 and d.rt <= 0:
				d.rt = 1.0
				var p = astar(floori(d.x), floori(d.y), floori(tx), floori(ty), 0, false, false)
				# sahibi binada ya da binanın dibinde: köpek yolun binada biten kısmını yürümez, kapıda bekler
				while p != null and not p.is_empty() and not walk_r(floori(p[p.size() - 1].x), floori(p[p.size() - 1].y)):
					p.pop_back()
				d.path = p if p != null else []
		if not d.path.is_empty():
			step_path(d, dt, 2.2)



# ---------------- komutlar ----------------
func _demolish_field(fg: int) -> void:
	var m := Vector2(field_rect(fg).get_center()) + Vector2(0.5, 0.5)
	var w := 0.0
	for b in field_group(fg):
		w += 10.0 * b.u * (0.5 if b.done or b.get("moved", false) else 1.0)
		remove_bld(b)
	st.w += floori(w)
	say("Tarla bozuldu. %d odun geri alındı." % floori(w), false, m.x, m.y)
	assign_roles()
	jobs_changed.emit()

## yapıyı hemen kaldırır. yere: malzeme depoya değil yerine yığın olarak kalır (köylü söktü; tarlada yalnız o parsel)
func demolish(b: Dictionary, yere := false) -> void:
	if b.k == "fire" or not bld.has(b):
		return
	if b.k == "field" and not yere:
		_demolish_field(b.fg)
		return
	var dn := Yik.donen(self, b)
	var half: bool = dn.half
	if yere:
		remove_bld(b)
		Yik.yigin(self, Kop.kiyi(b) if (b.k == "kopru" or b.k == "iskele") else (Vector2(Bal.kiyi(b)) + Vector2(0.5, 0.5) if b.k == "sepet" else bld_mid(b)), dn)
	else:
		st.w += dn.w
		st.s += dn.s
		st.tn += dn.tn   # anıtın tuncu da geri gelir
		remove_bld(b)
	if b.k == "odunluk" and st.yk > Odun.yer(self):   # sığmayan istif depoya odun olarak döner
		st.w += floori((st.yk - Odun.yer(self)) / float(Odun.KAT))
		st.yk = Odun.yer(self)
	for v in vil:
		if v.carry != null and v.carry.r == "clay" and v.job == null:
			v.carry = null
	if not yere:
		say("%s yıkıldı.%s" % [BD[b.k].name, " Malzemenin yarısı geri alındı." if half else " Malzeme geri alındı."], false, b.i + 0.5, b.j + 0.5)
	assign_roles()
	jobs_changed.emit()

func move_bld(b: Dictionary, i: int, j: int) -> bool:
	if not can_place(i, j, b.k):
		toast.emit("Balıkçı kulübesi su kenarına kurulmalı." if b.k == "fish" and inb(i, j) and not near_water(i, j) else "Buraya taşınamaz.", false)
		return false
	_fr_day = -1
	bld_at[b.j * N + b.i] = null
	cell_dirty(b.i, b.j)
	for v in vil:
		var jb = v.job
		if jb != null and (jb.get("b") == b or jb.get("w") == b or jb.get("pen") == b):
			v.hidden = false
			release(v)
			v.job = null
			v.path = []
	if b.k == "hut":
		Ev.tasindi(self, b.j * N + b.i, j * N + i)
	b.i = i
	b.j = j
	bld_at[j * N + i] = b
	cell_dirty(i, j)
	if b.up:
		st.w += UPG[b.k].cost.w
		st.s += UPG[b.k].cost.s
		b.up = false
		b.uprog = 0.0
	if b.done:
		b.moved = true
	b.done = false
	b.prog = 0.0
	b.stage = "empty"
	b.g = 0.0
	for a in wild:
		if a.pen == b:
			a.x = i + 0.5
			a.y = j + 0.5
	if b.k == "forester":
		Orm.kur(self)
	say("%s taşınıyor; köylüler yeni yerde yeniden kuracak." % BD[b.k].name, false, i + 0.5, j + 0.5)
	return true

func set_role(v: Dictionary, r: String) -> void:
	if v.role == r:
		return
	var n := vil.filter(func(o): return o.role == r).size() if r != "" else 0
	if r != "" and n >= slots(r):
		toast.emit("Bu iş için yer yok.", false)
		return
	if v.role != "":
		want[v.role] = maxi(0, want[v.role] - 1)
	v.role = r
	if r != "":
		want[r] = maxi(int(want.get(r, 0)), n + 1)
	if v.job != null and not ["carry", "sleep", "flee", "hide"].has(v.job.type):
		release(v)
		v.job = null
		v.path = []
		if v.carry != null and v.carry.r == "clay":
			v.carry = null
	assign_roles()
	jobs_changed.emit()
	toast.emit("%s artık %s." % [v.name, role_def(r).name.to_lower() if r != "" else "serbest"], false)

func add_worker(r: String) -> void:
	var eski := vil.filter(func(v): return v.role == r)
	var neden := ise_al(r)
	if neden != "":
		toast.emit(neden, false)
		return
	for v in vil:
		if v.role == r and not eski.any(func(e): return is_same(e, v)):
			toast.emit("%s artık %s." % [v.name, role_def(r).name.to_lower()], false)

func send_to(v: Dictionary, i: int, j: int) -> bool:
	if not walk(i, j):
		toast.emit("Oraya gidilemez.", false)
		return false
	release(v)
	v.hidden = false
	if v.carry != null and v.carry.r == "clay":
		v.carry = null
	if go_to(v, i, j):
		v.job = {"type": "goto", "ph": "go"}
		toast.emit("%s oraya gidiyor." % v.name, false)
		return true
	toast.emit("Oraya yol yok.", false)
	return false

func mark_area(o: Dictionary) -> int:
	_pri_t = -99.0
	var n := 0
	for q in res:
		if q.k == o.k and q.amt > 0 and d2(q.i, q.j, o.i, o.j) <= 9:
			if not q.pri:
				n += 1
			q.pri = true
	return n


# ---------------- kış tahmini ve otomatik kurallar ----------------
## çömlek ve ambarların bozulmaktan koruduğu yiyecek
func korunan() -> float:
	return (int(st.p) * 10 + count_lv("store", 2) * 25) * GU

func forecast() -> Dictionary:
	var s := season()
	var pop := vil.size()
	var base := agiz() * DK * tore_food() * diff_food() * (1.0 + mini(40, maxi(0, pop - 20)) * 0.01)   # kalabalık köy biraz daha çok yer (tüketimle aynı; 60 kişide ×1.4 tavan)
	var harsh := wk() == "harsh"
	var in_s := day % SDAYS
	var eat_n := ceili(base)
	var spring := eat_n * 3   # bahar başı: ekin yetişene kadar ~3 gün
	var eat_w := ceili(base * 1.5 * (1.25 if harsh else 1.0))
	var eat_now := eat_w if s == 3 else eat_n
	var to_winter := 0
	var winter_left := 0
	var need_food := 0
	var winter_wood := 0
	if s < 3:
		to_winter = (3 - s) * SDAYS - in_s
		need_food = eat_n * to_winter + ceili(base * 1.5) * SDAYS + spring
		winter_wood = Odun.ihtiyac(self)
	else:
		winter_left = SDAYS - in_s
		need_food = eat_w * winter_left + spring
		winter_wood = Odun.ihtiyac(self)
	# kışın (ve bahar başının) tamamı depoya sığıyor mu?
	var store_need := (ceili(base * 1.5) * SDAYS if s < 3 else eat_w * winter_left) + spring
	var spoil := floori((maxf(0, st.f - korunan()) + int(st.et) * 4.0) * (0.1 if s == 1 else (0.02 if s == 3 else 0.06)) * (0.5 if st.tz * 15 >= pop * GU else 1.0) * (1.0 - 0.1 * trad_lv("ocak")) * Ara.eksi(self, "is") * Zor.bozul(self))
	return {"s": s, "to_winter": to_winter, "winter_left": winter_left, "eat_now": eat_now,
		"food_days": floori(yiyecek() / eat_now) if eat_now > 0 else 99, "need_food": need_food, "winter_wood": winter_wood, "wood_req": Odun.odun_gerek(self, winter_wood),   # winter_wood: gereken yakacak, wood_req: bunun için daha yarılacak odun
		"spoil": spoil, "ok_food": yiyecek() >= need_food, "ok_wood": Odun.yeter(self, winter_wood),
		"store_need": store_need, "cap_short": store_need > scap() + mini(scap(), int(st.ta) + int(st.un))}

const MGR_F := {"denge": "Dengeli", "yiyecek": "Yiyecek", "yapi": "Yapı", "savunma": "Savunma"}

# köyün istediği iş dağılımı (oyuncunun seçtiği odağa göre)
func mgr_target() -> Dictionary:
	var A := adults().size()
	var f: String = mgr.f
	var t := {}
	for R in ROLES:
		t[R.k] = 0
	if A == 0:
		return t
	var fc := forecast()
	var cp := scap()
	# biraz boşta kalsın: inşaat yapar. Küçük kabilede (8 yetişkinden az) yalnız bekleyen inşaat varsa
	var pend := bld.any(acik_is)
	var L := {"n": A - maxi(1 if (pend or A >= 8) else 0, roundi(A * (0.3 if f == "yapi" else 0.15)))}
	var give := func(k: String, n: int) -> void:
		var m := mini(mini(n, slots(k) - int(t[k])), int(L.n))
		if m > 0:
			t[k] += m
			L.n -= m
	# su
	var wneed := water_need()
	# su ihtiyacın altındaysa her 12 yetişkine bir sucu daha (96 kişilik köyde yazın 15 sucu yetmedi, su haftalarca sıfırdı)
	var wn := ceili(A / 7.0) + (1 if st.wa < wneed * 2 else 0) + (ceili(A / 12.0) if st.wa < wneed else 0) + (1 if count("well") == 0 and A > 10 else 0)
	if st.wa > wcap() - 5:
		wn = maxi(0, wn - 1)
	give.call("water", maxi(1, wn))
	# küçük köyde oduncu baştan ayrılır: su ve yiyecek herkesi alınca köy ilk 70 günün çoğunu odunsuz geçiriyordu
	# (12 oyunda bakışların %71'inde depoda 10'dan az odun; bu kuralla %5). Taş da öyle: 60 gün boyunca 0–2 taş kalıyordu
	if A >= 4 and A < 16:
		if st.w < 25:
			give.call("wood", 2 if A >= 8 and st.s >= 6 else 1)
		if st.s < 8 and (A >= 7 or (A >= 5 and st.w >= 12)):
			give.call("stone", 1)
	if Odun.acil(self) and Odun.gerek(self):
		give.call("yar", 2)   # ocak sönmesin
	# zanaat: malzemesi hazır iş varsa bir usta ve bir dikişçi baştan ayrılır (en sona kalınca atölye günün yarısı boştu,
	# savaşçılar silahsız, köy giysisiz kalıyordu); yiyecek sıkışıksa ya da kabile küçükse beklerler
	if A >= 8 and fc.food_days >= gs(4):
		if (st.t * 2 < A or not Don.eksik(self).is_empty() or KuleOk.acil(self)) and craft_ready("tool") == "ok":
			give.call("tool", 1)
		if (Giy.eksik_giysi(self) or Giy.eksik_kislik(self) or Don.zirh_tamir(self) != null or Don.zirh_n(self) < fighters()) and craft_ready("tailor") == "ok":
			give.call("tailor", 1)
	# yiyecek
	var fn := ceili(A * (0.45 if f == "yiyecek" else 0.35))
	if fc.food_days < gs(5):
		fn += 2
	elif fc.food_days > 25 or Yig.bos(self, "f") <= 10:
		fn = maxi(1, fn - 2)
	# kış hazırlığı: yaz ve sonbaharda kışa yetmeyecekse yiyeceğe daha çok kişi
	if season() >= 1 and season() < 3 and not fc.ok_food:
		fn += 1 + ceili(A * (0.15 if season() == 2 else 0.08))
	var fn0: int = fn
	if A >= 12 and fc.food_days >= gs(4) and diff > 0:
		give.call("hunt", clampi(A / 15, 1, 4))   # köy hiç savaşçısız kalmasın (av da getirirler)
	if f == "savunma" and A >= 12:   # büyük akın hazırlığı kadar savaşçı (sinav.gd): kuleler dolar, kalanı avcı
		give.call("guard", count("tower"))
		give.call("hunt", maxi(0, ceili(vil.size() / 9.0) - int(t.guard) - int(t.hunt)))
	var fw := 0.0   # tarla ağırlığı: toprağı yorgun (verim <0,55) ve ekilmemiş tarla yarım, dinlenen hiç sayılmaz
	for b in bld:
		if b.k == "field" and b.done and not b.rest:
			fw += float(b.u) * (0.5 if (b.stage == "empty" and b.fert < 0.55) else 1.0)
	if season() < 3 and fw > 0.0:
		give.call("farm", mini(fn, ceili(fw)))
	fn = fn0 - int(t.farm) - int(t.hunt)
	if season() == 2 and A >= 7 and Yig.bos(self, "fi") > 0:
		give.call("gather", 1)   # sonbahar: fındık ve mantar kalmasın
	if fn > 0:
		give.call("fish", mini(fn, maxi(1, count("fish"))) if Bal.ortalama(self) >= Bal.AZ else fn)   # su yorulduysa yarısı başka işe
		fn = fn0 - int(t.farm) - int(t.hunt) - int(t.fish)
	if fn > 0:
		give.call("hunt", mini(fn, maxi(0, 2 + (2 if f == "savunma" else 0) + (1 if tore.has("avpayi") else 0) - int(t.hunt))))
		fn = fn0 - int(t.farm) - int(t.fish) - int(t.hunt)
	if fn > 0:
		give.call("gather", maxi(0, fn - int(t.gather)))
	# şifa
	var n_sick := vil.filter(func(v): return v.sick).size()
	if n_sick > 0:
		give.call("heal", ceili(n_sick / 3.0))
	elif season() != 3 and count("otcu") == 0 and st.ot < 5:
		give.call("heal", 1)   # hasta yokken şifacı ot toplar
	if season() != 3 and st.ot < Sifa.yer(self):
		give.call("ot", 1 + (1 if n_sick > 2 and st.ot < n_sick else 0))
	give.call("orman", count("forester") if st.w < cp - 10 else 0)
	if count("pen") > 0:
		give.call("herd", 1)
	for zk in Zin.Z:
		if Zin.gerek(self, zk):
			give.call(zk, (1 + (1 if zk == "derici" and st.hd > 12 else 0)) if zk != "ogut" and zk != "firin" else Zin.kac_kisi(self, zk, fc.eat_now))
	if Odun.gerek(self):
		give.call("yar", 1 + (1 if season() >= 2 and st.yk * 2 < Odun.hedef(self) else 0) - int(t.yar))
	# odun ve taş
	var wd_n := ceili(A * (0.2 if f == "yapi" else 0.13))
	if season() == 2 and not fc.ok_wood:
		wd_n += 1
	if season() == 3 and st.w * Odun.KAT + st.yk < 20:
		wd_n += 1   # kışın yakacak biterse köy üşür
	# depoda bol odun/taş varsa (Yapı odağı dışında) bir kişi yeter; ötekiler boşa çıkar, boştakiler
	# inşaat, su ve gereken kaynağı toplar (117 kişilik köy 6000 odunla açlıktan ölürken 24 kişi odun/taştaydı)
	if f != "yapi" and wood_ample():
		wd_n = 1
	var sn_n := maxi(1 if A >= 6 else 0, ceili(A * (0.15 if f == "yapi" else 0.08)))
	if f != "yapi" and stone_ample():
		sn_n = mini(sn_n, 1)
	if st.w < cp - 10:
		give.call("wood", maxi(1, wd_n) - int(t.wood))
	if Mad.var_mi(self):
		sn_n = maxi(sn_n, 1) + (1 if A >= 12 else 0)   # uzaktaki yatağa giden köyü taşsız bırakmasın
	if st.s < cp - 10 or Mad.var_mi(self):
		give.call("stone", sn_n)
	# savunma
	if f == "savunma" or hostile_active() or (raid_at >= 0 and raid_at - day <= 2):
		give.call("hunt", 2)
		give.call("guard", count("tower") - int(t.guard))
	# zanaat ve diğerleri
	var pop := vil.size()
	if craft_ready("tailor") == "ok":
		give.call("tailor", 1 - int(t.tailor))
	if (tool_tier > 0 and (st.get("t", 0) < A or tool_ready() == "ok")) or not Don.eksik(self).is_empty() or KuleOk.gerek(self):
		give.call("tool", 1 - int(t.tool))
	if st.get("p", 0) < pop / 2 and st.yk > 0 and not Odun.acil(self):
		give.call("potter", 1)
	give.call("herd", 1 - int(t.herd))
	give.call("shaman", 1)
	return t

## büyük köyde eksik tarla sayısı (yoksa 0): Cilalı Taş'tan sonra, 30 kişiden kalabalık köyde 2 + nüfus/3 tarla.
## Ölçümde 30 tarlada kalan köy 100 kişiyi geçince her birkaç yılda kıtlığa giriyordu, 2 + nüfus/3 kuran köy hiç girmedi.
## Yiyecek kışın sonuna dek yetiyorsa uyarı yok.
func field_short() -> int:
	var pop := vil.size()
	if age < 2 or pop < 30 or forecast().ok_food:
		return 0
	return maxi(0, 2 + pop / 3 - count("field"))

# depoda bol odun / taş: kış yakacağının iki katı (en az 400) / 300 taş (en pahalı yapı 120 taş)
func wood_ample() -> bool:
	return st.w >= maxi(maxi(400, prep_need("w")), ceili(vil.size() * 0.5 * DK * (1.0 - 0.08 * trad_lv("ocak")) * Ara.eksi(self, "kul")) * SDAYS * 2)

func stone_ample() -> bool:
	return st.s >= maxi(300, prep_need("s"))

## sırada çağ hazırlığı varsa onun bedeli (+%20): yönetici odun/taşı bunun altında bol saymaz
func prep_need(r: String) -> int:
	if age >= 4 and scen == "" and count("anit") == 0:   # taş anıtın malzemesi (300 taşta "bol" sayıp taşçıları çekiyordu)
		return ceili(BD.anit.cost[r] * 1.2)
	var a := prep_age()
	if a < 0 or prep_got(a) >= prep_cap(a) or day / (SDAYS * 4) + prep_got(a) >= KIS_SART[a]:
		return 0
	return ceili(prep_cost(a)[r] * 1.2)

func mgr_tick() -> void:
	var t := mgr_target()
	var ch := false
	# önce fazlalar bırakılır, sonra eksikler alınır (her adımda iş başına en çok 1 kişi: köy sarsılmaz)
	for R in ROLES:
		var k: String = R.k
		var cur := int(want.get(k, 0))
		if cur > int(t[k]):
			want[k] = cur - 1
			var pick = null
			for v in vil:
				if v.role == k and (pick == null or (pick.carry != null and v.carry == null)):
					pick = v
			if pick != null:
				pick.role = ""
				if pick.job != null and not ["carry", "sleep", "flee", "hide"].has(pick.job.type):
					release(pick)
					pick.job = null
					pick.path = []
			ch = true
	var bos := adults().filter(func(v): return v.role == "")
	var ya := bos.filter(func(v): return v.get("ol", false)).size()
	if not adults().any(func(v): return not v.get("ol", false)):
		ya = 0   # köyde genç kalmadı: yaşlılar her işe gider
	var ge := bos.size() - ya
	var takas := false
	for R in ROLES:
		var k: String = R.k
		var cur := int(want.get(k, 0))
		if HEAVY.has(k):
			var n := vil.filter(func(v): return v.role == k).size()
			if ge <= 0 and ya > 0 and not takas and n < int(t[k]) and yasli_takas(k):
				want[k] = maxi(cur, n + 1)
				takas = true
				ya -= 1
				ch = true
			elif cur < int(t[k]) and ge > 0:
				want[k] = cur + 1
				ge -= 1
				ch = true
		elif cur < int(t[k]) and ya + ge > 0:
			want[k] = cur + 1
			if ya > 0:
				ya -= 1
			else:
				ge -= 1
			ch = true
	if ch:
		assign_roles()
		jobs_changed.emit()

## boşta yaşlı varken ağır iş açıkta kalmasın: yaşlı, hafif işteki bir gencin yerine geçer, genç o ağır işe gider
func yasli_takas(agir: String) -> bool:
	var ya := vil.filter(func(v): return not v.child and v.role == "" and v.get("ol", false))
	var ge = null
	for v in vil:   # işinde en az ustalaşmış genç
		if not v.child and not v.get("ol", false) and v.role != "" and not HEAVY.has(v.role) and v.role != "shaman" and v.carry == null and (ge == null or lvl(v, SKILL[v.role]) < lvl(ge, SKILL[ge.role])):
			ge = v
	if ya.is_empty() or ge == null:
		return false
	var hafif: String = ge.role
	ya.sort_custom(func(a, b): return lvl(a, SKILL[hafif]) > lvl(b, SKILL[hafif]))
	ya[0].role = hafif
	ge.role = agir
	if ge.job != null and not ["carry", "sleep", "flee", "hide"].has(ge.job.type):
		release(ge)
		ge.job = null
		ge.path = []
	return true

func auto_tick() -> void:
	if auto.is_empty() or mgr.on:
		return
	var fc := forecast()
	var win: bool = auto.winter.on and season() == 2
	var ch := false
	for e in [["wood", "w"], ["stone", "s"], ["food", "f"], ["water", "wa"]]:
		var key: String = e[0]
		if not auto.has(key):
			continue
		var rule: Dictionary = auto[key]
		var extra := 0
		if win:
			extra = fc.wood_req if key == "wood" else (fc.need_food if key == "food" else 0)
		if not rule.on and extra == 0:
			continue
		var thr := maxi(rule.thr if rule.on else 0, extra)
		if not auto_add.has(key):
			auto_add[key] = []
		var stack: Array = auto_add[key]
		if (yiyecek() if key == "food" else int(st[e[1]])) < thr and free_count() > 0:
			var role := key
			if key == "food":
				role = "farm" if slots("farm") > want.get("farm", 0) and season() < 2 else ("fish" if slots("fish") > want.get("fish", 0) else "gather")
				if bos_uygun(role).is_empty():
					role = "gather"   # boşta yalnız yaşlı var: tarlaya gitmez, meyve toplar
			var n := vil.filter(func(v): return v.role == role).size()
			if n < slots(role) and not bos_uygun(role).is_empty():
				want[role] = maxi(int(want.get(role, 0)), n + 1)
				stack.append(role)
				ch = true
				toast.emit("Otomatik kural: bir köylü %s oldu." % role_def(role).name.to_lower(), false)
		elif st[e[1]] > thr * 2 + 20 and not stack.is_empty():
			var role: String = stack.pop_back()
			if want.get(role, 0) > 0:
				want[role] -= 1
				var pick = null
				for v in vil:
					if v.role == role and v.carry == null:
						pick = v
						break
				if pick == null:
					for v in vil:
						if v.role == role:
							pick = v
							break
				if pick != null:
					pick.role = ""
					if pick.job != null and not ["carry", "sleep", "flee", "hide"].has(pick.job.type):
						release(pick)
						pick.job = null
						pick.path = []
				ch = true
	if ch:
		assign_roles()
		jobs_changed.emit()



# ---------------- tempo: tehlikeler köyün durumuna göre ----------------
func raid_ready() -> bool:
	# ilk akın: oyuncu önce oyunu öğrensin. Serbest oyunda gün sınırı + köy gelişmiş olmalı
	# (Orta Taş Çağı ya da yeterli nüfus). Koşu ve günlük meydan okuma kısa: eski zamanlama.
	if scen in ["kosu", "gunluk"]:
		return day >= gs(25 if diff == 1 else 17)
	if diff == 1:
		return day >= gs(SDAYS * 8) and (age >= 1 or vil.size() >= 8)
	return day >= gs(SDAYS * 5) and (age >= 1 or vil.size() >= 6)

func struggling() -> bool:
	# köy zor durumdaysa yeni tehlikeler biraz bekler
	var pop := vil.size()
	if pop == 0:
		return false
	var sick := vil.filter(func(v): return v.sick).size()
	return yiyecek() < pop * 2 * GU or day - last_death <= gs(3) or sick * 3 >= pop or avg_hap() < 30

func strength() -> int:
	# kabaca savunma gücü: avcılar, köpekler, çitler
	return vil.filter(func(v): return v.role == "hunt").size() * 2 + dogs.size() + mini(6, count("fence") / 4)

func wolf_pack() -> int:
	var n := 2 + vil.size() / 12 + age + (1 if season() == 3 else 0)
	var mx := 5 + roundi(Zor.k(self)) if diff == 2 else (3 if diff == 0 else 4)   # 2. ölçüm: sürü çoğu köyde tavandaydı   # Zor'da en çok 6 (7 iken kurt ölümleri Normal'in 3 katıydı)
	if day < SDAYS * 4 and diff < 2:
		mx = 2   # ilk yıl küçük sürüler
	return clampi(n - (1 if diff == 0 else 0), 1, mx)   # Zor'daki +1 kaldırıldı (500 günde kurt ölümü 35, Normal'de 3)

func wolf_bites() -> int:
	return 3 if diff == 2 else 2   # Zor'da kurt üç ısırıktan sonra çekilir

func wolf_dmg() -> int:
	return [10, 16, 18][diff]

# ---------------- depolama ----------------
const STORE_R := ["w", "s", "f", "ta"]
## odun, taş ve yiyecek için yer: ocak 150, her depo +120, her ambar +405 (DK ile)
## yenebilecek her şey: yiyecek, tahıl ve un (zincir.gd)
func yiyecek() -> int:
	return Zin.yiyecek(self)

## hemen yenebilecek ya da verilebilecek: hazır yiyecek, kuru et, çiğ et (tahıl ve un değil)
func sofra() -> int:
	return int(st.f) + int(st.ke) + int(st.et)

func sofra_al(n: int) -> void:
	for r in ["f", "ke", "et"]:
		var a := mini(n, int(st[r]))
		st[r] -= a
		n -= a

## kart bedelleri: "f" sofranın tamamıdır (hazır yiyecek, kuru et, çiğ et), öteki mallar kendi stokudur
func eldeki(r: String) -> int:
	return sofra() if r == "f" else int(st.get(r, 0))

func mal_al(r: String, n: int) -> void:
	if r == "f":
		sofra_al(n)
	else:
		st[r] = maxi(0, int(st.get(r, 0)) - n)

func scap() -> int:
	var n := 100
	for b in bld:
		if b.k == "store" and b.done:
			n += 270 if b.lv >= 2 else 80
	return roundi(n * DK * Ara.arti(self, "raf"))   # gün uzadı, günlük tüketim de: depolar aynı sayıda günü taşısın

func raid_size() -> int:
	var n := 1 + vil.size() / 8 + (age + 1) / 2 + strength() / 8 + Zor.akin(self) - mini(2, allies()) - Ime.yardimci(self) - (1 if tore.has("baris") else 0)   # müttefikler yardıma gelir
	return clampi(n, 2, 13 if diff == 2 else 9)

func threat_word() -> String:
	if diff == 0:
		return "huzurlu"
	if struggling():
		return "köy zor durumda, tehlikeler seyrek"
	var n := raid_size()
	return "düşük" if n <= 3 else ("orta" if n <= 6 else "yüksek")


# ---------------- hedefler ----------------
func goal_prog(k: String) -> Array:
	var pop := vil.size()
	match k:
		"hut2": return [count("hut"), 2]
		"odunluk": return [count("odunluk"), 1]
		"field": return [count("field"), 1]
		"store": return [count("store"), 1]
		"well": return [count("well"), 1]
		"lodge": return [count("lodge"), 1]
		"pop8": return [pop, 8]
		"tech1": return [tech.size(), 1]
		"winter": return [mini(day, 20), 20]
		"pots": return [st.p, 10]
		"workshop": return [count("workshop"), 1]
		"cloth": return [mini(st.c + st.get("kc", 0), maxi(1, pop)), maxi(1, pop)]
		"tame": return [wild.filter(func(a): return a.pen != null).size(), 2]
		"raid": return [1 if first.has("raid") else 0, 1]
		"pop15": return [pop, 15]
		"totem": return [count("totem"), 1]
		"food300": return [yiyecek(), 300]
		"pop22": return [pop, 22]
		"copper": return [1 if age >= 3 else 0, 1]
		"years5": return [mini(day, SDAYS * 12), SDAYS * 12]
		"pop30": return [pop, 30]
		"bronze": return [1 if age >= 4 else 0, 1]
		"pop40": return [pop, 40]
		"tunc_silah": return [1 if tech.has("tunc_silah") else 0, 1]
	return [0, 1]

func goal_list() -> Array:
	return GOALS.filter(func(x): return x.age <= age and not (x.k == "raid" and diff == 0))

func next_goal():
	for x in goal_list():
		if not goals_done.has(x.k):
			return x
	return null

# ---------------- değişen hedefler ----------------
func qc_add(k: String) -> void:
	qc[k] = int(qc.get(k, 0)) + 1

func deaths() -> int:
	var n := 0
	for k in stats.get("dc", {}):
		n += int(stats.dc[k])
	return n

func quest_val(q: Dictionary) -> int:
	match str(q.t):
		"pop": return vil.size()
		"b": return count(q.b)
		"lv": return count_lv(q.b, 2)
		"st": return yiyecek() if q.r == "f" else int(st.get(q.r, 0))
		"c": return int(qc.get(q.c, 0)) if q.c != "raid" else int(stats.get("raids", 0))
		"cult": return int(cult)
		"tech": return tech.size()
		"spec": return specs.filter(func(sp): return sp.found).size()
	return 0

const QB := {"hut": "Kulübe", "field": "Tarla", "store": "Depo", "lodge": "Av kulübesi", "fish": "Balıkçı kulübesi", "pottery": "Çömlekevi",
	"rack": "Kurutma çardağı", "dokum": "Döküm ocağı", "tezgah": "Dokuma tezgâhı", "forester": "Ormancı kulübesi", "trap": "Kurt çukuru", "totem": "Totem", "pen": "Ağıl", "tower": "Gözetleme kulesi",
	"menhir": "Dikili taş", "well": "Kuyu", "grave": "Mezarlık", "shaman": "Şaman çadırı", "healer": "Şifacı kulübesi", "odunluk": "Odunluk", "otcu": "Otçu kulübesi", "ogut": "Öğütme taşı", "firin": "Fırın", "gergi": "Deri germe yeri"}

func _quest_pool() -> Array:
	var pop := vil.size()
	var big := 1 + age        # çağ ilerledikçe hedefler büyür
	var out := []
	if pop < cap() + 3:
		out.append({"t": "pop", "n": pop + 2 + age, "name": "Nüfusu %d kişiye çıkar"})
	for k in QB:
		var bd: Dictionary = BD[k]
		if bd.has("tech") and not tech.has(bd.tech):
			continue
		if k in ["totem", "menhir", "tower", "well", "grave", "shaman", "healer", "pen", "odunluk", "otcu", "ogut", "firin", "gergi", "dokum", "tezgah", "forester", "rack"] and count(k) >= 2 + age:
			continue
		if k == "field" and count(k) > 0:
			out.append({"t": "b", "b": k, "n": count(k) + 1 + big, "name": "Tarlaları %d kareye büyüt" % ((count(k) + 1 + big) * 4)})
			continue
		out.append({"t": "b", "b": k, "n": count(k) + 1, "name": QB[k] + " kur" + (" (%d. kez)" if count(k) > 0 else "")})
	if tech.has("yerlesik") and count("hut") > count_lv("hut", 2):
		out.append({"t": "lv", "b": "hut", "n": count_lv("hut", 2) + 1, "name": "Bir kulübeyi uzun eve yükselt"})
	if tech.has("ambar") and count("store") > count_lv("store", 2):
		out.append({"t": "lv", "b": "store", "n": count_lv("store", 2) + 1, "name": "Bir depoyu ambara yükselt"})
	var cp := scap()
	for r in ["f", "w", "s"]:
		var want_n := mini(cp - 10, 60 + 40 * big + (60 if r == "f" else 0))
		if (yiyecek() if r == "f" else int(st.get(r, 0))) < want_n - 20:
			out.append({"t": "st", "r": r, "n": want_n, "name": "%d %s biriktir" % [want_n, {"f": "yiyecek", "w": "odun", "s": "taş"}[r]]})
	if count("lodge") > 0:
		out.append({"t": "c", "c": "hunt", "n": int(qc.get("hunt", 0)) + 3 + age, "name": "%d av getir"})
	if count("fish") > 0:
		out.append({"t": "c", "c": "fish", "n": int(qc.get("fish", 0)) + roundi((6 + 2 * age) * SF), "name": "%d balık tut"})
	if count("field") > 0:
		out.append({"t": "c", "c": "harvest", "n": int(qc.get("harvest", 0)) + 3 + 2 * age, "name": "%d hasat kaldır"})
	if count("pen") > 0:
		out.append({"t": "c", "c": "tame", "n": int(qc.get("tame", 0)) + 2, "name": "%d hayvan evcilleştir"})
	if count("shaman") > 0:
		out.append({"t": "c", "c": "rit", "n": int(qc.get("rit", 0)) + 2, "name": "%d ritüel yap"})
	if tech.has("sanat") or count("totem") > 0:
		out.append({"t": "cult", "n": int(cult) + 30 * big, "name": "Kültürü %s çıkar" % sayi_e(int(cult) + 30 * big)})
	if TECH.any(func(x): return tech_avail(x)):
		out.append({"t": "tech", "n": tech.size() + 1, "name": "Yeni bir buluş öğren"})
	if specs.any(func(sp): return not sp.found):
		out.append({"t": "spec", "n": specs.filter(func(sp): return sp.found).size() + 1, "name": "Yeni bir özel yer keşfet"})
	if season() == 2 and diff > 0:
		out.append({"t": "nodeath", "b0": deaths(), "until": (day / (SDAYS * 4) + 1) * SDAYS * 4, "n": 1, "name": "Kışı kimse ölmeden geçir"})
	if raid_ready() and diff > 0:
		out.append({"t": "c", "c": "raid", "n": int(stats.get("raids", 0)) + 1, "name": "Bir akını püskürt"})
	return out

func _quest_key(q: Dictionary) -> String:
	return "%s:%s%s%s" % [q.t, q.get("b", ""), q.get("r", ""), q.get("c", "")]

## sabit hedefin değişen hedeflerdeki karşılığı: tamamlanmamış sabit hedefle aynı iş seçilmez (tek iş iki ödül vermesin)
const GOAL_Q := {"hut2": "b:hut", "odunluk": "b:odunluk", "field": "b:field", "store": "b:store", "well": "b:well", "lodge": "b:lodge",
	"pop8": "pop:", "pop15": "pop:", "pop22": "pop:", "pop30": "pop:", "pop40": "pop:", "tech1": "tech:",
	"workshop": "b:workshop", "tame": "c:tame", "raid": "c:raid", "totem": "b:totem", "food300": "st:f"}

func _goal_clash() -> Array:
	var out := []
	for x in goal_list():
		if not goals_done.has(x.k) and GOAL_Q.has(x.k):
			out.append(GOAL_Q[x.k])
	return out

func quest_fill() -> void:
	if scen in ["kosu", "gunluk"]:
		return
	var slots := 2 if next_goal() != null else 3
	while quests.size() < slots:
		var have := quests.map(func(q): return _quest_key(q))
		var clash := _goal_clash()
		var pool := _quest_pool().filter(func(q): return not have.has(_quest_key(q)) and quest_val(q) < q.n and not clash.has(_quest_key(q)))
		if pool.is_empty():
			return
		_quest_add(pool[randi() % pool.size()])

func _quest_add(q: Dictionary) -> void:
	if "%d" in q.name:
		q.name = q.name % q.n
	q.exp = day + gs(SDAYS * 4 * 2)
	q.kp = 1 + (1 if age >= 1 else 0) + (1 if q.t in ["nodeath", "lv", "spec"] else 0)
	quests.append(q)

func quest_prog(q: Dictionary) -> Array:
	if q.t == "nodeath":
		return [0 if deaths() > int(q.b0) else 1, 1] if day >= int(q.until) else [0, 1]
	var c := 4 if q.get("b", "") == "field" and str(q.name).begins_with("Tarlaları") else 1   # yazı kare sayar, liste 2×2 parça
	return [mini(quest_val(q), q.n) * c, q.n * c]

func check_quests() -> void:
	for q in quests.duplicate():
		if day >= int(q.get("exp", 1 << 30)) and q.t != "nodeath" and quest_val(q) < q.n:
			quests.erase(q)
			toast.emit("Süresi geçti: %s. Kabile yeni bir hedef seçti." % q.name, false)
			continue
		if q.t == "nodeath":
			if deaths() > int(q.b0):
				quests.erase(q)
				toast.emit("Hedef kaçtı: %s." % q.name, false)
				continue
			if day < int(q.until):
				continue
		elif quest_val(q) < q.n:
			continue
		quests.erase(q)
		qc_add("done")
		var r := randi() % 3
		var extra := ""
		if r == 0:
			add_mood(4, 3)
			extra = ", kabile sevinçli"
		elif r == 1:
			st.f += 10 + 5 * age
			extra = ", +%d yiyecek" % (10 + 5 * age)
		else:
			st.w += 10 + 5 * age
			extra = ", +%d odun" % (10 + 5 * age)
		gain_kp(int(q.kp), "hedef tamam · " + q.name + extra)
	quest_fill()

func check_goals() -> void:
	check_quests()
	for x in goal_list():
		if goals_done.has(x.k):
			continue
		var pr := goal_prog(x.k)
		if pr[0] >= pr[1]:
			goals_done.append(x.k)
			gain_kp(2, "hedef tamam · " + x.name)



# ---------------- bekçi ve gözetleme kulesi ----------------
func try_watch(v: Dictionary) -> bool:
	var taken := []
	for o in vil:
		if o != v and o.job != null and o.job.type == "watch":
			taken.append(o.job.b)
	var ts := bld.filter(func(b): return b.k == "tower" and b.done and not taken.has(b))
	ts.sort_custom(func(a, b): return d2(a.i, a.j, v.x, v.y) < d2(b.i, b.j, v.x, v.y))
	for b in ts:
		if go_to(v, b.i, b.j):
			v.job = {"type": "watch", "b": b, "ph": "go"}
			return true
	return false

func update_towers(dt: float) -> void:
	gear_t -= dt
	if gear_t <= 0.0:
		gear_t = 2.0
		Don.dagit(self)
	if not arrows.is_empty():
		for a in arrows:
			a.t -= dt
		arrows = arrows.filter(func(a): return a.t > 0)
	for v in vil:
		var j = v.job
		if j == null or j.type != "watch" or j.ph != "work":
			continue
		j.rt = j.get("rt", 0.0) - dt
		if j.rt > 0:
			continue
		j.rt = 1.6 / mult(v, "hunt")
		var tb: Dictionary = j.b
		var best = null
		var bd := 42.0 * (1.6 if faith == "kartal" else 1.0)
		for w in hostiles():
			if w.leave:
				continue
			var q := d2(w.x, w.y, tb.i + 0.5, tb.j + 0.5)
			if q < bd:
				bd = q
				best = w
		if int(tb.ok) <= 0 or (best == null and int(tb.ok) <= 5):   # ok bitti (ya da sakin zamanda azaldı): atölyeden alıp gelir
			j.rt = 1.0
			if KuleOk.yolda(self, tb) == 0 and KuleOk.dene(self, v, tb):
				continue
			if best != null:
				if warned.get("ok", -1) <= day:
					warned["ok"] = day + 1
					say("Kulede ok kalmadı! " + ("Alet ustası yeni ok yapsın." if count("workshop") > 0 else "Alet atölyesi kur, oklar orada yapılır."), true, tb.i + 0.5, tb.j + 0.5)
				v.job = null
				if not try_fight(v):
					v.job = j
			continue
		if best == null:
			j.rt = 0.5
			continue
		tb.ok = int(tb.ok) - 1
		stats.okat = int(stats.get("okat", 0)) + 1
		arrows.append({"a": Vector2(tb.i + 0.5, tb.j + 0.5), "b": Vector2(best.x, best.y), "t": 0.35, "h": 46.0, "k": "sl_ok%d" % (v.wl if v.wp == "yay" else 0)})
		xp_add(v, "hunt")
		Don.yipran(self, v, 0.3)   # kule okları dışarıdan gelir, yay az yorulur
		best.hp -= 1
		if best.hp <= 0:
			kill_foe(best, null)


# ---------------- seçimli olaylar ----------------
func mood_bonus() -> int:
	var n := 0
	for m in moods:
		n += int(m.n)
	return n

## days: 45 saniyelik gün (gs ile çevrilir); takvime bağlı süre için gun = true
func add_mood(n: int, days: int, gun := false) -> void:
	moods.append({"n": n, "until": day + (days if gun else gs(days))})

## Kendiliğinden gelen göçmenler (karttan bağımsız): 7–10 günde bir (ün arttıkça daha sık, en az 5), kış değilse,
## kulübelerde yer varsa, yiyecek gs(10) günden uzun yetiyorsa ve kışa hemen hemen yetiyorsa 1–3 kişi katılır. Koşul tutmazsa birkaç gün sonra yeniden denenir.
## iki doğum arası (gün, kesirli olabilir): 40 kişiye kadar 3 × 45 sn (Toprak Ana ve Kapalı ocak'ta 2), kalabalıkta her 10 kişi bir uzatır.
## Ölçümde salgın ve kıtlık azalınca köy 400. günde 136 kişiydi, 1000. günde 300'ü geçecekti
func dogum_ara() -> float:
	return ((2 if faith == "toprak" or tore.has("kapali") else 3) + maxi(0, vil.size() - 40) / 10 + Zor.dogum(self)) / GU

func migrant_day() -> void:
	if scen in ["kosu", "gunluk"] or day < gs(SDAYS * 4) or vil.is_empty() or tore.has("kapali"):
		return
	var nx := int(stats.get("mig_next", -1))
	if nx < 0:
		stats.mig_next = day + gs(6 + randi() % 6)
		return
	if day < nx:
		return
	var room := cap() - vil.size()
	var fc := forecast()
	if season() == 3 or room < 1 or yiyecek() < vil.size() * 6 or yiyecek() < fc.need_food * (0.7 if tore.has("acik") else 0.85) or fc.food_days < gs(10):
		stats.mig_next = day + gs(3)   # şimdi olmaz: birkaç gün sonra yeniden bakılır
		return
	var n := mini(room, 1 + randi() % (4 if tore.has("acik") else 3))   # kışa yeten yiyecek yılda bir birikir: gelen kafile 1–3 kişi
	var f := fire()
	var sick := randf() < (0.1 if count("healer") > 0 else 0.2) * (2.0 if tore.has("acik") else 1.0)
	var who := []
	for q in n:
		var v := Kisi.gelen(self, f.i + 0.5 + (randf() - 0.5) * 3, f.j + 1.5 + randf(), q > 0 and randf() < 0.35)
		vlog(v, "Ateşimizin dumanını görüp gelerek kabileye katıldı.")
		who.append(v.name)
		if q == 0 and sick:
			v.sick = 1
			v.sick_d = 0
	stats.imm = int(stats.get("imm", 0)) + n
	stats.mig_next = day + gs((maxi(10, 14 + randi() % 7 - mini(4, prestige() / 8)) - (5 if tore.has("acik") else 0)) * (1.0 + maxi(0, vil.size() - 60) / 60.0) * Zor.gocmen(self))   # gün 45 sn olunca 20–30 gün seyrek kaldı
	say("%s ateşimizin dumanını görüp geldi ve kabileye katıldı.%s" % [", ".join(who) if n > 1 else who[0], " Biri hasta!" if sick else ""], sick, f.i + 0.5, f.j + 1.5)
	jobs_changed.emit()

func prestige() -> int:
	var kinds := {}
	for b in bld:
		if b.done:
			kinds[b.k] = 1
	return int(avg_hap() / 10) + kinds.size() + age * 3 + count("totem") * 2 + count("anit") * 5

## şenlik sofrası: kişi başına bir buçuk günlük yemek
func senlik_bedel() -> int:
	return maxi(10, roundi(vil.size() * 2 * GU))

func roll_event() -> void:
	var pool := []
	var room := cap() - vil.size()
	var ch_imm := clampf((prestige() - 6) * 0.06, 0.05, 0.6)
	if room > -2 and randf() < ch_imm and not tore.has("kapali"):
		pool.append(["gocmen", 4])
	if sofra() >= 20:
		pool.append(["yabanci", 2])
	if sofra() >= 15 and season() >= 2:
		pool.append(["adak", 2])
	if vil.any(func(v): return v.sick):
		pool.append(["bitki", 3])
	if vil.any(func(v): return v.role == "hunt"):
		pool.append(["av", 2])
	if sofra() >= 20 and vil.any(func(v): return v.age >= 45):
		pool.append(["anlatici", 2])
	if diff > 0 and raid_at > day + 1 and raid_at - day <= gs(6) and sofra() >= 15 and st.h >= 5:
		pool.append(["elci", 3])
	if not rival_pair().is_empty():
		pool.append(["kavga", 3])
	if vil.size() >= 10 and day > gs(20) and not Sinav.acik(self):   # sonra salgın önceden duyurulan sınavla gelir
		pool.append(["salgin", 1])
	if season() == 1 and bld.filter(func(b): return b.k == "field" and b.stage == "growing").size() >= 2:
		pool.append(["cekirge", 2])
	_x_pool(pool)
	for tb in tribes:
		if not tb.met or tb.cd > 0:
			continue
		var ti := int(tb.id)
		if tb.rel >= 25:
			pool.append(["komsu_hediye", 2, ti])
		if tb.rel >= 45 and room > -2:
			pool.append(["komsu_evlilik", 2, ti])
		if tb.att == "tuccar" and tb.rel >= 0:
			pool.append(["komsu_takas", 3, ti])
		if tb.rel <= -20 and diff > 0 and sofra() >= 20 and st.h >= 5:
			pool.append(["komsu_tehdit", 3, ti])
		if tb.rel >= 30 and struggling():
			pool.append(["komsu_yardim", 4, ti])
	if pool.is_empty():
		return
	var tot := 0
	for e in pool:
		tot += e[1]
	var r := randi() % tot
	for e in pool:
		r -= e[1]
		if r < 0:
			event = make_event(e[0], e[2] if e.size() > 2 else -1)
			if e.size() > 2:
				tribe_by_id(e[2]).cd = gs(8)
			last_event = day
			return

func make_event(id: String, ti := -1) -> Dictionary:
	if id.begins_with("komsu"):
		return _tribe_event(id, ti)
	if id.begins_with("g_"):
		return _g_event(id, {})
	if id.begins_with("x_") or id.begins_with("h_"):
		return _x_event(id, {})
	if id == "reis":
		return _succ_event()
	match id:
		"salgin":
			var n := 2 + vil.size() / 8
			return {"id": id, "n": n, "t": "Salgın",
				"d": "Komşu topraklardan gelen bir öksürük ocağımıza ulaştı. %d köylü hastalandı ve yayılıyor." % n,
				"o": ["Hastaları ayrı çadıra al (yayılmaz, kabile üzülür)", "Şamana dua ettir (10 yiyecek)", "Bir şey yapma"]}
		"cekirge":
			return {"id": id, "t": "Çekirge sürüsü",
				"d": "Gökyüzü karardı: bir çekirge sürüsü tarlalara iniyor.",
				"o": ["Duman yakıp kovala (10 odun)", "Bekle, geçip gitsin"]}
		"senlik":
			var harvest: bool = season() == 2
			var cost := senlik_bedel()
			return {"id": id, "cost": cost, "t": "Hasat şenliği" if harvest else "Bahar şenliği",
				"d": ("Ürün toplandı, kış kapıda. " if harvest else "Kar eridi, sürüler döndü. ") + "Kabile ocağın başında dans etmek istiyor. Öğlene kadar iş durur; mutluluk, dostluk ve kültür gelir.",
				"o": ["Şenlik yap (%d yiyecek)" % cost, "Bu yıl yapma"]}
		"inanc":
			return {"id": id, "t": "Kabilenin yolu",
				"d": "Yaşlılar hangi ruhu izleyeceğimizi soruyor. Bu seçim kalıcıdır.",
				"o": ["%s: %s" % [FAITHS.ayi.n, FAITHS.ayi.d], "%s: %s" % [FAITHS.toprak.n, FAITHS.toprak.d], "%s: %s" % [FAITHS.kartal.n, FAITHS.kartal.d]]}
		"kavga":
			var pr := rival_pair()
			return {"id": id, "a": pr[0].id, "b": pr[1].id, "t": "Kavga",
				"d": "%s ile %s yine kavga etti. Köy ikiye bölünüyor; herkes bir tarafı tutuyor." % [pr[0].name, pr[1].name],
				"o": ["Barıştır: şölen ver (8 yiyecek)", "Yaşlılar konuşsun", "Karışma"]}
		"aile":
			return Bas.kart(self)
		"gocmen":
			var n := 2 + randi() % 3
			var food := 5 + randi() % 15
			var tight := vil.size() + n > cap()
			var lean: bool = not forecast().ok_food
			return {"id": id, "n": n, "food": food, "t": "Göçmen aile",
				"d": "%d kişilik bir aile ocağımıza geldi. Yanlarında %d yiyecek var.%s%s Aralarında hasta olabilir." % [n, food, " Kulübe yeri yetmez, sıkışık kalırlar." if tight else "", " Dikkat: yiyeceğimiz kışa yetmiyor." if lean else ""],
				"o": ["Kabul et", "Yiyecek ver, uğurla (10)", "Geri çevir"]}
		"yabanci":
			return {"id": id, "t": "Aç yabancılar", "d": "Kışı zor geçirmiş birkaç yabancı yiyecek istiyor. Karşılığında bildiklerini anlatacaklarını söylüyorlar.", "o": ["Yiyecek ver (20)", "Geri çevir"]}
		"adak":
			return {"id": id, "t": "Ruhlara adak", "d": "Yaşlılar, kış yaklaşırken ruhlara adak sunulmasını istiyor. Kabile bunu bekliyor.", "o": ["Adak sun (15 yiyecek)", "Sunma"]}
		"bitki":
			return {"id": id, "t": "Şifalı bitki", "d": "Bir toplayıcı uzak bir vadide şifalı bitkiler gördüğünü söylüyor. Gidip toplamak bir gün sürer.", "o": ["Toplayıcıyı gönder", "Boş ver"]}
		"av":
			return {"id": id, "t": "Büyük av", "d": "Avcılar uzakta büyük bir sürü gördü. Peşine düşmek bol et getirir ama tehlikelidir.", "o": ["Ava çıkın", "Riske girme"]}
		"anlatici":
			return {"id": id, "t": "Yaşlı anlatıcı", "d": "Kabilenin en yaşlısı, atalarının hikâyelerini anlatmak için bir şölen istiyor.", "o": ["Şölen ver (20 yiyecek)", "Şimdi değil"]}
		"elci":
			return {"id": id, "t": "Komşu kabilenin elçisi", "d": "Dumanını gördüğümüz kabileden bir elçi geldi. Hediye verirsek akını erteleyeceklerini söylüyor.", "o": ["Hediye ver (15 yiyecek, 5 deri)", "Reddet"]}
	return {}

func resolve_event(k: int) -> void:
	Ilk.secti(self, event, k)
	_resolve_event(k)
	for r in st:
		if st[r] < 0:
			st[r] = 0

func _resolve_event(k: int) -> void:
	var e = event
	event = null
	if e == null:
		return
	if e.id == "reis":
		_succ_resolve(e, k)
		return
	if e.id == "sefer_k":
		Sef.sec(self, e, k)
		return
	if e.id == "sefer_d":
		return
	if e.id == "s_kart":
		Saga.sec(self, e, k)
		return
	if str(e.id).begins_with("imece"):
		Ime.sec(self, e, k)
		return
	var short := false
	match e.id:
		"salgin":
			short = k == 1 and sofra() < 10
		"cekirge":
			short = k == 0 and st.w < 10
		"kavga":
			short = k == 0 and sofra() < 8
		"senlik":
			short = k == 0 and sofra() < int(e.get("cost", 0))
		"yabanci":
			short = k == 0 and sofra() < 20
		"adak":
			short = k == 0 and sofra() < 15
		"elci":
			short = k == 0 and (sofra() < 15 or st.h < 5)
		"komsu_ilk":
			short = k == 0 and sofra() < 10
		"komsu_evlilik":
			short = k == 0 and sofra() < 10
		"komsu_takas":
			short = (k == 0 and sofra() < 30) or (k == 1 and st.h < 6)
		"komsu_tehdit":
			short = k == 0 and (sofra() < 20 or st.h < 5)
		"komsu_hediye":
			short = k == 0 and st.w < 8
	if short:
		toast.emit("Bunun için yeterli malımız yok; hiçbir şey yapılamadı.", true)
		k = 1 if e.id == "komsu_ilk" else e.o.size() - 1   # ilk karşılaşmada gözdağı değil, uzak durulur
	var f := fire()
	if e.id.begins_with("komsu"):
		_tribe_resolve(e, k)
		return
	if e.id == "sinav":
		Sinav.coz(self, e, k)
		return
	if e.id.begins_with("g_"):
		_g_resolve(e, k)
		return
	if e.id.begins_with("x_") or e.id.begins_with("h_"):
		_x_resolve(e, k)
		return
	match e.id:
		"salgin":
			var n: int = int(e.n) + (2 if k == 2 else 0) - (1 if k == 1 and count("shaman") > 0 else 0)
			if k == 1:
				sofra_al(10)
				cult += 2.0
			var pool2 := vil.filter(func(v): return not v.sick)
			pool2.shuffle()
			for q in mini(n, pool2.size()):
				pool2[q].sick = 1
				pool2[q].sick_d = 0
				vlog(pool2[q], "Salgında hastalandı.")
			if k == 0:
				buffs.sifa = day + gs(4)
				add_mood(-3, 3)
			toast.emit("Salgın: %d köylü hasta.%s" % [n, " Hastalar ayrı tutuluyor." if k == 0 else ""], true)
		"cekirge":
			var kf := 0.8 if k == 0 else 0.4
			if k == 0:
				st.w -= 10
			for b in bld:
				if b.k == "field" and b.stage == "growing":
					b.g *= kf
			if k == 1:
				for o in res:
					if o.k == "bush":
						o.amt = o.amt / 2
			toast.emit("Çekirgeler %s." % ("dumandan kaçtı; zarar az" if k == 0 else "tarlaları ve çalıları yiyip gitti"), k == 1)
		"senlik":
			if k == 0:
				sofra_al(int(e.cost))
				fest_day = day
				for fv in vil:
					fv.str = maxf(0.0, float(fv.get("str", 0.0)) - 30.0)
					think(fv, "senlik", 6, 4, "Şenlikte dans etti")
				_dream_check("senlik")
				add_mood(8, 8)
				cult += 10.0 + (5.0 if spec_found("ochre") else 0.0)
				gain_kp(1, e.t.to_lower())
				for n in vil.size() * 2:
					var a: Dictionary = vil[randi() % vil.size()]
					var b: Dictionary = vil[randi() % vil.size()]
					rel_add(a, b, 4)
				for v in vil:
					release(v)
					v.job = null
					vlog(v, "%snde dans etti." % e.t)
				stats.fest = stats.get("fest", 0) + 1
				toast.emit("%s başladı! Öğlene kadar herkes ocağın başında." % e.t, false)
			else:
				add_mood(-3, 4)
				toast.emit("Şenlik yapılmadı. Kabile biraz küskün.", false)
		"inanc":
			faith = ["ayi", "toprak", "kartal"][clampi(k, 0, 2)]
			cult += 5.0
			toast.emit("Kabile %s yolunu seçti: %s." % [FAITHS[faith].n, FAITHS[faith].d], false)
		"kavga":
			var a = vil_by_id(int(e.a))
			var b = vil_by_id(int(e.b))
			if a == null or b == null:
				return
			if k == 0:
				sofra_al(8)
				rel_set(a, b, 10)
				vlog(a, "%s ile şölende barıştı." % b.name)
				vlog(b, "%s ile şölende barıştı." % a.name)
				add_mood(3, 3)
				toast.emit("Şölende %s ile %s barıştı." % [a.name, b.name], false)
			elif k == 1:
				if randf() < 0.6:
					rel_set(a, b, -10)
					toast.emit("Yaşlılar araya girdi; %s ile %s artık selamlaşıyor." % [a.name, b.name], false)
				else:
					toast.emit("Yaşlıların sözü dinlenmedi. Küslük sürüyor.", false)
			else:
				if randf() < 0.5:
					for x in [a, b]:
						x.hp = maxi(10, x.hp - 20)
					rel_add(a, b, -15)
					vlog(a, "%s ile yumruk yumruğa kavga etti." % b.name)
					vlog(b, "%s ile yumruk yumruğa kavga etti." % a.name)
					say("%s ile %s kavga edip birbirini yaraladı!" % [a.name, b.name], true, a.x, a.y)
				add_mood(-2, 3)
		"aile":
			Bas.coz(self, e, k)
		"gocmen":
			if k == 0:
				var sick := randf() < (0.15 if count("healer") > 0 else 0.3)
				for n in e.n:
					var v := Kisi.gelen(self, f.i + 0.5 + (randf() - 0.5) * 3, f.j + 1.5 + randf(), n >= 2)
					vlog(v, "Kabileye göçmen olarak katıldı.")
					if n == 0 and sick:
						v.sick = 1
						v.sick_d = 0
				st.f += e.food
				stats.imm = stats.get("imm", 0) + e.n
				say("%d göçmen kabileye katıldı.%s" % [e.n, " Biri hasta!" if sick else ""], sick, f.i + 0.5, f.j + 1.5)
				jobs_changed.emit()
			elif k == 1 and sofra() >= 10:
				sofra_al(10)
				add_mood(4, 4)
				toast.emit("Aileye yiyecek verip uğurladık. Kabile bundan gurur duydu.", false)
			else:
				add_mood(-2, 3)
				toast.emit("Aileyi geri çevirdik." if k != 1 else "Verecek yiyeceğimiz yoktu, aile eli boş gitti.", false)
		"yabanci":
			if k == 0:
				sofra_al(20)
				gain_kp(2, "yabancılar bildiklerini anlattı")
			else:
				add_mood(-4, 3)
				toast.emit("Yabancılar söylenerek gitti. Kabile huzursuz.", false)
		"adak":
			if k == 0:
				sofra_al(15)
				add_mood(8, 5)
				toast.emit("Adak sunuldu. Kabile umutlu.", false)
			else:
				add_mood(-5, 4)
				toast.emit("Adak sunulmadı. Yaşlılar kızgın.", true)
		"bitki":
			if k == 0:
				var n := 0
				for v in vil:
					if v.sick:
						v.sick = 0
						v.sick_d = 0
						n += 1
				toast.emit("Şifalı bitkiler %d hastayı iyileştirdi." % n, false)
		"av":
			if k == 0:
				st.f += 35
				st.hd += 4
				st.b += 4
				var hs := vil.filter(func(v): return v.role == "hunt")
				if not hs.is_empty() and randf() < 0.3:
					var h: Dictionary = hs[randi() % hs.size()]
					h.hp = maxi(10, h.hp - 45)
					say("Büyük av: 35 et, 4 ham deri, 4 kemik. %s yaralandı!" % h.name, true, h.x, h.y)
				else:
					toast.emit("Büyük av başarılı: 35 et, 4 ham deri, 4 kemik.", false)
		"anlatici":
			if k == 0:
				sofra_al(20)
				add_mood(4, 4)
				gain_kp(3, "atalarımızın hikâyeleri")
		"elci":
			if k == 0:
				sofra_al(15)
				st.h -= 5
				raid_at += gs(10)
				toast.emit("Hediye kabul edildi. Akın en az %d gün ertelendi." % gs(10), false)
			else:
				raid_at = maxi(day + gs(2), raid_at - gs(3))
				toast.emit("Elçi öfkeyle gitti. Akın yakında!", true)


# ---------------- tüccar ----------------
func trader_walk(at: Dictionary, out: bool) -> void:
	# kafile 9–14 kare öteden yürüyerek gelir, giderken aynı biçimde uzaklaşır
	trw = null
	var ti := int(at.x)
	var tj := int(at.y)
	for r in [14, 11, 9]:
		for q in 5:
			var a: float = (day * 7 + q * 5) % 24 * 0.2618
			var i := ti + roundi(cos(a) * r)
			var j := tj + roundi(sin(a) * r)
			if not inb(i, j) or not walk(i, j):
				continue
			var p = astar(ti, tj, i, j, 0, false, false) if out else astar(i, j, ti, tj, 0, false, false)
			if p == null or p.is_empty() or p.size() > r * 2 + 8:
				continue
			var s := Vector2(at.x, at.y) if out else Vector2(i + 0.5, j + 0.5)
			trw = {"x": s.x, "y": s.y, "path": p, "face": 1, "an": 0.0, "tr": [s], "d": 0.0, "out": out, "k": 1.0 if out else 0.0, "at": Vector2(at.x, at.y)}
			return

func update_trw(dt: float) -> void:
	if trw == null:
		return
	if trw.out and trw.k > 0.0:
		trw.k -= dt / 1.4   # önce tezgâh toplanır
		return
	if trw.path.is_empty():
		trw.k += dt / 1.4   # varınca tezgâh kurulur
		if trw.k >= 1.0:
			trw = null
		return
	var o := Vector2(trw.x, trw.y)
	step_path(trw, dt, 1.7)
	var n := Vector2(trw.x, trw.y)
	trw.d += o.distance_to(n)
	if n.distance_to(trw.tr[-1]) > 0.12:
		trw.tr.append(n)
	if trw.path.is_empty() and trw.out:
		trw = null

func trw_at(back: float) -> Vector2:
	# öncünün izinde 'back' kare geride kalan nokta
	var p := Vector2(trw.x, trw.y)
	for q in range(trw.tr.size() - 1, -1, -1):
		var t: Vector2 = trw.tr[q]
		var l := p.distance_to(t)
		if l >= back:
			return p.lerp(t, back / l) if l > 0.0 else p
		back -= l
		p = t
	return p

func trader_hit(w: Vector2) -> bool:
	# w: ekran düzleminde dünya noktası (Game.iso)
	if trader == null:
		return false
	if trw != null and not trw.out and (iso(trw.x, trw.y) - Vector2(0, 14)).distance_to(w) < 30:
		return true
	return (iso(trader.x, trader.y) - Vector2(0, 16)).distance_to(w) < 34

func trader_spot():
	# ocağın 3–15 kare çevresinde boş kare; dolu köyde ocaktan yürünerek en yakın boş kare
	var f := fire()
	# önce tezgâh ve yük atı rahat sığsın diye çevresi de açık bir yer aranır
	for r in range(4, 12):
		for a in 24:
			var i: int = f.i + roundi(cos(a * 0.2618) * r)
			var j: int = f.j + roundi(sin(a * 0.2618) * r)
			var bos := true
			for dj in range(-1, 2):
				for di in range(-1, 2):
					if bos and (not inb(i + di, j + dj) or not walk(i + di, j + dj) or bld_at[(j + dj) * N + i + di] != null or res_at[(j + dj) * N + i + di] != null):
						bos = false
			if bos:
				return Vector2i(i, j)
	for r in range(3, 16):
		for a in 24:
			var i: int = f.i + roundi(cos(a * 0.2618) * r)
			var j: int = f.j + roundi(sin(a * 0.2618) * r)
			if walk(i, j) and bld_at[j * N + i] == null and res_at[j * N + i] == null:
				return Vector2i(i, j)
	var seen_t := {}
	var q: Array = []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		q.append(Vector2i(f.i, f.j) + d)
	var h := 0
	while h < q.size() and h < 4000:
		var c: Vector2i = q[h]
		h += 1
		if seen_t.has(c) or not walk(c.x, c.y):
			continue
		seen_t[c] = 1
		if bld_at[c.y * N + c.x] == null and res_at[c.y * N + c.x] == null:
			return c
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			q.append(c + d)
	return null

func spawn_trader() -> void:
	var sp = trader_spot()
	if sp == null:
		trader_next = day + gs(3)
		stats.tr_miss = int(stats.get("tr_miss", 0)) + 1
		if int(stats.tr_miss) == 3:
			var ff := fire()
			say("Tüccar ocağın yakınında duracak yer bulamadı: ocağın çevresinde bir kare boş bırak.", true, ff.i + 0.5, ff.j + 0.5)
		return
	stats.tr_miss = 0
	var pool := OFFERS.duplicate()
	if age < 3:
		pool = pool.filter(func(o): return o[2] != "sn")
	pool = pool.filter(func(o): return (o[2] != "ot" or tech.has("otlar")) and (o[0] != "li" or tech.has("dokuma")) and ((o[0] != "kc" and o[0] != "yu" and o[2] != "yu") or tech.has("kislik")))
	pool.shuffle()
	var offs := []
	if age >= 3 and (not tech.has("tunc") or st.get("sn", 0) < 4):
		for o in pool:
			if o[2] == "sn":
				offs.append(o)
				break
	if age >= 2 and (not tech.has("bakir") or st.get("cu", 0) < 4):
		for o in pool:
			if o[2] == "cu":
				offs.append(o)
				break
	if season() >= 2 and not forecast().ok_food:
		# kıtlık yolu (yalnız sonbahar ve kış; baharda kış tahmini hep eksik çıkar): fazla mal yiyeceğe döner
		offs.append(["h", 10, "f", 25] if st.h >= st.w / 3 else ["w", 30, "f", 20])
	for o in pool:
		if offs.size() >= 4:
			break
		if not offs.has(o):
			offs.append(o)
	var list := []
	for o in offs:
		list.append({"give": o[0], "gn": o[1], "get": o[2], "gt": o[3], "left": 3 if tech.has("muhur") else 2})
	# tohum: her kafilede bir, Orta Taş'tan sonra iki çeşit; elde az olan öne gelir
	var ts := EKIN.keys()
	var ky := {}
	for e in ts:
		ky[e] = seeds(e) + randf() * 6.0
	ts.sort_custom(func(a, b): return ky[a] < ky[b])
	var bed := [["w", 18], ["h", 5], ["f", 15], ["s", 10], ["b", 6]].filter(func(o): return st.get(o[0], 0) >= o[1])
	if bed.is_empty():
		bed = [["w", 18]]
	ts = ts.filter(func(e): return int(EKIN[e].get("ag", 0)) <= age)
	if age >= 3 and seeds("pamuk") < 4:   # pamuk uzak diyarın malı: elde yoksa hep getirir
		ts.erase("pamuk")
		ts.push_front("pamuk")
	for e in ts.slice(0, 1 if age < 1 else 2):
		var o: Array = bed.pick_random()
		list.append({"give": o[0], "gn": o[1], "get": "to_" + e, "gt": 5 if EKIN[e].has("yb") else 4, "left": 3})
	trader = {"x": sp.x + 0.5, "y": sp.y + 0.5, "until": day + 2, "offers": list}
	trader_walk(trader, false)
	say("Bir tüccar kafilesi geldi! 2 gün kalacak; ona dokunup takas yap.", false, trader.x, trader.y)

func can_trade(o: Dictionary) -> bool:
	return o.left > 0 and eldeki(o.give) >= o.gn

func trade(k: int) -> bool:
	if trader == null or k >= trader.offers.size():
		return false
	var o: Dictionary = trader.offers[k]
	if not can_trade(o):
		return false
	mal_al(o.give, o.gn)
	if o.get == "kp":
		kp += o.gt
	elif o.get.begins_with("to_"):
		add_seed(o.get.substr(3), o.gt)
	else:
		st[o.get] = st.get(o.get, 0) + o.gt
	o.left -= 1
	stats.trades = stats.get("trades", 0) + 1
	toast.emit("Takas: %d %s verdik, %d %s aldık." % [o.gn, RESN[o.give], o.gt, RESN[o.get]], false)
	return true


# ---------------- senaryolar, zafer, başarımlar ----------------
func setup_scen(k: String) -> void:
	scen = k
	match k:
		"vadi":
			diff = 0
		"kuzey":
			st.w = 15
			st.f = 20
		"mamut":
			var rf := func() -> float: return randf()
			for n in 4:
				spawn_group("mammoth", 3, rf)
				spawn_group("rhino", 2, rf)
			spawn_group("boar", 3, rf)
		"surgun":
			diff = maxi(diff, 1)
			for b in bld.duplicate():
				if b.k == "hut":
					remove_bld(b)
			while vil.size() > 3:
				vil.pop_back()
			st.w = 35
			raid_at = gs(10)
		"gunluk":
			diff = 1
			daily_g = seed % DAILY.size()
		"kosu":
			diff = 1
	want = {"wood": 1, "stone": 0, "gather": 1, "water": 1, "farm": 0, "hunt": 0, "fish": 0, "potter": 0, "tool": 0, "tailor": 0, "heal": 0, "herd": 0, "guard": 0}
	assign_roles()

func scen_goal() -> Array:
	match scen:
		"vadi": return [vil.size(), 30]
		"kuzey": return [mini(day, KUZEY_GUN) if vil.size() >= 8 else 0, KUZEY_GUN]
		"mamut": return [stats.get("big", 0), 12]
		"surgun": return [stats.get("raids", 0), 3]
		"kosu": return [age, 2]
		"gunluk":
			var dg: Array = DAILY[daily_g]
			var nv := 0
			match dg[0]:
				"pop": nv = vil.size()
				"age": nv = age
				"food": nv = yiyecek()
				"big": nv = stats.get("big", 0)
				"huts": nv = count("hut")
				"tech": nv = tech.size()
			return [mini(nv, dg[1]), dg[1]]
	return [1 if count("anit") > 0 or (cult >= CULT_WIN and age >= 4) or int(stats.get("uwin", 0)) == 1 else 0, 1]

func goal_text() -> String:
	if scen == "gunluk":
		return "%s (%d gün içinde)" % [DAILY[daily_g][2], time_limit()]
	return SCEN[scen].d.split("Hedef: ")[-1]

const KUZEY_GUN := 40    # iki yıl
const KOSU_GUN := 20     # bir yıl (30 dakika)
func time_limit() -> int:
	return KOSU_GUN if scen in ["kosu", "gunluk"] else 0

func legacy_gain() -> int:
	if scen != "kosu":
		return 0
	if won:
		return 10 + maxi(0, KOSU_GUN - day)
	return age * 3 + mini(6, goals_done.size())

func apply_perks(ks: Array) -> void:
	for k in ks:
		match k:
			"erzak":
				st.f += 40
				st.w += 30
			"kalabalik":
				var f := fire()
				for n in 2:
					add_vil(f.i + 0.5 + randf() * 1.5 - 0.75, f.j + 1.5 + randf())
			"bilge":
				kp += 4
			"usta":
				tech["kemik"] = 1
				tool_tier = maxi(tool_tier, 1)
				tq = maxf(tq, 1.0)
				st.t += 4
	assign_roles()

static func daily_seed_for(key: String) -> int:
	return absi(hash("ilk-ocak-" + key)) % 2147483000 + 1

func check_win() -> void:
	if won or over:
		return
	if lost:
		return
	var pr := scen_goal()
	if pr[0] >= pr[1]:
		won = true
		toast.emit("Kazandın! %s tamamlandı." % SCEN[scen].name, false)
		Oyku.yaz(self, "zafer", "Kabilenin mirası tamamlandı." if scen == "" else "%s kazanıldı." % SCEN[scen].name)
		if scen == "":
			epic_start()
	elif time_limit() > 0 and day >= time_limit():
		lost = true
		toast.emit("Süre doldu: %s bitti." % SCEN[scen].name, true)

func ach_ok(k: String, meta: Dictionary) -> bool:
	match k:
		"kis1": return goals_done.has("winter")
		"akin": return stats.get("raids", 0) >= 1
		"akin5": return stats.get("raids", 0) >= 5
		"mamut": return first.has("h_mammoth")
		"ayi": return first.has("bear")
		"nufus": return vil.size() >= 30
		"bakir": return age >= 3
		"tunc": return age >= 4
		"buyuk": return int(great.get("n", 0)) >= 5
		"sinav": return int(sinav.tam) >= 5
		"soy": return chiefs.size() >= 7
		"ilham": return int(stats.get("insp", 0)) >= 25
		"hayal": return int(stats.get("dreams", 0)) >= 25
		"tore4": return tore.size() >= 4
		"istek": return int(istek.n) >= 20
		"arayis": return int(arayis.n) >= 10
		"tapinak": return Ime.tap_ev(self) >= 4
		"yavru": return imece.koy.any(func(q): return int(q.sv) >= 3)
		"kervan": return int(imece.kn) >= 10
		"anit": return count("anit") > 0
		"hikaye": return int(stats.get("saga", 0)) >= 1
		"hikaye4": return int(stats.get("saga", 0)) >= 4
		"tuccar": return stats.get("trades", 0) >= 10
		"gocmen": return stats.get("imm", 0) >= 10
		"zor": return diff == 2 and day >= SDAYS * 8
		"kayipsiz": return day >= 40 and stats.get("deaths", 0) == 0
		"hedef": return goals_done.size() >= GOALS.size() - (1 if diff == 0 else 0)
		"senaryo": return meta.get("won", []).any(func(x): return x != "")
		"hepsi": return SCEN.keys().all(func(x): return x == "" or SCEN[x].get("mode", false) or meta.get("won", []).has(x))
		"zirh": return Don.zirh_n(self) >= 3
		"uzunev": return count_lv("hut", 2) >= 3
		"kosu": return meta.get("won", []).has("kosu")
		"gunluk": return not meta.get("daily", {}).is_empty()
	return false


# ---------------- komşu kabileler ----------------
# Yalnız büyük haritada (gv 2) dört köşede yaşarlar; avlanmazlar, haritaya dokunmazlar.
# Kartlarla gelirler: tanışma, hediye, evlilik, takas, haraç, yardım. Akınlar en düşman komşudan çıkar.
const TRIBE_NAMES := ["Kartal Kayası", "Kızıl Irmak", "Boz Kurt", "Ak Geyik", "Yıldız Tepe", "Kara Orman", "Tuz Gölü", "Sisli Vadi"]
const TATT := {
	"baris": {"n": "barışçıl", "r0": 20, "d": "Avcı-toplayıcı, yabancılara güler yüzlü."},
	"tuccar": {"n": "tüccar", "r0": 5, "d": "Uzak yollarla takas yapıyor; bakır ve deri taşıyorlar."},
	"savas": {"n": "savaşçı", "r0": -15, "d": "Mızrakları keskin; zayıf komşuları yağmalıyorlar."},
}
const TRIBE_COL := ["c0392b", "2e86c1", "8e44ad", "d4ac0d"]

func gen_tribes(r: Callable) -> void:
	var atts := ["baris", "tuccar", "savas", ["baris", "tuccar", "savas"][int(r.call() * 100000.0) % 3]]
	for q in range(atts.size() - 1, 0, -1):
		var s := int(r.call() * 100000.0) % (q + 1)
		var t = atts[q]
		atts[q] = atts[s]
		atts[s] = t
	var names := TRIBE_NAMES.duplicate()
	for q in range(names.size() - 1, 0, -1):
		var s := int(r.call() * 100000.0) % (q + 1)
		var t = names[q]
		names[q] = names[s]
		names[s] = t
	var corners := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	for c in 4:
		var cx: int = corners[c].x
		var cy: int = corners[c].y
		var best = null
		for k in 1500:
			# önce köşeye yakın ara, bulamazsan alanı genişlet (göl ya da tepe dolu köşeler)
			var sp := 9 + k / 50
			var dx := 14 + int(r.call() * 100000.0) % sp
			var dy := 14 + int(r.call() * 100000.0) % sp
			var i: int = dx if cx == 0 else N - 1 - dx
			var j: int = dy if cy == 0 else N - 1 - dy
			if _tribe_ok(i, j):
				best = Vector2i(i, j)
				break
		if best == null:
			continue
		_clear_tribe_area(best.x, best.y)
		var at: String = atts[c]
		tribes.append({"id": c, "n": names[c], "i": best.x, "j": best.y, "pop": 8 + int(r.call() * 100000.0) % 7,
			"att": at, "rel": int(TATT[at].r0), "found": false, "met": false, "cd": 0, "gd": -99, "ad": -99, "col": TRIBE_COL[c]})

## komşu köyün çevresindeki ağaç ve kayaları siler. Yüklemede de aynısı yapılmalı:
## kayıttaki kaynak miktarları bu kısalmış listeye göre sıralı yazılır.
func _clear_tribe_area(ti: int, tj: int) -> void:
	for dj in range(-3, 4):
		for di in range(-3, 4):
			var q: int = (tj + dj) * N + ti + di
			if inb(ti + di, tj + dj) and res_at[q] != null:
				var o = res_at[q]
				res.erase(o)
				if res_k.has(o.k):
					res_k[o.k].erase(o)
				res_at[q] = null

func _tribe_ok(i: int, j: int) -> bool:
	for dj in range(-2, 3):
		for di in range(-2, 3):
			var a := i + di
			var b := j + dj
			if not inb(a, b):
				return false
			var t := T(a, b)
			if t.t == "w" or t.get("hl", false) or spec_at.has(b * N + a):
				return false
	return true

func tribe_near(i: int, j: int, r := 3) -> bool:
	for tb in tribes:
		if absi(int(tb.i) - i) <= r and absi(int(tb.j) - j) <= r:
			return true
	return false

func tribe_by_id(id: int):
	for tb in tribes:
		if int(tb.id) == id:
			return tb
	return null

func tribe_rel_word(rel: int) -> String:
	if rel >= 45:
		return "Dost"
	if rel >= 10:
		return "Barışçıl"
	if rel >= -20:
		return "Gergin"
	return "Düşman"

func tribe_rel(tb: Dictionary, n: int) -> void:
	tb.rel = clampi(int(tb.rel) + n, -100, 100)

func tribe_day() -> void:
	for tb in tribes:
		if tb.cd > 0:
			tb.cd -= 1
		if tb.pop < 40 and randf() < gp(0.12):
			tb.pop += 1
		# ilişki zamanla kabilenin huyuna döner
		var r0 := int(TATT[tb.att].r0)
		if tb.get("al", false):
			r0 = maxi(r0, 70)   # müttefik ilişkisi yüksek kalır
		r0 += 20 if tore.has("baris") else (-10 if tore.has("savas") else 0)
		if day % gs(3) == 0 and tb.rel != r0:
			tb.rel += 1 if tb.rel < r0 else -1
		if not tb.found and seen.size() == N * N and seen[int(tb.j) * N + int(tb.i)] != 0:
			tb.found = true
			stats.tribes = stats.get("tribes", 0) + 1
			cult += 3.0
			toast.emit("Yeni bir kabile bulundu: %s (%s yönde)." % [tb.n, dir_word(tb.i + 0.5, tb.j + 0.5)], false)
		late_tribe_day(tb)
		if tb.found and not tb.met and event == null and day - int(stats.get("met_day", -9)) >= gs(3):
			# tanışma kartları en çok gs(3) günde bir (harita birden açılınca dört kart art arda gelmesin)
			tb.met = true
			tb.cd = gs(4)
			stats.met_day = day
			event = make_event("komsu_ilk", int(tb.id))
			last_event = day

func tribe_str() -> int:
	# kabaca savaş gücümüz
	var fighters := vil.filter(func(v): return v.role == "hunt" or v.role == "guard").size()
	var p := fighters * 2 + dogs.size() + age * 2
	for v in vil:
		if Don.savasci(v):
			p += (1 if v.ar or v.sh else 0) + (1 if v.wp != "" and v.wl >= 1 else 0)
	return p

func tribe_power(tb: Dictionary) -> int:
	return int(tb.pop) + (5 if tb.att == "savas" else 0) + age * 2

func tribe_gift(tb: Dictionary) -> String:
	if day - int(tb.gd) < gs(5):
		return "Son hediyenin üstünden %d gün geçmeli." % gs(5)
	if sofra() < 20:
		return "20 yiyecek gerek."
	sofra_al(20)
	tb.gd = day
	tribe_rel(tb, 12)
	toast.emit("%s kabilesine hediye gönderildi. İlişki: %s." % [tb.n, tribe_rel_word(tb.rel)], false)
	return ""

func tribe_peace(tb: Dictionary) -> String:
	if tb.rel >= -20:
		return "Zaten savaşta değiliz."
	if sofra() < 30 or st.h < 10:
		return "30 yiyecek ve 10 deri gerek."
	sofra_al(30)
	st.h -= 10
	tribe_rel(tb, 30)
	add_mood(3, 3)
	toast.emit("%s ile barış yapıldı." % tb.n, false)
	return ""

func tribe_attack(tb: Dictionary) -> String:
	if tore.has("baris"):
		return "Barış töresi komşulara saldırmayı yasaklıyor."
	var fs := vil.filter(func(v): return v.role == "hunt" or v.role == "guard")
	if fs.size() < 3:
		return "En az 3 avcı ya da bekçi gerek."
	if day - int(tb.ad) < gs(10):
		return "Savaşçılar daha dinleniyor (%d gün)." % (gs(10) - (day - int(tb.ad)))
	tb.ad = day
	var me := tribe_str()
	var them := tribe_power(tb)
	var won := randf() < float(me) / float(me + them)
	tribe_rel(tb, -40)
	if won:
		var lf: int = 15 + int(tb.pop) * 2
		var lh := 4 + randi() % 4
		st.f += lf
		st.h += lh
		var cu := 0
		if tb.att == "tuccar":
			cu = 1 + randi() % 2
			st.cu = st.get("cu", 0) + cu
		tb.pop = maxi(4, int(tb.pop) - 3 - randi() % 3)
		cult += 5.0
		add_mood(4, 4)
		stats.twin = stats.get("twin", 0) + 1
		toast.emit("%s yağmalandı! %d yiyecek, %d deri%s getirildi." % [tb.n, lf, lh, (", %d bakır" % cu) if cu > 0 else ""], false)
	else:
		fs.shuffle()
		var n := 1 + (1 if randf() < 0.4 else 0)
		var names := []
		for q in mini(n, fs.size()):
			names.append(fs[q].name)
			kill_vil(fs[q], "savaşta öldü")
		add_mood(-4, 4)
		toast.emit("%s savaşçıları bizi püskürttü. %s öldü." % [tb.n, ", ".join(names)], true)
	# saldırılan kabile öç almak ister
	if diff > 0 and raid_at >= 0:
		raid_at = mini(raid_at, day + gs(4 + randi() % 4))
	jobs_changed.emit()
	return ""

# ---------------- geç oyun: pazar, ticaret yolu, ittifak, birlik ----------------
const ALLY_REL := 60

func allies() -> int:
	return tribes.filter(func(tb): return tb.get("al", false)).size()

func tribe_route_why(tb: Dictionary) -> String:
	if not tech.has("ticaret"):
		return "Ticaret yolları buluşu gerek (Bakır Çağı)."
	if tb.get("tr", false):
		return "Ticaret yolu zaten açık."
	if not bld.any(func(b): return b.k == "market" and b.done):
		return "Önce bir pazar yeri kur."
	if tb.rel < 10:
		return "İlişki en az Barışçıl (10) olmalı."
	if st.w < 40 or st.s < 30:
		return "40 odun ve 30 taş gerek."
	return ""

func tribe_route(tb: Dictionary) -> String:
	var why := tribe_route_why(tb)
	if why != "":
		return why
	st.w -= 40
	st.s -= 30
	tb.tr = true
	tb.cv = day + gs(2)
	tribe_rel(tb, 5)
	cult += 5.0
	toast.emit("%s ile ticaret yolu açıldı. Kervanlar birkaç günde bir pazar yerine gelecek." % tb.n, false)
	return ""

func tribe_ally_why(tb: Dictionary) -> String:
	if not tech.has("ticaret"):
		return "Ticaret yolları buluşu gerek (Bakır Çağı)."
	if tb.get("al", false):
		return "Zaten müttefikiz."
	if tb.rel < ALLY_REL:
		return "İlişki en az %d olmalı (şimdi %d). Hediye gönder." % [ALLY_REL, tb.rel]
	if sofra() < 40 or st.h < 10 or st.get("cu", 0) < 2:
		return "40 yiyecek, 10 deri ve 2 bakır cevheri gerek."
	return ""

func tribe_ally(tb: Dictionary) -> String:
	var why := tribe_ally_why(tb)
	if why != "":
		return why
	sofra_al(40)
	st.h -= 10
	st.cu -= 2
	tb.al = true
	tribe_rel(tb, 10)
	cult += 20.0
	add_mood(4, 4)
	toast.emit("%s ile ittifak kuruldu! Bize akın etmezler, öteki akınlar da küçülür." % tb.n, false)
	check_union()
	return ""

# ---------------- destan: zaferden sonra ----------------
## Serbest oyunda zafer gelince oyun sürüyordu ama yapacak yeni iş yoktu. Destan: uzun vadeli büyük işler,
## her biri şan verir; şan arttıkça kabilenin unvanı yükselir. Koşu/günlük/senaryolarda yok.
const EPIC := [
	{"k": "zafer3", "n": "Üç zafer: taş anıt, kültür ve birlik", "s": 3},
	{"k": "pop150", "n": "120 kişilik kabile", "s": 2},
	{"k": "pop250", "n": "180 kişilik kabile", "s": 3},
	{"k": "cult50", "n": "50 000 kültür", "s": 2},
	{"k": "reis10", "n": "10 reislik soy", "s": 2},
	{"k": "yil100", "n": "Ellinci yıl", "s": 2},
	{"k": "usta10", "n": "10 unvanlı usta", "s": 2},
	{"k": "tas12", "n": "12 dikili taş", "s": 1},
	{"k": "birlik", "n": "Bütün komşular müttefik", "s": 2},
	{"k": "bolluk", "n": "Bolluk: 3000 yiyecek, odun ve taş", "s": 1},
	{"k": "tok", "n": "Üç yıl kimse açlıktan ölmesin", "s": 2},
	{"k": "tapinak", "n": "Ata tapınağının dört aşaması", "s": 3},
	{"k": "yavru", "n": "Üç yavru köy", "s": 2},
	{"k": "akin10", "n": "Destan boyunca 10 akın püskürt", "s": 2},
]
const EPIC_T := [[0, "Ocak halkı"], [3, "Ünlü kabile"], [7, "Büyük kabile"], [12, "Efsane halkı"], [18, "Ulu soy"], [24, "Destanların halkı"]]

func epic_on() -> bool:
	return epic.get("on", false)

func epic_start() -> void:
	if epic_on() or scen != "":
		return
	epic = {"on": true, "done": [], "san": 0, "r0": int(stats.get("raids", 0)),
		"ac": int(stats.get("dc", {}).get("aclik", 0)), "ac_day": day, "d0": day}
	toast.emit("Destan başladı: %d büyük iş kabileni bekliyor (Kabile › Durum)." % EPIC.size(), false)

func epic_title() -> String:
	var t: String = EPIC_T[0][1]
	for e in EPIC_T:
		if int(epic.get("san", 0)) >= int(e[0]):
			t = e[1]
	return t

func epic_max() -> int:
	var n := 0
	for e in EPIC:
		n += int(e.s)
	return n

func epic_prog(k: String) -> Array:
	match k:
		"zafer3": return [(1 if count("anit") > 0 else 0) + (1 if int(stats.get("cwin", 0)) == 1 or (cult >= CULT_WIN and age >= 4) else 0) + (1 if int(stats.get("uwin", 0)) == 1 else 0), 3]
		"pop150": return [vil.size(), 120]   # adı eski kayıtlar için aynı
		"pop250": return [vil.size(), 180]
		"cult50": return [int(cult), 50000]
		"reis10": return [chiefs.size(), 10]
		"yil100": return [day / (SDAYS * 4) + 1, 50]   # yıl iki kat uzadı
		"usta10": return [vil.filter(func(v): return str(v.get("ti", "")) != "").size(), 10]
		"tas12": return [count("menhir"), 12]
		"birlik": return union_prog()
		"bolluk": return [mini(yiyecek(), mini(int(st.w), int(st.s))), 3000]
		"tok": return [mini(60, day - int(epic.get("ac_day", day))), 60]
		"tapinak": return [Ime.tap_ev(self), 4]
		"yavru": return [imece.koy.size(), 3]
		"akin10": return [int(stats.get("raids", 0)) - int(epic.get("r0", 0)), 10]
	return [0, 1]

## en yakın bitecek destan işi (yoksa boş)
func epic_next() -> Dictionary:
	var best := {}
	var bf := -1.0
	for e in EPIC:
		if epic.get("done", []).has(e.k):
			continue
		var p := epic_prog(e.k)
		var f := float(p[0]) / float(maxi(1, p[1]))
		if f > bf:
			bf = f
			best = e
	return best

func epic_check() -> void:
	if not epic_on():
		if won and scen == "" and not over:
			epic_start()   # eski kayıt: zafer var, destan yok
		return
	var ac := int(stats.get("dc", {}).get("aclik", 0))
	if ac > int(epic.get("ac", 0)):
		epic.ac = ac
		epic.ac_day = day
	for e in EPIC:
		if epic.done.has(e.k):
			continue
		var p := epic_prog(e.k)
		if p[0] >= p[1]:
			var t0 := epic_title()
			epic.done.append(e.k)
			epic.san = int(epic.san) + int(e.s)
			cult += 200.0 * int(e.s)
			add_mood(6, 5)
			toast.emit("Destan: %s! +%d şan." % [e.n, e.s], false)
			Oyku.yaz(self, "zafer", "Destan: %s." % e.n)
			if epic_title() != t0:
				toast.emit("Kabile artık \"%s\" diye anılıyor." % epic_title(), false)
			return   # bir seferde bir iş: bildirimler üst üste binmesin

## birlik zaferi: Tunç Çağı'nda bulunan bütün komşular (en az 3) müttefik
func union_prog() -> Array:
	var met := tribes.filter(func(tb): return tb.found)
	return [allies(), maxi(3, met.size())]

## birlik zaferine kalan gün (-1: henüz hepsi müttefik değil)
func birlik_kalan() -> int:
	return maxi(0, BIRLIK_GUN - (day - int(stats.birlik0))) if stats.has("birlik0") else -1

## son on günün hızıyla kültür zaferine kalan gün (-1: hız belli değil ya da artmıyor)
func kultur_kalan() -> int:
	var c: Array = stats.get("cgun", [])
	if c.size() < 4:
		return -1
	var hiz := (float(c[-1]) - float(c[0])) / (c.size() - 1)
	return ceili((CULT_WIN - cult) / hiz) if hiz > 0.05 and cult < CULT_WIN else -1

func check_union() -> void:
	if scen != "" or int(stats.get("uwin", 0)) == 1 or age < 4:
		return
	var u := union_prog()
	if u[0] < u[1]:
		if stats.has("birlik0"):
			stats.erase("birlik0")
			toast.emit("Birlik bozuldu: bir komşu artık müttefik değil.", true)
		return
	if not stats.has("birlik0"):
		stats.birlik0 = day
		toast.emit("Bütün komşular müttefik! Birlik bir yıl (%d gün) bozulmazsa Birlik zaferi." % BIRLIK_GUN, false)
	if birlik_kalan() <= 0:
		stats.uwin = 1
		cult += 100.0
		toast.emit("Kabileler birliği kuruldu! Bütün komşular ocağımızın çevresinde birleşti. Birlik zaferi.", false)

func late_tribe_day(tb: Dictionary) -> void:
	if tb.get("al", false) and tb.rel < 30:
		tb.al = false
		toast.emit("%s ile ittifak bozuldu." % tb.n, true)
	if tb.get("tr", false) and tb.rel < 0:
		tb.tr = false
		toast.emit("%s ticaret yolunu kapadı." % tb.n, true)
	if tb.get("tr", false) and day >= int(tb.get("cv", 0)):
		_caravan(tb)
	# müttefik ara sıra armağan gönderir
	if tb.get("al", false) and (day + int(tb.id) * 3) % gs(10) == 0:
		st.f += 15
		cult += 2.0
		toast.emit("Müttefik %s armağan gönderdi: 15 yiyecek." % tb.n, false)
	if tb.get("al", false):
		check_union()

func _caravan(tb: Dictionary) -> void:
	var mk = null
	for b in bld:
		if b.k == "market" and b.done:
			mk = b
			break
	if mk == null:
		tb.cv = day + gs(3)
		return
	# karşılığında en bol olanı veririz (odun, taş ya da yiyecek; 60'tan fazlaysa)
	var pay := ""
	var best := 60
	for r in ["w", "s", "f"]:
		if int(st[r]) > best:
			best = int(st[r])
			pay = r
	if pay == "":
		tb.cv = day + gs(2)
		toast.emit("%s kervanı geldi ama verecek fazla malımız yok (60'tan çok odun, taş ya da yiyecek gerek)." % tb.n, false)
		return
	st[pay] -= 20
	var got := []
	match String(tb.att):
		"tuccar":
			var k := "cu" if age < 3 or int(st.get("cu", 0)) <= int(st.get("sn", 0)) else "sn"
			st[k] = int(st.get(k, 0)) + 1
			got.append("1 %s" % ("bakır" if k == "cu" else "kalay"))
			st.h += 3
			got.append("3 deri")
		"baris":
			st.h += 5
			st.f += 15
			got.append("5 deri")
			got.append("15 yiyecek")
		_:
			st.t += 2
			st.b += 4
			got.append("2 alet")
			got.append("4 kemik")
	cult += 3.0
	tribe_rel(tb, 2)
	stats.caravans = int(stats.get("caravans", 0)) + 1
	tb.cv = day + gs(5 if tech.has("muhur") else 7)
	toast.emit("%s kervanı geldi: 20 %s karşılığında %s." % [tb.n, {"w": "odun", "s": "taş", "f": "yiyecek"}[pay], ", ".join(got)], false)
	# görsel: kervan kabileden pazara yürür
	var kr := Ime.kapi(self, mk.i, mk.j, int(tb.i), int(tb.j))
	var p = astar(int(tb.i), int(tb.j), kr.x, kr.y, 0, false, false) if kr.x >= 0 else null
	if p != null and p.size() < 400 and caravans.size() < 4:
		caravans.append({"x": float(tb.i) + 0.5, "y": float(tb.j) + 0.5, "path": p, "face": 1, "an": 0.0, "wait": 0.0, "col": tb.col})

func update_caravans(dt: float) -> void:
	update_trw(dt)
	for c in caravans.duplicate():
		if c.wait > 0.0:
			c.wait -= dt
			if c.wait <= 0.0:
				caravans.erase(c)
			continue
		if step_path(c, dt, 2.4):
			c.wait = 8.0
			if c.has("kid"):
				Ime.kerv_don(self, int(c.kid))

func raid_tribe():
	# akını en düşman komşu yapar; hepsi dostsa akın yok
	var w = null
	for tb in tribes:
		if w == null or tb.rel < w.rel:
			w = tb
	return w

func _tribe_event(id: String, ti: int) -> Dictionary:
	var tb = tribe_by_id(ti)
	if tb == null:
		return {}
	var nm: String = tb.n
	var e := {"id": id, "tb": ti}
	match id:
		"komsu_ilk":
			e.t = nm + " kabilesi"
			e.d = "%s yönde %d kişilik bir kabile yaşıyor: %s. Gözcülerimize göre %s bir kabile. %s" % [buyuk(dir_word(tb.i + 0.5, tb.j + 0.5)), tb.pop, nm, TATT[tb.att].n, TATT[tb.att].d]
			e.o = ["Hediye götür (10 yiyecek)", "Uzak dur", "Gözdağı ver"]
		"komsu_hediye":
			e.t = nm + " hediye yolladı"
			e.d = "%s kabilesinden gelenler kuru et ve post getirdi. Karşılık verirsek dostluk pekişir." % nm
			e.o = ["Karşılık ver (8 odun)", "Teşekkür et"]
		"komsu_evlilik":
			e.t = "Evlilik isteği"
			e.d = "%s kabilesinden bir genç, bizim ocağımıza gelin ya da damat olmak istiyor. Düğün için şölen gerekir." % nm
			e.o = ["Kabul et (10 yiyecek)", "Geri çevir"]
		"komsu_takas":
			e.t = nm + " tüccarları"
			e.d = "%s kabilesinin tüccarları yük hayvanlarıyla geldi. Bakır cevheri ve taş getirmişler." % nm
			e.o = ["30 yiyecek ver, 2 bakır%s al" % (" ve 2 kalay" if age >= 3 else " cevheri"), "6 deri ver, 25 taş al", "Takas yapma"]
		"komsu_tehdit":
			e.t = nm + " haraç istiyor"
			e.d = "%s savaşçıları sınırda göründü. 20 yiyecek ve 5 deri istiyorlar; vermezsek köyü yağmalayacaklarını söylüyorlar." % nm
			e.o = ["Haracı öde", "Reddet"]
		"komsu_yardim":
			e.t = nm + " yardıma geldi"
			e.d = "%s kabilesi zor günler geçirdiğimizi duymuş. Sırtlarında yiyecek ve su getirdiler." % nm
			e.o = ["Minnetle kabul et"]
	return e

func _tribe_resolve(e: Dictionary, k: int) -> void:
	var tb = tribe_by_id(int(e.get("tb", -1)))
	if tb == null:
		return
	var nm: String = tb.n
	match e.id:
		"komsu_ilk":
			if k == 0:
				sofra_al(10)
				tribe_rel(tb, 15)
				toast.emit("%s hediyemizi kabul etti. İlişki: %s." % [nm, tribe_rel_word(tb.rel)], false)
			elif k == 2:
				tribe_rel(tb, -20)
				add_mood(2, 3)
				toast.emit("%s bizden çekiniyor, ama bunu unutmayacaklar." % nm, true)
			else:
				toast.emit("%s ile aramıza mesafe koyduk." % nm, false)
		"komsu_hediye":
			st.f += 15
			st.h += 3
			if k == 0:
				st.w = maxi(0, st.w - 8)
				tribe_rel(tb, 8)
			toast.emit("%s hediyesi: 15 yiyecek, 3 deri." % nm, false)
		"komsu_evlilik":
			if k == 0:
				sofra_al(10)
				var f := fire()
				var v := add_vil(f.i + 0.5 + (randf() - 0.5) * 2, f.j + 1.5 + randf())
				vlog(v, "%s kabilesinden evlenip geldi." % nm)
				tribe_rel(tb, 10)
				add_mood(4, 3)
				say("Düğün! %s kabilesinden %s aramıza katıldı." % [nm, v.name], false, v.x, v.y)
				jobs_changed.emit()
			else:
				tribe_rel(tb, -8)
				toast.emit("%s kırıldı." % nm, false)
		"komsu_takas":
			if k == 0:
				sofra_al(30)
				st.cu = st.get("cu", 0) + 2
				tribe_rel(tb, 3)
				if age >= 3:
					st.sn = st.get("sn", 0) + 2
					toast.emit("2 bakır cevheri ve 2 kalay alındı.", false)
				else:
					toast.emit("2 bakır cevheri alındı.", false)
			elif k == 1:
				st.h -= 6
				st.s += 25
				tribe_rel(tb, 3)
				toast.emit("25 taş alındı.", false)
		"komsu_tehdit":
			if k == 0:
				sofra_al(20)
				st.h -= 5
				tribe_rel(tb, 12)
				if raid_at >= 0:
					raid_at += gs(6)
				toast.emit("Haraç ödendi. %s bir süre rahat bırakacak." % nm, false)
			else:
				tribe_rel(tb, -5)
				if diff > 0:
					raid_at = day + gs(3 + randi() % 3) if raid_at < 0 else mini(raid_at, day + gs(3 + randi() % 3))
				toast.emit("%s öfkelendi. Akın yakında!" % nm, true)
		"komsu_yardim":
			st.f += 25
			st.wa = maxi(int(st.wa), mini(wcap(), int(st.wa) + 15))
			tribe_rel(tb, 5)
			add_mood(3, 3)
			toast.emit("%s yardımı: 25 yiyecek ve su." % nm, false)


# ---------------- yeni kartlar (x_) ve kısa hikâyeler (h_) ----------------
# Kartın "pay" alanı her seçeneğin bedelidir; yetmezse son seçenek uygulanır.
# Hikâyeler birkaç gün sonra devam eder: story sırasına {id, at, d} eklenir.

func _story_add(id: String, days: int, d := {}) -> void:
	story.append({"id": id, "at": day + gs(days), "d": d})

func _story_pop() -> bool:
	for sq in story.duplicate():
		if day >= int(sq.at):
			story.erase(sq)
			var e := _x_event(sq.id, sq.get("d", {}))
			if not e.is_empty():
				event = e
				return true
	return false

func _rand_adult():
	var a := adults()
	return a[randi() % a.size()] if not a.is_empty() else null

func _unfound_spec():
	var f := fire()
	var best = null
	var bd := 1e18
	for sp in specs:
		if not sp.found:
			var dd := d2(sp.i, sp.j, f.i, f.j)
			if dd < bd:
				bd = dd
				best = sp
	return best

func _x_pool(pool: Array) -> void:
	var s := season()
	var A := adults().size()
	var kids := vil.size() - A
	pool.append(["x_yildiz", 1])
	if s <= 1 and vil.any(func(v): return v.role == "gather"):
		pool.append(["x_bal", 2])
	if dogs.size() < 4 and vil.any(func(v): return v.role == "hunt"):
		pool.append(["x_yavru", 2])
	if day > gs(15):
		pool.append(["x_mezar", 1])
	if _unfound_spec() != null and day > gs(8):
		pool.append(["x_ruya", 2])
	if vil.size() >= 6 and cap() - vil.size() >= 2 and s != 3:
		pool.append(["x_ikiz", 1])
	if s != 3 and vil.any(func(v): return v.role == "fish"):
		pool.append(["x_balik", 2])
	if sofra() >= 40 and vil.size() >= 6 and adults().size() >= 2:
		pool.append(["x_hirsiz", 2])
	if s == 3 and sofra() >= 15:
		pool.append(["x_masal", 3])
	if st.h >= 6 and day > gs(10):
		pool.append(["x_usta", 2])
	# hikâyeler: her biri oyunda bir kez başlar
	var done: Array = stats.get("story", [])
	if day > gs(10) and not done.has("h_yarali"):
		pool.append(["h_yarali", 2])
	if vil.any(func(v): return v.role == "hunt") and not done.has("h_geyik"):
		pool.append(["h_geyik", 2])
	if count("field") >= 1 and not done.has("h_tohum"):
		pool.append(["h_tohum", 2])
	if kids >= 1 and s != 3 and not done.has("h_cocuk"):
		pool.append(["h_cocuk", 2])

func _x_event(id: String, d: Dictionary) -> Dictionary:
	var e := {"id": id, "d": d}
	match id:
		"x_yildiz":
			e.t = "Kayan yıldız"
			e.d_ = ""
			e.txt = "Gece gökyüzünü uzun bir ışık yardı. Çocuklar korktu, yaşlılar bunun bir işaret olduğunu söylüyor."
			e.o = ["Şaman yorumlasın", "Dilek tutun ve uyuyun"]
		"x_bal":
			e.t = "Yaban arısı kovanı"
			e.txt = "Toplayıcılar yaşlı bir meşenin kovuğunda bal dolu bir kovan buldu. Arılar kızgın."
			e.o = ["Dumanla kovanı al", "Arılara dokunma"]
		"x_yavru":
			e.t = "Kurt yavrusu"
			e.txt = "Avcılar annesini kaybetmiş bir kurt yavrusu buldu. Beslenirse köpek gibi bize bağlanabilir."
			e.o = ["Yavruyu besle (5 yiyecek)", "Ormana bırak"]
			e.pay = [{"f": 5}, {}]
		"x_mezar":
			e.t = "Eski bir mezar"
			e.txt = "Taş toplayanlar toprağın altında çok eski bir mezar buldu. İçinde çakmaktaşı bıçaklar ve bir boncuk dizisi var."
			e.o = ["Eşyaları al", "Saygıyla kapat"]
		"x_ruya":
			var v = _rand_adult()
			var sp = _unfound_spec()
			e.t = "Rüya"
			e.txt = "%s rüyasında %s yönde gizli bir yer gördüğünü anlatıyor. Kimi güldü, kimi inandı." % [v.name if v != null else "Bir köylü", dir_word(sp.i + 0.5, sp.j + 0.5) if sp != null else "uzak bir"]
			e.o = ["Rüyaya inan, iz sür", "Rüyadır, geçer"]
		"x_ikiz":
			e.t = "İkizler doğdu"
			e.txt = "Ocağımızda ikiz bebekler doğdu! Yaşlılar bunun bereket getireceğine inanıyor."
			e.o = ["Şölen ver (10 yiyecek)", "Sade bir kutlama"]
			e.pay = [{"f": 10}, {}]
		"x_balik":
			e.t = "Balık sürüsü"
			e.txt = "Balıkçılar suyun kaynadığını gördü: büyük bir balık sürüsü kıyıya yaklaşıyor."
			e.o = ["Herkes ağa! (bugün başka iş yok)", "Balıkçılar yetsin"]
		"x_hirsiz":
			var pr := adults()
			pr.shuffle()
			if pr.size() < 2:
				return {}
			e.t = "Kayıp yiyecek"
			e.a = pr[0].id
			e.b = pr[1].id
			e.txt = "Depodan yiyecek eksilmiş. %s, gece %s depo yanında gördüğünü söylüyor." % [pr[0].name, ek(pr[1].name, "i")]
			e.o = ["Yaşlılar sorgulasın", "Üstüne gitme"]
		"x_masal":
			e.t = "Kış masalı"
			e.txt = "Kar dışarıda uğulduyor. Kabile ateşin başında toplandı; yaşlılar eski avları anlatmak istiyor."
			e.o = ["Gece boyu masal (10 yiyecek)", "Erken yatın"]
			e.pay = [{"f": 10}, {}]
		"x_usta":
			e.t = "Gezgin usta"
			e.txt = "Uzaklardan gelen bir taş ustası, deri karşılığında yeni bir yontma yolu öğretmeyi öneriyor."
			e.o = ["Öğret (6 deri)", "Geri çevir"]
			e.pay = [{"h": 6}, {}]
		# ---- hikâyeler ----
		"h_yarali":
			e.t = "Yaralı yabancı"
			e.txt = "Oduncular ormanda bacağı kırık bir yabancı buldu. Konuşamayacak kadar bitkin."
			e.o = ["Bakımını üstlen (10 yiyecek)", "Yoluna gitsin"]
			e.pay = [{"f": 10}, {}]
		"h_yarali2":
			var tb = null
			for t in tribes:
				if t.found and (tb == null or t.rel < tb.rel):
					tb = t
			e.t = "Yabancı iyileşti"
			e.tb = int(tb.id) if tb != null else -1
			e.txt = "Baktığımız yabancı ayağa kalktı. Adının Tamar olduğunu, %s anlatıyor. Kalmak da istiyor, gitmek de." % (("%s kabilesinden geldiğini" % tb.n) if tb != null else "uzak bir kabileden geldiğini")
			e.o = ["Aramıza katılsın", "Halkına dönsün, selam götürsün"]
		"h_geyik":
			e.t = "Ak geyik"
			e.txt = "Avcılar bembeyaz bir geyik gördü. Şaman onun ormanın ruhu olduğunu söylüyor; avcılar ise etine bakıyor."
			e.o = ["Avlayın", "Bağışlayın"]
		"h_geyik_iyi":
			e.t = "Ak geyiğin armağanı"
			e.txt = "Bağışladığımız ak geyik yeniden göründü. Avcılar peşinden gidince bilinmeyen bir yere ulaştı."
			e.o = ["Şükret"]
		"h_geyik_kotu":
			e.t = "Ormanın öfkesi"
			e.txt = "Ak geyiği avladığımızdan beri köyde huzursuzluk var. Birkaç kişi ateşlendi; şaman bunun ruhların öfkesi olduğunu söylüyor."
			e.o = ["Şaman arınma yapsın (10 yiyecek)", "Geçer"]
			e.pay = [{"f": 10}, {}]
		"h_tohum":
			e.t = "Yabancı tohumlar"
			e.txt = "Bir gezgin, güneyden getirdiği iri taneli tohumları yiyecek karşılığında vermek istiyor."
			e.o = ["Al (10 yiyecek)", "Bizim tohum yeter"]
			e.pay = [{"f": 10}, {}]
		"h_tohum2":
			e.t = "Yeni tohumlar filizlendi"
			e.txt = "Gezginin tohumları tarlalarda gür filizler verdi. Çiftçiler bu tohumu saklamak istiyor."
			e.o = ["Tohumu sakla"]
		"h_cocuk":
			var ch := vil.filter(func(v): return v.child)
			if ch.is_empty():
				return {}
			var c: Dictionary = ch[randi() % ch.size()]
			e.t = "Kayıp çocuk"
			e.cn = c.name
			e.txt = "%s akşam olduğu hâlde dönmedi. Son olarak dere kenarında oynarken görülmüş." % c.name
			e.o = ["Arama ekibi çıkar", "Sabahı bekle"]
		"h_cocuk2":
			e.t = "Çocuk döndü"
			e.txt = "%s ertesi gün çıkageldi: üstü başı çamur, elinde parlak, kara bir taş. Bir mağarada saklanmış." % str(d.get("cn", "Kayıp çocuk"))
			e.o = ["Sarıl ve taşı göster"]
	if not e.has("t"):
		return {}
	e.d = e.txt
	e.erase("txt")
	e.erase("d_")
	e.sd = d
	return e

func _x_resolve(e: Dictionary, k: int) -> void:
	var pay: Array = e.get("pay", [])
	if k < pay.size():
		for r in pay[k]:
			if eldeki(r) < int(pay[k][r]):
				toast.emit("Bunun için yeterli malımız yok.", true)
				k = _free_opt(e, pay)
				break
	if k < pay.size():
		for r in pay[k]:
			mal_al(r, int(pay[k][r]))
	var f := fire()
	var fx: float = f.i + 0.5
	var fy: float = f.j + 1.5
	if e.id.begins_with("h_") and not e.id.ends_with("2") and not e.id.contains("_iyi") and not e.id.contains("_kotu"):
		var done: Array = stats.get("story", [])
		done.append(e.id)
		stats.story = done
	match e.id:
		"x_yildiz":
			if k == 0:
				cult += 6.0
				add_mood(3, 3)
				toast.emit("Şaman yıldızı iyiye yordu: kabile umutlu.", false)
			else:
				add_mood(2, 2)
		"x_bal":
			if k == 0:
				st.f += 15
				var v = _rand_adult()
				if v != null and randf() < 0.35:
					v.hp = maxi(10, v.hp - 15)
					say("15 bal ve petek alındı. %s arılar soktu!" % ek(v.name, "i"), true, v.x, v.y)
				else:
					toast.emit("15 bal ve petek alındı. Çocuklar sevinçten zıplıyor.", false)
					add_mood(2, 2)
		"x_yavru":
			if k == 0:
				dogs.append(Kpk.kur(self, kopek_yap(fx, fy), true))
				stats.pup = int(stats.get("pup", 0)) + 1   # kayıtta kalıcı olsun
				add_mood(2, 3)
				toast.emit("Kurt yavrusu ocağımızın köpeği oldu. Adı %s." % dogs[-1].nm, false)
		"x_mezar":
			if k == 0:
				st.fl += 6
				st.t += 1
				add_mood(-3, 3)
				toast.emit("6 çakmaktaşı ve bir alet alındı. Yaşlılar bundan hoşlanmadı.", false)
			else:
				cult += 4.0
				add_mood(1, 2)
				toast.emit("Mezar kapatıldı, üstüne taş dizildi.", false)
		"x_ruya":
			if k == 0:
				var sp = _unfound_spec()
				if sp != null and randf() < 0.75:
					reveal(sp.i + 0.5, sp.j + 0.5, 5)
					discover(sp)
					cult += 2.0
				else:
					toast.emit("İz sürenler eli boş döndü. Rüya yalnızca rüyaymış.", false)
		"x_ikiz":
			for n in 2:
				var c := add_vil(fx + (randf() - 0.5), fy, true)
				vlog(c, "İkiz olarak doğdu.")
			if k == 0:
				add_mood(5, 4)
			else:
				add_mood(2, 2)
			stats.born = stats.get("born", 0) + 2
			toast.emit("İkizler kabileye katıldı.", false)
			jobs_changed.emit()
		"x_balik":
			if k == 0:
				var n := vil.filter(func(v): return v.role == "fish").size()
				st.f += 20 + n * 4
				qc_add("fish")
				for v in adults():
					release(v)
					v.job = null
					v.cool = maxf(v.cool, (1.0 - day_frac()) * DAY)   # bedel: bugün başka iş yok
				toast.emit("Ağlar doldu: %d balık!" % (20 + n * 4), false)
			else:
				st.f += 8
				toast.emit("Balıkçılar 8 balık getirdi.", false)
		"x_hirsiz":
			var a = vil_by_id(int(e.a))
			var b = vil_by_id(int(e.b))
			if a == null or b == null:
				return
			if k == 0:
				if randf() < 0.55:
					st.f += 10
					rel_add(a, b, -10)
					vlog(b, "Yiyecek saklarken yakalandı.")
					toast.emit("%s yiyeceği sakladığını itiraf etti; 10 yiyecek geri geldi." % b.name, false)
				else:
					rel_add(a, b, -25)
					add_mood(-2, 2)
					toast.emit("%s suçsuz çıktı ve %s çok kırıldı." % [b.name, ek(a.name, "e")], true)
			else:
				st.f = maxi(0, st.f - floori(st.f * 0.1))
				toast.emit("Yiyecek kaybolmaya devam etti.", false)
		"x_masal":
			if k == 0:
				gain_kp(1, "kış masalları")
				add_mood(4, 4)
				cult += 3.0
		"x_usta":
			if k == 0:
				st.t += 3
				gain_kp(1, "gezgin usta")
				toast.emit("Usta yeni yontma yolunu öğretti: 3 alet yapıldı.", false)
		"h_yarali":
			if k == 0:
				_story_add("h_yarali2", 5)
				toast.emit("Yabancıyı bir kulübeye yatırdık.", false)
			else:
				add_mood(-2, 2)
		"h_yarali2":
			var tb = tribe_by_id(int(e.get("tb", -1)))
			if k == 0:
				var v := add_vil(fx, fy)
				v.name = "Tamar"
				vlog(v, "Yaralı bulundu, iyileşince kabileye katıldı.")
				say("Tamar aramıza katıldı.", false, v.x, v.y)
				jobs_changed.emit()
			else:
				if tb != null:
					tribe_rel(tb, 25)
					toast.emit("Tamar %s kabilesine döndü. Bize minnettarlar." % tb.n, false)
				else:
					gain_kp(2, "Tamar'ın anlattıkları")
			cult += 3.0
		"h_geyik":
			if k == 0:
				st.f += 25
				st.hd += 3
				toast.emit("Ak geyik avlandı: 25 et, 3 ham deri. Şaman başını iki yana salladı.", false)
				if randf() < 0.65:
					_story_add("h_geyik_kotu", 6)
			else:
				cult += 3.0
				_story_add("h_geyik_iyi", 6)
				toast.emit("Ak geyik ormana süzüldü.", false)
		"h_geyik_iyi":
			var sp = _unfound_spec()
			if sp != null:
				reveal(sp.i + 0.5, sp.j + 0.5, 5)
				discover(sp)
			gain_kp(3, "ak geyiğin yolu")
			cult += 8.0
		"h_geyik_kotu":
			if k == 0:
				cult += 2.0
				add_mood(2, 2)
				toast.emit("Arınma yapıldı. Ruhlar yatıştı.", false)
			else:
				var pool2 := vil.filter(func(v): return not v.sick)
				pool2.shuffle()
				for q in mini(2, pool2.size()):
					pool2[q].sick = 1
					pool2[q].sick_d = 0
				add_mood(-4, 3)
				toast.emit("İki köylü hastalandı.", true)
		"h_tohum":
			if k == 0:
				_story_add("h_tohum2", 8)
		"h_tohum2":
			for b in bld:
				if b.k == "field" and b.stage == "growing":
					b.g = minf(GROW, b.g + 0.3 * GROW)
			stats.seed = 1
			gain_kp(2, "yeni tohumlar")
		"h_cocuk":
			if k == 0 and randf() < 0.7:
				add_mood(3, 3)
				toast.emit("Arama ekibi %s mağara ağzında buldu." % (ek(str(e.cn), "i") if e.has("cn") else "çocuğu"), false)
			else:
				add_mood(-3, 2)
				_story_add("h_cocuk2", 2, {"cn": e.get("cn", "")})
				toast.emit("Gece boyu ateş yakıldı; çocuktan haber yok.", true)
		"h_cocuk2":
			st.fl += 5
			gain_kp(1, "çocuğun bulduğu mağara")
			add_mood(5, 3)


# ---------------- yaşlanma ----------------
# Bir oyun yılı köylünün bir yılıdır. 55'te yaşlanır: ağır işi bırakır, yavaşlar ama bildiğini öğretir.
const OLD_AGE := 55.0
const HEAVY := ["wood", "orman", "dokum", "yar", "stone", "hunt", "guard", "farm", "water"]

func _elder_teach(k: String) -> bool:
	for o in vil:
		if not o.child and o.age >= OLD_AGE and lvl(o, k) >= 3:
			return true
	return false

func old_death_p(v: Dictionary) -> float:
	if v.age < 60.0:
		return 0.0
	# 60'ta günde %1, her yıl biraz daha; şifacı ve iyi mutluluk biraz uzatır
	var p: float = 0.01 + (float(v.age) - 60.0) * 0.006
	if count("healer") > 0:
		p *= 0.75
	if v.hap > 70:
		p *= 0.85
	p *= 0.75 if tore.has("saygi") else (1.2 if tore.has("herkes") else 1.0)
	return minf(p, 0.12)

func best_lvl(v: Dictionary) -> int:
	var b := 0
	for k in v.xp:
		b = maxi(b, lvl(v, k))
	return b

func _elder_legacy(v: Dictionary) -> void:
	var b := best_lvl(v)
	cult += 3.0
	if b >= 2:
		gain_kp(mini(3, b - 1), "%s bildikleri kabileye kaldı" % ek(v.name, "in"))
	stats.elders = stats.get("elders", 0) + 1

func age_day() -> void:
	var moved := false
	for v in vil:
		if v.child or v.get("ol", false) or v.age < OLD_AGE:
			continue
		v.ol = true
		vlog(v, "Yaşlandı; artık ağır işlere gitmiyor, bildiklerini gençlere öğretiyor.")
		if HEAVY.has(v.role):
			var r: String = v.role
			v.role = ""
			release(v)
			v.job = null
			moved = true
			toast.emit("%s yaşlandı (%d) ve %s işini bıraktı; bildiklerini gençlere öğretecek." % [v.name, int(v.age), role_name(r).to_lower()], false)
		else:
			toast.emit("%s yaşlandı (%d); bildiklerini gençlere öğretecek." % [v.name, int(v.age)], false)
	if moved:
		assign_roles()
		jobs_changed.emit()

func role_name(k: String) -> String:
	for R in ROLES:
		if R.k == k:
			return R.name
	return k

func age_groups() -> Array:
	var c := 0
	var a := 0
	var o := 0
	for v in vil:
		if v.child:
			c += 1
		elif v.age >= OLD_AGE:
			o += 1
		else:
			a += 1
	return [c, a, o]

# ---------------------------------------------------------------- büyük olaylar
# Bir yılda bir gelen, önceden işaret veren, birkaç gün süren olaylar.
# great = {next: sonraki seçim günü, n: atlatılan, plan: {k, at}, on: {k, until}}
const GREAT := {
	"g_buzul": {"n": "Büyük soğuk", "w": "Kuşlar erken göçtü, hayvanların kürkü kalınlaştı. Yaşlılar çok sert bir kış geleceğini söylüyor: odun ve yiyecek biriktir!"},
	"g_kurak": {"n": "Kurak yıl", "w": "Kar az yağdı, kaynaklar zayıf akıyor. Bu yaz büyük bir kuraklık olabilir: su biriktir, kuyu kaz."},
	"g_deprem": {"n": "Deprem", "w": "Hayvanlar huzursuz, kuyunun suyu bulandı. Yaşlılar yerin altından bir uğultu duyduklarını söylüyor."},
	"g_goc": {"n": "Büyük göç", "w": "Ufukta çok sayıda duman yükseliyor. Kalabalık bir topluluk bu yöne geliyor."},
	"g_savas": {"n": "Komşu savaşı", "w": "İki komşu kabile arasında gerginlik var; ikisi de silahlanıyor."},
	"g_tutulma": {"n": "Güneş tutulması", "w": "Şaman göklerde bir işaret gördüğünü, güneşin yakında yutulacağını söylüyor."},
	"g_bolluk": {"n": "Bolluk yılı", "w": "Kış ılık geçti, sürüler çoğaldı. Bu bahar bereketli olacak gibi."},
}

func great_reset() -> void:
	great = {"next": gs(50 + randi() % 10), "n": 0, "plan": {}, "on": {}}

func great_on(k: String) -> bool:
	return str(great.get("on", {}).get("k", "")) == k and day < int(great.on.until)

func _season_start(sx: int, from: int) -> int:
	for d in range(from, from + SDAYS * 4 + 1):
		if d % SDAYS == 0 and int(d / SDAYS) % 4 == sx:
			return d
	return from

func _great_pool() -> Array:
	var pool := []
	var met := tribes.filter(func(tb): return tb.met)
	if not Sinav.acik(self):   # sonra bunların yerini hazırlıklı sınavlar alır
		pool.append(["g_buzul", 3])
		pool.append(["g_kurak", 3])
	if bld.filter(func(b): return b.done and _quake_ok(b)).size() >= 4:
		pool.append(["g_deprem", 2])
	if not tore.has("kapali"):
		pool.append(["g_goc", 2])
	if met.size() >= 2:
		pool.append(["g_savas", 3])
	pool.append(["g_tutulma", 2])
	pool.append(["g_bolluk", 2])
	var last: String = str(great.get("last", ""))
	return pool.filter(func(e): return e[0] != last)

func great_day() -> void:
	if scen == "kosu" or scen == "gunluk" or (tut >= 0 and day < SDAYS * 4):
		return
	var on: Dictionary = great.get("on", {})
	if not on.is_empty() and day >= int(on.until):
		toast.emit("%s sona erdi." % GREAT[on.k].n, false)
		great.on = {}
	var plan: Dictionary = great.get("plan", {})
	if plan.is_empty() and day >= int(great.get("next", gs(50))):
		var pool := _great_pool()
		var tot := 0
		for e in pool:
			tot += e[1]
		var r := randi() % maxi(1, tot)
		var k: String = pool[0][0]
		for e in pool:
			r -= e[1]
			if r < 0:
				k = e[0]
				break
		var at := day + 3
		var d := {}
		match k:
			"g_buzul":
				at = _season_start(3, day + 3)
			"g_kurak":
				at = _season_start(1, day + 3)
			"g_bolluk":
				at = _season_start(0, day + 3)
			"g_deprem", "g_tutulma":
				at = day + 2
			"g_goc":
				at = _season_start(0, day + 3)   # sel baharda: göçmenlerin kışa kadar bir yılı olsun
			"g_savas":
				var met := tribes.filter(func(tb): return tb.met)
				met.shuffle()
				d = {"a": int(met[0].id), "b": int(met[1].id)}
		great.plan = {"k": k, "at": at, "d": d}
		great.last = k
		var w: String = GREAT[k].w
		if k == "g_savas":
			w = "%s ile %s arasında gerginlik var; iki kabile de silahlanıyor." % [tribe_by_id(d.a).n, tribe_by_id(d.b).n]
		toast.emit("İşaret: " + w, true)
		return
	if not plan.is_empty() and day >= int(plan.at) and event == null:
		great.plan = {}
		great.next = day + gs(26 + randi() % 14)
		var e := _g_event(str(plan.k), plan.get("d", {}))
		if not e.is_empty():
			event = e
			last_event = day
			great.n = int(great.get("n", 0)) + 1
			Oyku.yaz(self, "olay", GREAT[str(plan.k)].n + ".")

func great_warn() -> String:
	var plan: Dictionary = great.get("plan", {})
	if plan.is_empty():
		return ""
	var left := int(plan.at) - day
	return "%s yaklaşıyor%s" % [GREAT[plan.k].n.to_lower(), (" (%d gün)" % left) if left > 0 else ""]

func _quake_ok(b: Dictionary) -> bool:
	return not ["fire", "road", "kopru", "oyun", "field", "pen", "anit", "grave", "iskele", "sepet", "bahce"].has(b.k) and not WALLS.has(b.k) and not Sus.sus_mu(b.k)

func _g_event(id: String, d: Dictionary) -> Dictionary:
	var e := {"id": id, "sd": d, "big": true}
	var f := fire()
	match id:
		"g_buzul":
			var until := day + SDAYS + 2
			set_weather("harsh", SDAYS + 2)
			great.on = {"k": id, "until": until}
			e.t = "Büyük soğuk"
			e.d = "İşaretler doğru çıktı: dondurucu bir kış bastırdı. Dere taş gibi dondu, rüzgâr kulübelerin arasından ıslık çalıyor. Bu kış her zamankinden uzun sürecek (%d gün)." % (SDAYS + 2)
			e.o = ["Ocakları birleştir: herkes birlikte ısınsın (yakacak az gider, kabile sıkışık)", "Ruhlara kurban sun (20 yiyecek, soğuk erken biter)", "Dayan"]
			e.pay = [{}, {"f": 20}, {}]
		"g_kurak":
			set_weather("drought", SDAYS + 2)
			great.on = {"k": id, "until": day + SDAYS + 2}
			e.t = "Kurak yıl"
			e.d = "Gökte tek bulut yok. Dere ince bir çizgiye döndü, toprak çatladı. Kuraklık %d gün sürecek; su her zamankinden değerli." % (SDAYS + 2)
			e.o = ["Su payını kıs (az su içilir, kabile huzursuz)", "Yağmur ritüeli yap (15 yiyecek)", "Bekle"]
			e.pay = [{}, {"f": 15}, {}]
		"g_deprem":
			var cand := bld.filter(func(b): return b.done and _quake_ok(b))
			cand.shuffle()
			var n := mini(cand.size(), (1 if diff == 0 else 2) + mini(2, age / 2))
			var names := []
			for q in n:
				var b: Dictionary = cand[q]
				b.done = false
				b.prog = BD[b.k].work * 0.4
				if b.k == "odunluk" and count("odunluk") == 0:
					b.pri = true   # tek odunluk: önce o onarılır
				for v in vil:   # yıkılan binadaki işler (bekçi, usta, şaman...) bırakılır
					var vj = v.job
					if vj != null and vj.type != "build" and (is_same(vj.get("b"), b) or is_same(vj.get("w"), b)):
						v.hidden = false
						release(v)
						v.job = null
						v.path = []
				names.append(bname(b))
				say("%s yıkıldı! Yeniden kurulmalı." % bname(b), true, b.i + 0.5, b.j + 0.5)
			upd_wet()
			upd_pack()
			var hurt := []
			var ad := adults()
			ad.shuffle()
			for q in mini(ad.size(), 1 + randi() % 3):
				ad[q].hp = maxi(10, ad[q].hp - 40)
				vlog(ad[q], "Depremde yaralandı.")
				hurt.append(ad[q].name)
			stats.quake = stats.get("quake", 0) + 1
			e.t = "Deprem"
			e.d = "Yer sarsıldı! %s yıkıldı.%s Sarsıntının açtığı yarıkta parlak taşlar görülüyor." % [", ".join(names) if not names.is_empty() else "Hiçbir yapı", (" %s yaralandı." % ", ".join(hurt)) if not hurt.is_empty() else ""]
			e.o = ["Yarığı araştır", "Önce yaralılara bak", "Ruhları yatıştır (10 yiyecek)"]
			e.pay = [{}, {}, {"f": 10}]
			e.hurt = hurt
			jobs_changed.emit()
		"g_goc":
			var n := 5 + randi() % 4 + age
			var food := 10 + randi() % 15
			e.n = n
			e.food = food
			e.t = "Büyük göç"
			e.d = "Yurtlarını sel basmış %d kişilik bir topluluk ocağımıza geldi. Yanlarında %d yiyecek var. Hepsini almak kabileyi büyütür ama yer ve yiyecek ister; aralarında hasta olabilir." % [n, food]
			if season() >= 2:
				# kışa az kaldı: hepsini alırsak kaç yiyecek eksik kalır
				var fc := forecast()
				var short: int = ceili(fc.need_food * float(vil.size() + n) / float(maxi(1, vil.size()))) - yiyecek() - food
				if short > 0:
					e.d += " Dikkat: hepsini alırsak kışa %d yiyecek eksik kalır." % short
			e.o = ["Hepsini al", "Yalnız gençleri al (%d kişi)" % (n / 2), "Yiyecek ver, uğurla (20)", "Geri çevir"]
			e.pay = [{}, {}, {"f": 20}, {}]
		"g_savas":
			var a = tribe_by_id(int(d.get("a", -1)))
			var b = tribe_by_id(int(d.get("b", -1)))
			if a == null or b == null:
				return {}
			e.t = "Komşu savaşı"
			e.d = "%s ile %s savaşa tutuştu. İki kabilenin elçileri de ocağımıza gelip yardım istiyor. Kimin yanında olacağımızı unutmayacaklar." % [a.n, b.n]
			e.o = ["%s yardım et (15 yiyecek)" % ek(a.n, "e"), "%s yardım et (15 yiyecek)" % ek(b.n, "e"), "Arabulucu ol (25 yiyecek)", "Uzak dur"]
			e.pay = [{"f": 15}, {"f": 15}, {"f": 25}, {}]
		"g_tutulma":
			e.t = "Güneş tutulması"
			e.d = "Gün ortasında güneş kararmaya başladı! Kuşlar sustu, köpekler uluyor. Çocuklar ağlıyor, herkes şamana bakıyor."
			e.o = ["Büyük ritüel yap (20 yiyecek)", "Yaşlılar eski hikâyeyi anlatsın", "Saklanın!"]
			e.pay = [{"f": 20}, {}, {}]
		"g_bolluk":
			great.on = {"k": id, "until": day + SDAYS * 2}
			for o in res:
				if o.k == "bush" and o.amt < o.max and not o.get("fld", false):
					o.amt = o.max
			for h in herds.size():
				for q in 3:
					deer.append(_deer(herds[h].x, herds[h].y, h))
			e.t = "Bolluk yılı"
			e.d = "Çalılar meyveyle eğildi, sürüler her yanda. Böyle bir bahar yaşlılar bile görmedi. Bu bereket %d gün sürecek." % (SDAYS * 2)
			e.o = ["Avcılar sürülerin peşine (av bol olur)", "Toplayıcılar ormana (toplama hızlanır)", "Bereket şenliği (10 yiyecek)"]
			e.pay = [{}, {}, {"f": 10}]
	if not e.has("t"):
		return {}
	return e

## bedeli yetmeyen seçimde uygulanacak bedelsiz seçenek (son seçenek bedelliyse önceki bedelsize düşer)
func _free_opt(e: Dictionary, pay: Array) -> int:
	for q in range(e.o.size() - 1, -1, -1):
		if q >= pay.size() or (pay[q] as Dictionary).is_empty():
			return q
	return e.o.size() - 1

func _g_resolve(e: Dictionary, k: int) -> void:
	var pay: Array = e.get("pay", [])
	if k < pay.size():
		for r in pay[k]:
			if eldeki(r) < int(pay[k][r]):
				toast.emit("Bunun için yeterli malımız yok.", true)
				k = _free_opt(e, pay)
				break
	if k < pay.size():
		for r in pay[k]:
			mal_al(r, int(pay[k][r]))
	var f := fire()
	var fx: float = f.i + 0.5
	var fy: float = f.j + 1.5
	var until: int = int(great.get("on", {}).get("until", day + SDAYS))
	match e.id:
		"g_buzul":
			if k == 0:
				buffs.ocak = until
				add_mood(-4, until - day, true)
				toast.emit("Kabile ocak başında toplandı: yakacak daha az gidiyor.", false)
			elif k == 1:
				cult += 10.0
				if weather != null:
					weather.until = maxi(day + 1, int(weather.until) - 2)
				great.on.until = maxi(day + 1, until - 2)
				toast.emit("Kurban sunuldu. Şaman soğuğun erken kırılacağını söylüyor.", false)
			else:
				toast.emit("Kabile dişini sıktı. Yakacak ve yiyecek hızla gidecek.", true)
		"g_kurak":
			if k == 0:
				buffs.su = until
				add_mood(-4, until - day, true)
				toast.emit("Su payı kısıldı: herkes daha az içecek.", false)
			elif k == 1:
				cult += 5.0
				if randf() < 0.5 and weather != null:
					weather.until = maxi(day + 1, int(weather.until) - 2)
					great.on.until = maxi(day + 1, until - 2)
					toast.emit("Ritüelden sonra ufukta bulutlar belirdi: kuraklık erken bitecek!", false)
				else:
					toast.emit("Ritüel yapıldı ama gök sessiz kaldı.", false)
			else:
				toast.emit("Kuraklıkla baş başayız. Sucuları artır.", true)
		"g_deprem":
			if k == 0:
				var sp = _unfound_spec()
				if sp != null and randf() < 0.6:
					reveal(sp.i + 0.5, sp.j + 0.5, 5)
					discover(sp)
				else:
					st.s += 12
					st.fl = st.get("fl", 0) + 4
					toast.emit("Yarıktan 12 taş ve 4 çakmaktaşı çıkarıldı.", false)
			elif k == 1:
				buffs.sifa = day + gs(3)
				for v in vil:
					if e.get("hurt", []).has(v.name):
						v.hp = mini(100, v.hp + 30)
				add_mood(2, 3)
				toast.emit("Yaralıların yaraları sarıldı.", false)
			else:
				cult += 10.0
				add_mood(3, 3)
				toast.emit("Şaman yerin ruhunu yatıştırdı. Kabile biraz rahatladı.", false)
		"g_goc":
			var n := 0
			if k == 0:
				n = int(e.n)
			elif k == 1:
				n = int(e.n) / 2
			if n > 0:
				var sick_n := (1 if randf() < (0.3 if count("healer") > 0 else 0.6) else 0) + (1 if k == 0 and randf() < 0.3 else 0)
				for q in n:
					var v := Kisi.gelen(self, fx + (randf() - 0.5) * 4, fy + randf() * 2, k == 0 and q >= n - 2)
					vlog(v, "Büyük göçle kabileye katıldı.")
					if q < sick_n:
						v.sick = 1
						v.sick_d = 0
				st.f += int(e.food) if k == 0 else int(e.food) / 2
				stats.imm = stats.get("imm", 0) + n
				if vil.size() > cap():
					add_mood(-3, 5)
				say("%d göçmen kabileye katıldı.%s" % [n, (" %d hasta!" % sick_n) if sick_n else ""], sick_n > 0, fx, fy)
				jobs_changed.emit()
			elif k == 2:
				cult += 6.0
				add_mood(3, 4)
				for tb in tribes:
					tb.rel = clampf(float(tb.rel) + 5.0, -100.0, 100.0)
				toast.emit("Göçmenler yiyecekle uğurlandı. Adımız komşulara iyi duyuldu.", false)
			else:
				add_mood(-3, 4)
				toast.emit("Göçmenleri geri çevirdik. Kimse bundan söz etmek istemiyor.", false)
		"g_savas":
			var a = tribe_by_id(int(e.sd.get("a", -1)))
			var b = tribe_by_id(int(e.sd.get("b", -1)))
			if a == null or b == null:
				return
			if k == 0 or k == 1:
				var win = a if k == 0 else b
				var los = b if k == 0 else a
				win.rel = clampf(float(win.rel) + 30.0, -100.0, 100.0)
				los.rel = clampf(float(los.rel) - 35.0, -100.0, 100.0)
				los.pop = maxi(4, int(los.pop) - 3)
				toast.emit("%s yardımımızla kazandı ve bize minnettar. %s bunu unutmayacak!" % [win.n, los.n], true)
			elif k == 2:
				for tb in [a, b]:
					tb.rel = clampf(float(tb.rel) + 15.0, -100.0, 100.0)
				cult += 10.0
				toast.emit("Ocağımızda barış yapıldı. İki kabile de bize saygı duyuyor.", false)
			else:
				for tb in [a, b]:
					tb.rel = clampf(float(tb.rel) - 5.0, -100.0, 100.0)
					tb.pop = maxi(4, int(tb.pop) - 2)
				toast.emit("İki kabile birbirini yıprattı. Kimse bize kızmadı ama kimse sevmedi de.", false)
		"g_tutulma":
			if k == 0:
				cult += 15.0 + (10.0 if count("shaman") > 0 else 0.0)
				add_mood(4, 4)
				toast.emit("Ritüelin sonunda güneş geri geldi! Kabile şamanına hiç olmadığı kadar inanıyor.", false)
			elif k == 1:
				var old := vil.any(func(v): return v.get("ol", false))
				cult += 6.0 if old else 3.0
				add_mood(1 if old else -1, 3)
				toast.emit("Yaşlılar, güneşin bir kez daha yutulup geri geldiğini anlattı." if old else "Kimse eski hikâyeyi tam hatırlamıyor; korku biraz azaldı.", false)
			else:
				add_mood(-6, 4)
				toast.emit("Herkes kulübelere kapandı. Güneş geri geldi ama korku dağılmadı.", true)
		"g_bolluk":
			if k == 0:
				buffs.av = until
				toast.emit("Avcılar sürülerin peşinde: av bol olacak.", false)
			elif k == 1:
				buffs.top = until
				toast.emit("Toplayıcılar ormana dağıldı: toplama hızlandı.", false)
			else:
				cult += 8.0
				add_mood(5, 5)
				toast.emit("Bereket şenliği yapıldı. Ocağın başında sabaha kadar dans edildi.", false)


# ---------------- töreler ----------------
func tore_max() -> int:
	return mini(TORE.size() / 2, 2 + age)

func tore_why(k: String) -> String:
	if not TORE.has(k):
		return "?"
	if tore.has(k):
		return "Bu zaten töremiz."
	if tore.has(TORE[k].x):
		return "Karşıt töre konmuş: %s." % TORE[TORE[k].x].n
	if tore.size() >= tore_max():
		return "En çok %d töre (çağ ilerledikçe artar)." % tore_max()
	if day < tore_next:
		return "Yeni töre için %d gün daha." % (tore_next - day)
	return ""

func tore_set(k: String) -> String:
	var w := tore_why(k)
	if w != "":
		return w
	tore[k] = day
	tore_next = day + gs(TORE_GAP)
	cult += 5.0
	var f := fire()
	say("Yeni töre: %s. Ocağın başında and içildi; bu söz geri alınmaz." % TORE[k].n, false, f.i + 0.5, f.j + 0.5)
	if k == "kapali":
		stats.mig_next = -1
	jobs_changed.emit()
	return ""

func tore_hap(v: Dictionary) -> int:
	var n := 0
	if tore.has("avpayi") and v.role != "hunt" and v.role != "fish":
		n -= 3
	if tore.has("kanaat"):
		n -= 6
	if saga.perk.has("kabuk"):
		n += 2
	if imece.tap.get("ev", 0) >= 1:
		n += 2   # ata tapınağı
	return n

func tore_food() -> float:
	return 1.05 if tore.has("sofra") else (0.9 if tore.has("kanaat") else 1.0)

const DEEP_PER := 30   # kıtlıkta günlük açlık ölümü: her 30 kişiye bir (en az bir)

## Zor'da kabile daha çok yer (kış tahmini de bunu sayar)
func diff_food() -> float:
	return Zor.yemek(self)

# ---------------- reis ve soy ----------------
func chief_v():
	if chief < 0:
		return null
	for v in vil:
		if int(v.id) == chief:
			return v
	return null

func _chief_alive() -> bool:
	if chief_v() != null:
		return true
	if chief >= 0:
		for x in uzaktakiler():
			if int(x.get("id", -1)) == chief:
				return true
	return false

func chief_skill(v) -> String:
	if v == null:
		return ""
	var b := ""
	var bl := 0
	for k in v.xp:
		var l := lvl(v, k)
		if l > bl:
			bl = l
			b = k
	return b

## reisin kabileye etkisi: en iyi becerisi herkese %10, kişiliği küçük bir etki
## yalnız ilk harf büyür, i → İ (capitalize() her sözcüğü büyütüyor, "işler"i "Işler" yapıyordu)
## özel ada ek: ünlü uyumu ve kaynaştırma harfiyle. hal: in (Ayla'nın), i (Toygar'ı), e (Umut'a), den (Bora'dan)
static func ek(ad: String, hal: String) -> String:
	var son := "e"
	var kucuk := ad.replace("I", "ı").replace("İ", "i").to_lower()
	for h in kucuk:
		if h in "aıouâeiöüî":
			son = h
	var bitis := kucuk.right(1)
	var unlu: bool = bitis in "aıouâeiöüî"
	var kalin: bool = son in "aıouâ"
	var dar: String = {"a": "ı", "ı": "ı", "â": "ı", "o": "u", "u": "u", "e": "i", "i": "i", "î": "i", "ö": "ü", "ü": "ü"}[son]
	var genis := "a" if kalin else "e"
	var s := ""
	match hal:
		"in": s = ("n" if unlu else "") + dar + "n"
		"i": s = ("y" if unlu else "") + dar
		"e": s = ("y" if unlu else "") + genis
		"den": s = ("t" if bitis in "fstkçşhp" else "d") + genis + "n"
	return ad + "'" + s

## sayıya yönelme eki: 40'a, 42'ye, 100'e
static func sayi_e(n: int) -> String:
	var ek_s := "e"
	if n % 10 > 0:
		ek_s = ["", "e", "ye", "e", "e", "e", "ya", "ye", "e", "a"][n % 10]
	elif n % 100 > 0:
		ek_s = ["", "a", "ye", "a", "a", "ye", "a", "e", "e", "a"][n % 100 / 10]
	elif n == 0:
		ek_s = "a"
	return "%d'%s" % [n, ek_s]

static func buyuk(s: String) -> String:
	return ("İ" if s.begins_with("i") else s.left(1).to_upper()) + s.substr(1)

func chief_desc(v) -> String:
	var out := []
	var sk := chief_skill(v)
	if sk != "" and SKN.has(sk):
		out.append("%s %%10 hızlı" % SKN[sk].to_lower())
	match v.get("tr", ""):
		"caliskan": out.append("bütün işler %3 hızlı")
		"tembel": out.append("işler %3 yavaş, keyifler yerinde")
		"neseli": out.append("herkes daha neşeli")
		"huysuz": out.append("keyifler biraz düşük")
		"dayanikli", "sifali": out.append("hastalanma %10 az")
		"cesur": out.append("av %8 hızlı")
	return ", ".join(out) if not out.is_empty() else "etkisi yok"

func chief_mult(k: String) -> float:
	var cv = chief_v()
	if cv == null:
		return 1.0
	var m := 1.1 if chief_skill(cv) == k else 1.0
	match cv.get("tr", ""):
		"caliskan": m *= 1.03
		"tembel": m *= 0.97
		"cesur":
			if k == "hunt":
				m *= 1.08
	return m

func chief_hap() -> int:
	if succ:
		return -3
	var cv = chief_v()
	if cv == null:
		return 0
	match cv.get("tr", ""):
		"neseli": return 3
		"tembel": return 2
		"huysuz": return -2
	return 0

func chief_sick() -> float:
	var cv = chief_v()
	if cv != null and (cv.get("tr", "") == "dayanikli" or cv.get("tr", "") == "sifali"):
		return 0.9
	return 1.0

func _chief_pick() -> Array:
	var a := adults()
	var c := []
	if a.is_empty():
		return c
	var young := a.filter(func(v): return v.age < OLD_AGE)
	var pool: Array = young if not young.is_empty() else a
	# reisin çocuğu (soy sürsün)
	if not chiefs.is_empty():
		var lid := int(chiefs[-1].get("id", -1))
		for v in a:
			if lid >= 0 and v.get("pa", []).has(lid) and int(v.id) != lid:
				c.append([v, "reisin çocuğu"])
				break
	# en usta
	var b = null
	var bs := -1.0
	for v in pool:
		if c.any(func(x): return x[0] == v):
			continue
		var sc: float = float(best_lvl(v)) + float(v.age) * 0.001
		if sc > bs:
			bs = sc
			b = v
	if b != null:
		c.append([b, "en usta"])
	# en sevilen
	var lv = null
	var ls := -1e9
	for v in a:
		var sum := 0
		var vk := str(v.id)
		for o in vil:
			sum += int(o.rel.get(vk, 0))
		if sum > ls and not c.any(func(x): return x[0] == v):
			ls = sum
			lv = v
	if lv != null:
		c.append([lv, "en sevilen"])
	# en yaşlı
	var ov = null
	for v in a:
		if c.any(func(x): return x[0] == v):
			continue
		if ov == null or v.age > ov.age:
			ov = v
	if ov != null:
		c.append([ov, "en bilge"])
	return c

func appoint_chief(v, why := "") -> void:
	chief = int(v.id)
	chiefs.append({"id": int(v.id), "n": v.name, "sx": v.get("sx", "m"), "d0": day, "d1": -1, "sk": chief_skill(v), "tr": v.get("tr", ""), "why": why})
	vlog(v, "Kabilenin reisi oldu.")
	Oyku.yaz(self, "reis", "%s reis oldu." % v.name)

func chief_day() -> void:
	if vil.is_empty():
		return
	if not succ and not _chief_alive():
		if chiefs.is_empty():
			var c := _chief_pick()
			if not c.is_empty():
				appoint_chief(c[0][0], "ilk reis")
				toast.emit("%s kabilenin reisi. Reisin en iyi becerisi bütün kabileye güç verir." % c[0][0].name, false)
		else:
			if int(chiefs[-1].d1) < 0:
				chiefs[-1].d1 = day
				chiefs[-1].why = "geri dönmedi"
			chief = -1
			succ = true
	if day == tore_next and tore.size() < tore_max() and day > 0:
		toast.emit("Yaşlılar toplandı: yeni bir töre konabilir (Kabile › Kurallar).", false)

func chief_died(v: Dictionary, why: String) -> void:
	if not chiefs.is_empty() and int(chiefs[-1].d1) < 0:
		chiefs[-1].d1 = day
		chiefs[-1].why = why
	chief = -1
	succ = true
	add_mood(-6, 5)
	cult += 2.0
	toast.emit("Reisimiz %s %s. Kabile yeni reisini seçecek." % [v.name, why], true)
	Oyku.yaz(self, "olum", "Reis %s %s." % [v.name, why])

func _succ_event() -> Dictionary:
	var c := _chief_pick()
	if c.is_empty():
		return {}
	var o := []
	var ids := []
	for x in c:
		var v: Dictionary = x[0]
		ids.append(int(v.id))
		var tr: String = v.get("tr", "")
		o.append("%s (%s, %d yaş%s): %s" % [v.name, x[1], int(v.age), (", " + TRAITS[tr].n.to_lower()) if TRAITS.has(tr) else "", chief_desc(v)])
	var last: String = chiefs[-1].n if not chiefs.is_empty() else ""
	return {"id": "reis", "c": ids, "t": "Yeni reis",
		"d": "%s ocağın başında yas tutuluyor. Kabile kimin önünde eğileceğini soruyor; seçilmeyenler gücenebilir." % (("%s için" % last) if last != "" else "Reis"),
		"o": o}

func _succ_resolve(e: Dictionary, k: int) -> void:
	succ = false
	var ids: Array = e.get("c", [])
	var pick = null
	if k >= 0 and k < ids.size():
		for v in vil:
			if int(v.id) == int(ids[k]):
				pick = v
	if pick == null:
		var c := _chief_pick()
		if c.is_empty():
			succ = true
			return
		pick = c[0][0]
	appoint_chief(pick, "kabile seçti")
	pick.hap = minf(100, pick.hap + 10)
	var pk := str(pick.id)
	for i in ids:
		if int(i) == int(pick.id):
			continue
		for v in vil:
			if int(v.id) == int(i):
				v.rel[pk] = int(v.rel.get(pk, 0)) - 15
				pick.rel[str(v.id)] = int(pick.rel.get(str(v.id), 0)) - 5
				vlog(v, "Reis seçilmedi; %s gücendi." % ek(pick.name, "e"))
	add_mood(3, 3)
	cult += 5.0
	say("%s kabilenin yeni reisi. %s." % [pick.name, buyuk(chief_desc(pick))], false, pick.x, pick.y)


# ---------------- köylü aklı ----------------
# Her köylünün anıları (mem: [anahtar, etki, bitiş günü, yazı]) keyfini etkiler; keyif uzun süre düşükse stres birikir,
# stres dolunca kişiliğine göre bir süre krize girer. Çok mutluysa bazen ilham gelir. Eş, anne-baba, çocuk ve küçük hayaller.
const CRISIS := {
	"kus": {"n": "Küsme", "d": "Küsmüş, kimseyle konuşmuyor"},
	"ofke": {"n": "Öfke", "d": "Öfkeden gözü dönmüş"},
	"aglama": {"n": "Ağlama", "d": "Ateşin başında ağlıyor"},
	"kacma": {"n": "Kaçma", "d": "Her şeyi bırakıp ormana kaçtı"},
	"tikinma": {"n": "Tıkınma", "d": "Derdini yiyecekle bastırıyor"},
}
const DREAMS := {
	"es": "Bir eş bulmak",
	"cocuk": "Bir çocuğu olsun",
	"usta": "İşinde usta olmak",
	"senlik": "Bir şenlikte dans etmek",
	"bolluk": "Ambarların dolduğunu görmek",
	"ev": "Yeni bir kulübe yapılsın",
}
const MIND_STRESS := 100.0

func think(v: Dictionary, k: String, n: int, days: int, txt: String) -> void:
	if not v.has("mem"):
		v.mem = []
	for m in v.mem:
		if m[0] == k:
			v.mem.erase(m)
			break
	v.mem.append([k, n, day + gs(days), txt])
	if v.mem.size() > 8:
		var lo := 0
		for q in v.mem.size():
			if absi(int(v.mem[q][1])) < absi(int(v.mem[lo][1])):
				lo = q
		v.mem.remove_at(lo)

func mem_hap(v: Dictionary) -> int:
	var n := 0
	for m in v.get("mem", []):
		if int(m[2]) >= day:
			n += int(m[1])
	return clampi(n, -30, 20)

func stress_word(v: Dictionary) -> String:
	var s := float(v.get("str", 0.0))
	if s >= 75: return "çok gergin"
	if s >= 45: return "gergin"
	if s >= 20: return "biraz gergin"
	return "sakin"

func in_crisis(v: Dictionary) -> bool:
	return v.get("cr", "") != ""

func mind_day() -> void:
	if vil.is_empty():
		return
	var started := false
	var hard := struggling()   # köy zor durumdaysa stres yarı hızda birikir (açlık-kriz sarmalı olmasın)
	for v in vil.duplicate():
		if not vil.has(v):
			continue
		v.mem = v.get("mem", []).filter(func(m): return int(m[2]) >= day)
		if v.child:
			continue
		v.fat = 0.0   # gece uyudu
		# stres
		var s := float(v.get("str", 0.0))
		var gain := 0.0
		if v.hap < 30:
			gain = (30.0 - v.hap) * 0.9 * (1.3 if v.tr == "huysuz" else (0.7 if v.tr == "neseli" else 1.0)) * [0.6, 1.0, 1.15][diff] * (0.5 if hard else 1.0) * (0.5 if hard and tore.has("ortak") else 1.0) * (0.6 if tore.has("sofra") else 1.0)
		if gain > 0:
			s += gain * GU
		else:
			s -= (12.0 if v.hap >= 45 else 4.0) * GU
		v.str = clampf(s, 0.0, MIND_STRESS)
		if in_crisis(v):
			_crisis_comfort(v)
			continue
		if v.str >= MIND_STRESS and not started and not v.sick and vil.size() >= 3 and scen != "kosu" and (tut < 0 or day >= SDAYS * 4):
			started = true
			crisis_start(v)
			continue
		# ilham
		if v.hap >= 80 and v.str < 15 and not v.sick and randf() < gp(0.0025):
			v.insp = day
			stats.insp = int(stats.get("insp", 0)) + 1
			think(v, "ilham", 6, 2, "İçine ilham doğdu")
			if randf() < 0.25:
				gain_kp(1, "%s ilhamı" % ek(v.name, "in"))
				say("%s ilham geldi: yeni bir yol buldu (+1 bilgi)." % ek(v.name, "e"), false, v.x, v.y)
			else:
				say("%s ilham geldi: bugün iki kat çalışıyor." % ek(v.name, "e"), false, v.x, v.y)
	Dug.gun(self)
	Kis.gun(self)
	Kapi.say(self)
	_pair_day()
	_dream_day()

func crisis_start(v: Dictionary) -> void:
	var w := {"kus": 3, "ofke": 2, "aglama": 3, "kacma": 1, "tikinma": 2}
	match v.get("tr", ""):
		"huysuz", "cesur": w.ofke += 4
		"tembel": w.tikinma += 3
		"neseli": w.aglama += 2
		"dayanikli": w.kacma += 2
	if sofra() < maxi(10, forecast().eat_now * 2):   # kıtlıkta kimse depoyu yemesin
		w.tikinma = 0
	var tot := 0
	for k in w:
		tot += w[k]
	var r := randi() % maxi(1, tot)
	var kind := "kus"
	for k in w:
		r -= w[k]
		if r < 0:
			kind = k
			break
	release(v)
	v.job = null
	v.path = []
	v.cr = kind
	v.cru = t + DAY * (0.5 + randf() * 0.5)
	v.str = 35.0
	stats.crises = int(stats.get("crises", 0)) + 1
	var msg := ""
	match kind:
		"kus":
			msg = "%s her şeyden bıktı: küstü, işini bıraktı." % v.name
		"ofke":
			var near := vil.filter(func(o): return o != v and not o.child and d2(o.x, o.y, v.x, v.y) < 64.0)
			if near.is_empty():
				near = vil.filter(func(o): return o != v and not o.child)
			if near.is_empty():
				msg = "%s öfkeden çıldırdı, taşlara vurdu." % v.name
			else:
				var o: Dictionary = near[randi() % near.size()]
				o.hp = maxi(10, o.hp - (10 + randi() % 10))
				v.hp = maxi(10, v.hp - (5 + randi() % 6))
				rel_add(v, o, -25)
				think(o, "dovuldu", -8, 4, "%s ona saldırdı" % v.name)
				vlog(o, "%s öfkeyle üstüne yürüdü." % v.name)
				msg = "%s öfkeden çıldırdı, %s ile kavgaya tutuştu!" % [v.name, o.name]
		"aglama":
			msg = "%s çöktü; ateşin başında ağlıyor." % v.name
		"kacma":
			var f := fire()
			var a := randf() * TAU
			v.crx = clampf(f.i + 0.5 + cos(a) * 13.0, 2.0, N - 3.0)
			v.cry = clampf(f.j + 0.5 + sin(a) * 13.0, 2.0, N - 3.0)
			v.cru = t + DAY * (1.0 + randf())
			msg = "%s her şeyi bırakıp ormana kaçtı!" % v.name
		"tikinma":
			var e := mini(sofra(), 8 + randi() % 8)
			sofra_al(e)
			msg = "%s derdini yiyecekle bastırdı: %d yiyecek yedi." % [v.name, e]
	think(v, "kriz", -4, 3, "Kendini kaybetti (%s)" % CRISIS[kind].n.to_lower())
	vlog(v, msg)
	say(msg, true, v.x, v.y)
	jobs_changed.emit()

func crisis_end(v: Dictionary) -> void:
	var kind: String = v.cr
	v.cr = ""
	v.cru = -1.0
	if kind == "kacma" and v.hap < 15 and randf() < 0.25:
		leave_vil(v, "kabileyi bırakıp gitti")
		return
	vlog(v, "Kendine geldi.")
	say("%s kendine geldi ve işine döndü." % v.name, false, v.x, v.y)
	jobs_changed.emit()

func crisis_act(v: Dictionary) -> void:
	if t >= float(v.get("cru", -1.0)):
		crisis_end(v)
		return
	var f := fire()
	match v.cr:
		"aglama":
			var a := float(v.id) * 1.7
			if go_to(v, floori(f.i + 0.5 + cos(a) * 2.6), floori(f.j + 0.5 + sin(a) * 2.6)):
				v.job = {"type": "wander", "ph": "go"}
			v.cool = 6.0
		"kacma":
			if d2(v.x, v.y, v.crx, v.cry) > 4.0 and go_to(v, floori(v.crx), floori(v.cry)):
				v.job = {"type": "wander", "ph": "go"}
			v.cool = 5.0
		_:
			if go_to(v, floori(v.x + (randf() - 0.5) * 6), floori(v.y + (randf() - 0.5) * 6)):
				v.job = {"type": "wander", "ph": "go"}
			v.cool = 3.0 + randf() * 2

## dost, eş ya da anne-baba krizdekini teselli eder: kriz kısalır
func _crisis_comfort(v: Dictionary) -> void:
	var cands := []
	for o in vil:
		if o == v or o.child or in_crisis(o):
			continue
		if int(v.get("mate", -1)) == int(o.id) or int(v.rel.get(str(o.id), 0)) >= FRIEND or v.get("pa", []).has(int(o.id)):
			cands.append(o)
	if cands.is_empty() or randf() > 0.6:
		return
	var o: Dictionary = cands[randi() % cands.size()]
	v.cru = float(v.cru) - DAY * 0.35
	rel_add(v, o, 3)
	think(v, "teselli", 5, 3, "%s onu teselli etti" % o.name)
	think(o, "teselli_v", 2, 2, "%s teselli etti" % ek(v.name, "i"))
	vlog(v, "%s yanına gelip teselli etti." % o.name)

## köylü kabileden ayrılır (ölüm sayılmaz)
func leave_vil(v: Dictionary, why: String) -> void:
	release(v)
	if v.role != "":
		want[v.role] = maxi(0, want[v.role] - 1)
	var i := vil.find(v)
	if i < 0:
		return
	vil.remove_at(i)
	Don.birak(self, v)
	stats.left = int(stats.get("left", 0)) + 1
	forget(str(v.id))
	if int(v.id) == chief:
		chief_died(v, why)
	_family_loss(v, true)
	add_mood(-3, 3)
	say("%s %s." % [v.name, why], true, v.x, v.y)
	assign_roles()
	jobs_changed.emit()
	if vil.is_empty() and exped != null:
		exped_return()   # köyde kimse kalmadı: seferdekiler hemen döner
	if vil.is_empty():
		Ime.hepsi_don(self)
	if vil.is_empty():
		over = true
		if time_limit() > 0 and not won:
			lost = true

## boştaki köylü eşini, çocuğunu ya da bir dostunu görmeye gider
func try_visit(v: Dictionary) -> bool:
	if v.child or hostile_active():
		return false
	var cands := []
	for o in vil:
		if o == v or o.hidden or in_crisis(o) or d2(o.x, o.y, v.x, v.y) > 225.0:
			continue
		if int(v.get("mate", -1)) == int(o.id) or o.get("pa", []).has(int(v.id)) or int(v.rel.get(str(o.id), 0)) >= 30:
			cands.append(o)
	if cands.is_empty():
		return false
	var o: Dictionary = cands[randi() % cands.size()]
	if not go_to(v, floori(o.x + (randf() - 0.5)), floori(o.y + (randf() - 0.5))):
		return false
	v.job = {"type": "visit", "o": int(o.id), "ph": "go"}
	return true

func _visit_done(v: Dictionary, o: Dictionary, r := 1.0) -> void:
	if d2(v.x, v.y, o.x, o.y) > 9.0:
		return
	if o.child and o.get("pa", []).has(int(v.id)):
		think(v, "oyun_" + str(o.id), 3, 1, "Çocuğu %s ile oynadı" % o.name)
		think(o, "oyun", 3, 1, "Annesi ya da babasıyla oynadı")
	elif int(v.get("mate", -1)) == int(o.id):
		think(v, "es_v", 3, 1, "Eşi %s ile vakit geçirdi" % o.name)
		think(o, "es_v", 3, 1, "Eşi %s ile vakit geçirdi" % v.name)
	else:
		think(v, "sohbet", 2, 1, "%s ile sohbet etti" % o.name)
	if randf() * SF < r:   # uzun günde çok görüşülür (r: bu görüşme eskisinin kaç katı uzun), yakınlık günde yine aynı hızda artar
		rel_add(v, o, 1)

# ---- aile ----
func mate_of(v: Dictionary):
	var m := int(v.get("mate", -1))
	return vil_by_id(m) if m >= 0 else null

func kids_of(v: Dictionary) -> Array:
	var vid := int(v.id)
	return vil.filter(func(o): return o.get("pa", []).has(vid))

func _pair_day() -> void:
	for v in vil:
		if v.child or int(v.get("mate", -1)) >= 0 or v.age < 16 or v.age >= OLD_AGE or v.sx != "f":
			continue
		var best = null
		var br := 29
		for o in vil:
			if o.child or o.sx != "m" or int(o.get("mate", -1)) >= 0 or o.age < 16 or o.age >= OLD_AGE or absf(o.age - v.age) > 15.0 or in_crisis(o):
				continue
			var r := int(v.rel.get(str(o.id), 0))
			if r > br:
				br = r
				best = o
		if best != null and randf() < gp(0.2):
			v.mate = int(best.id)
			best.mate = int(v.id)
			rel_add(v, best, 10)
			think(v, "evlilik", 12, 6, "%s ile eş oldu" % best.name)
			think(best, "evlilik", 12, 6, "%s ile eş oldu" % v.name)
			vlog(v, "%s ile eş oldu." % best.name)
			vlog(best, "%s ile eş oldu." % v.name)
			Dug.basla(self, v, best)
			_dream_hit(v, "es")
			_dream_hit(best, "es")
			return   # günde bir evlilik

## bebeğin anne-babası: genç çiftlerden biri (yoksa kimsesiz doğar, nüfus kuralı aynı kalır)
func _birth_parents(c: Dictionary) -> Array:
	var moms := vil.filter(func(o): return not o.child and o.sx == "f" and o.age < 42.0 and not o.sick and mate_of(o) != null)
	if moms.is_empty():
		return []
	var m: Dictionary = moms[randi() % moms.size()]
	var f: Dictionary = mate_of(m)
	c.pa = [int(m.id), int(f.id)]
	for o in [m, f]:
		think(o, "bebek", 15, 6, "Çocuğu %s doğdu" % c.name)
		o.str = maxf(0.0, float(o.get("str", 0.0)) - 30.0)
		vlog(o, "Çocuğu %s doğdu." % c.name)
		_dream_hit(o, "cocuk")
	for o in vil:
		if o != c and o.get("pa", []).has(int(m.id)):
			think(o, "kardes", 5, 4, "Kardeşi %s doğdu" % c.name)
	vlog(c, "Annesi %s, babası %s." % [m.name, f.name])
	return [m, f]

## büyüyen çocuk anne-babasının en iyi işine yatkın olur
func _family_skill(v: Dictionary) -> void:
	for pid in v.get("pa", []):
		var p = vil_by_id(int(pid))
		if p == null:
			continue
		var k := chief_skill(p)
		if k != "":
			v.xp[k] = int(v.xp.get(k, 0)) + 3 * mini(3, lvl(p, k))
			vlog(v, "%s %s öğrendi." % [ek(p.name, "den"), SKN[k].to_lower()])

func _family_loss(v: Dictionary, left: bool) -> void:
	var vid := int(v.id)
	for o in vil:
		if int(o.get("mate", -1)) == vid:
			o.mate = -1
			think(o, "es_yok", -12 if left else -25, 10, ("Eşi %s gitti" if left else "Eşi %s öldü") % v.name)
			o.str = minf(MIND_STRESS, float(o.get("str", 0.0)) + (15.0 if left else 30.0))
		elif v.get("pa", []).has(int(o.id)):
			think(o, "cocuk_yok", -12 if left else -30, 12, ("Çocuğu %s gitti" if left else "Çocuğu %s öldü") % v.name)
			o.str = minf(MIND_STRESS, float(o.get("str", 0.0)) + (15.0 if left else 40.0))
		elif o.get("pa", []).has(vid):
			think(o, "ana_yok", -10 if left else -20, 8, ("%s gitti" if left else "%s öldü") % (("Annesi " if v.sx == "f" else "Babası ") + v.name))
			o.str = minf(MIND_STRESS, float(o.get("str", 0.0)) + (10.0 if left else 25.0))

# ---- hayaller ----
func _dream_ok(v: Dictionary, k: String) -> bool:
	match k:
		"es": return int(v.get("mate", -1)) < 0 and v.age < 45
		"cocuk": return mate_of(v) != null and v.age < 40
		"usta": return best_lvl(v) < 4
		"senlik": return true
		"bolluk": return yiyecek() < vil.size() * 15 * GU
		"ev": return true
	return false

func _dream_day() -> void:
	var lim := gs(SDAYS * 8)   # bir yıl
	for v in vil:
		if v.child:
			continue
		var d: String = v.get("dr", "")
		if d == "":
			if randf() < gp(0.012):
				var ks := DREAMS.keys().filter(func(k): return _dream_ok(v, k))
				if not ks.is_empty():
					v.dr = ks[randi() % ks.size()]
					v.drd = day
					v.drn = count("hut")
					vlog(v, "Bir hayali var: %s." % DREAMS[v.dr].to_lower())
			continue
		var done := false
		match d:
			"usta": done = best_lvl(v) >= 4
			"bolluk": done = yiyecek() >= vil.size() * 15 * GU
			"ev": done = count("hut") > int(v.get("drn", 0))
		if done:
			_dream_hit(v, d)
		elif day - int(v.get("drd", 0)) > lim:
			think(v, "hayal_yok", -6, 5, "Hayali solup gitti")
			v.dr = ""

func _dream_check(k: String) -> void:
	for v in vil:
		_dream_hit(v, k)

func _dream_hit(v: Dictionary, k: String) -> void:
	if v.get("dr", "") != k:
		return
	v.dr = ""
	stats.dreams = int(stats.get("dreams", 0)) + 1
	think(v, "hayal", 18, 8, "Hayali gerçekleşti: %s" % DREAMS[k].to_lower())
	v.str = maxf(0.0, float(v.get("str", 0.0)) - 40.0)
	vlog(v, "Hayali gerçekleşti: %s." % DREAMS[k].to_lower())
	say("%s hayali gerçekleşti: %s." % [ek(v.name, "in"), DREAMS[k].to_lower()], false, v.x, v.y)
