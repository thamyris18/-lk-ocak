## Hikâye zincirleri (orta oyun): Orta Taş'tan Tunç'a on hikâye, her biri 5 bölüm.
## Bölüm = seçimli kart + köyün yapacağı bir iş. Seçimler bayrak (`fl`) bırakır, sonraki bölümün metnini ("v") ve sonu değiştirir.
## Durum Game.saga içinde (kayda girer); haritadaki kalıcı izler Game.marks. Bütün işlevler `g` (Game) üstünde çalışır.
extends RefCounted

const GAP := [6, 6, 7, 7, 6]     # iş bitince sonraki karta kadar en az gs(bu) gün (bölüme göre)
const ARA := 16                   # iki hikâye arası gün, gs() ile
const KISI := 3                   # işaretli yere giden kafile

## iş türleri: yer (haritada işaretli yere kafile), st (stokta bulunsun), c (sayaç: av, balık, hasat, ritüel),
## b (yeni yapı), cult (yeni kültür). "alt": o yapının buluşu yoksa yerine geçen iş.
const SAGA := [
	{"k": "kardes", "age": 1, "n": "Kayıp ocak", "ch": [
		{"t": "Yarım gerdanlık", "sc": "s_gerdan",
			"d": "Su kıyısında yarısı kopmuş bir gerdanlık bulundu. {y} görünce sustu, sonra anlattı: buz yıllarında kabile ikiye ayrılmış, öteki yarısı dağların ardına yürümüş.",
			"o": [
				{"o": "İzlerini sürelim", "log": "Kopuk gerdanlığın öteki yarısını aramaya karar verdik.", "tk": {"t": "yer", "l": "ocakizi", "n": "Eski ize kafile gönder"}},
				{"o": "Geçmiş geçmişte kalsın", "end": true, "cult": 5, "log": "Yarım gerdanlığı toprağa gömdük, izini sürmedik."}]},
		{"t": "Soğuk ocak", "sc": "s_ocakizi",
			"d": "Kafile sönmüş bir ocak buldu. Taşları bizimki gibi dizilmiş. Külün altında çocuk oyuncakları var; ayak izleri dağa doğru gidiyor. Onlara nasıl seslenelim?",
			"o": [
				{"o": "Tepede büyük bir duman yakalım", "fl": "duman", "log": "Tepede günlerce duman yaktık.", "tk": {"t": "st", "r": "w", "n": 120, "n2": "Duman için 120 odun taşı"}},
				{"o": "Kayalara işaret bırakalım", "fl": "isaret", "log": "Yol boyunca kayalara ocağımızın işaretini çizdik.", "tk": {"t": "cult", "n": 40, "n2": "İşaretler için 40 kültür kazan"}}]},
		{"t": "Uzaktan bir yanıt", "sc": "gocmen",
			"d": "Ufukta ince bir duman yükseldi. İki gün sonra üç yorgun yolcu geldi, birinin boynunda gerdanlığın öteki yarısı var. Kışları ağır geçmiş, çocukları aç.",
			"v": {"isaret": {"d": "Kayalardaki işaretlerin yanına yenileri çizilmiş! İki gün sonra üç yorgun yolcu geldi, birinin boynunda gerdanlığın öteki yarısı var. Kışları ağır geçmiş, çocukları aç."}},
			"o": [
				{"o": "Yanlarına erzak verelim", "pay": {"f": 50}, "fl": "comert", "mood": [4, 4], "log": "Aç kardeşlerimize erzak yolladık.", "tk": {"t": "yer", "l": "kamp", "n": "Erzakı kardeş ocağa götür"}},
				{"o": "Önce onları görelim", "fl": "temkin", "log": "Kardeş ocağı kendi gözümüzle görmek istedik.", "tk": {"t": "yer", "l": "kamp", "n": "Kardeş ocağa kafile gönder"}}]},
		{"t": "Kardeş ocak", "sc": "komsu",
			"d": "Kardeş ocağın reisi Umay kafileyi ateşinin başına oturttu. Sözü kısaydı: \"Biz azaldık. Ya sizin ocağınıza geliriz ya da iki ocak yan yana yanar. Siz söyleyin.\"",
			"o": [
				{"o": "Gelin, tek ocak olalım", "fl": "tek", "log": "Umay'ın halkını ocağımıza çağırdık.", "tk": {"t": "b", "b": "hut", "n": 1, "n2": "Kardeşler için kulübe kur"}},
				{"o": "İki ocak, tek soy", "fl": "iki", "log": "İki ocağın yan yana yanmasına karar verdik.", "tk": {"t": "c", "c": "hunt", "n": 4, "n2": "Kardeşlik şöleni için 4 av getir"}}]},
		{"t": "Gerdanlık tamam", "sc": "s_kardes", "son": true,
			"d": "Umay ve yanındakiler eşyalarını sırtlayıp geldi. {y} iki yarım gerdanlığı aynı ipe dizdi. Buz yıllarından beri ilk kez bütün soy tek ateşin başında.",
			"v": {"iki": {"d": "Şölende iki ocağın halkı yan yana oturdu. {y} iki yarım gerdanlığı aynı ipe dizdi. Umay söz verdi: iyi günde de kötü günde de dumanımız dumanınızı görecek."}},
			"o": [{"o": "Ateşe birlikte odun atalım", "cult": 30, "kp": 3, "mood": [8, 6], "pop": 4, "log": "Umay'ın halkı aramıza katıldı. Gerdanlık tamamlandı."}],
			"ov": {"iki": [{"o": "Ateşe birlikte odun atalım", "cult": 30, "kp": 3, "mood": [8, 6], "perk": "kardes", "mark": "kamp", "log": "Kardeş ocak haritada yanmaya devam ediyor; ara sıra armağan yolluyorlar."}]}}]},

	{"k": "pence", "age": 1, "n": "Kara Pençe", "ch": [
		{"t": "Gecenin sesi", "sc": "s_gozler",
			"d": "Üç gecedir karanlıktan aynı kükreme geliyor. Bu sabah kulübelerin arasında el ayasından büyük pençe izleri vardı. Çocuklar ona Kara Pençe adını taktı.",
			"o": [
				{"o": "İzlerin peşine düşelim", "fl": "iz", "log": "Kara Pençe'nin izlerini sürmeye karar verdik.", "tk": {"t": "yer", "l": "iz", "n": "Pençe izlerine kafile gönder"}},
				{"o": "Ateşleri büyütüp bekleyelim", "fl": "bekle", "log": "Geceleri ateşleri büyüttük, nöbet tuttuk.", "tk": {"t": "st", "r": "w", "n": 130, "n2": "Gece ateşleri için 130 odun ayır"}}]},
		{"t": "İki yeşil göz", "sc": "s_gozler",
			"d": "Kara Pençe'yi gördüler: tek kulağı kopuk, yaşlı bir dişi mağara aslanı. İnine et taşıyordu. İçeriden incecik sesler geliyordu; yavruları var.",
			"o": [
				{"o": "Tuzak kuralım, bu iş bitsin", "fl": "av", "log": "Kara Pençe için tuzak kurmaya karar verdik.", "tk": {"t": "b", "b": "trap", "n": 2, "n2": "2 kurt çukuru kaz", "alt": {"t": "st", "r": "w", "n": 140, "n2": "Tuzak için 140 odun ayır"}}},
				{"o": "Köyün dışına et bırakalım", "fl": "dost", "log": "Kara Pençe'ye köyün dışında pay ayırdık.", "tk": {"t": "c", "c": "hunt", "n": 3, "n2": "Aslanın payı için 3 av getir"}}]},
		{"t": "Boş çukur", "sc": "s_tuzak",
			"d": "Çukurların çevresinde dolaşmış ama hiçbirine basmamış. En yaşlı avcı başını salladı: \"Bizi bizden iyi tanıyor. Onu inine kadar sürmek gerek.\"",
			"o": [
				{"o": "Ateşle sürelim", "pay": {"w": 40}, "log": "Kara Pençe'yi ateşle dağa sürdük.", "tk": {"t": "yer", "l": "in", "n": "Avcıları inin ağzına gönder"}},
				{"o": "Sabırla izleyelim", "mood": [-2, 3], "log": "Günlerce pusuda bekledik.", "tk": {"t": "yer", "l": "in", "n": "Avcıları inin ağzına gönder"}}],
			"v": {"dost": {"t": "Yaralı yavru", "sc": "s_yavru", "d": "Kara Pençe eti alıp gitti, köye yaklaşmadı. Bugün toplayıcılar yavrularından birini kayaların arasına sıkışmış buldu. Ağlıyor; anası uzakta olamaz."}},
			"ov": {"dost": [
				{"o": "Kurtarıp inine götürelim", "cult": 6, "log": "Yaralı yavruyu kurtardık.", "tk": {"t": "yer", "l": "in", "n": "Yavruyu inine götür"}},
				{"o": "Yarasını saralım, sonra götürelim", "pay": {"f": 15}, "cult": 10, "log": "Yavruyu köyde iyileştirdik.", "tk": {"t": "yer", "l": "in", "n": "Yavruyu inine götür"}}]}},
		{"t": "İnin ağzında", "sc": "s_in",
			"d": "Yaşlı aslan inin ağzında dikildi. Arkasında yavruları var, kaçmıyor. {u} mızrağını kaldırdı ve herkese baktı. Karar senin.",
			"o": [
				{"o": "Avı bitirin", "fl": "post", "log": "Kara Pençe inin ağzında son kez kükredi.", "tk": {"t": "c", "c": "hunt", "n": 4, "n2": "Avcılar ustalaşsın: 4 av getir"}},
				{"o": "Mızrakları indirin", "fl": "bagis", "cult": 12, "log": "Son anda mızrakları indirdik, Kara Pençe'yi bağışladık.", "tk": {"t": "cult", "n": 50, "n2": "Bu geceyi duvarlara çiz: 50 kültür kazan"}}],
			"v": {"dost": {"d": "Yavru koşup anasına sokuldu. Yaşlı aslan kafileye uzun uzun baktı. Kimse kıpırdamadı. Sonra başını çevirdi ve inine girdi. {u} fısıldadı: \"Bizi tanıdı.\""}},
			"ov": {"dost": [
				{"o": "Payını her yıl bırakalım", "fl": "bagis", "log": "Kara Pençe'ye her yıl pay bırakmaya söz verdik.", "tk": {"t": "c", "c": "hunt", "n": 3, "n2": "Söz verilen pay: 3 av getir"}},
				{"o": "Bu geceyi duvarlara çizelim", "fl": "bagis", "log": "Aslanla karşılaştığımız geceyi duvarlara çizdik.", "tk": {"t": "cult", "n": 50, "n2": "Duvar resimleri için 50 kültür kazan"}}]}},
		{"t": "Sessiz bekçi", "sc": "s_bekci", "son": true,
			"d": "Kışın ilk kurt sürüsü köye yaklaştı. Karanlıktan o eski kükreme geldi ve kurtlar dağıldı. Kara Pençe artık bizim sınırımızda dolaşıyor.",
			"v": {"post": {"t": "Kara Pençe'nin postu", "sc": "s_post", "d": "Büyük kara post av kulübesine asıldı. Gençler ona dokunmadan ava çıkmıyor. Yavruları da {u} dağın ötesine kendi eliyle bıraktı."}},
			"o": [{"o": "Karanlığa bir pay et bırakın", "cult": 25, "kp": 3, "mood": [6, 6], "perk": "bekci", "mark": "in", "log": "Kara Pençe sınırımızın sessiz bekçisi oldu. Kurtlar daha seyrek geliyor."}],
			"ov": {"post": [{"o": "Avcıların şarkısını söyleyin", "cult": 20, "kp": 3, "mood": [6, 6], "st": {"h": 8, "b": 6}, "perk": "avci", "log": "Kara Pençe'nin postu avcılara güç veriyor."}]}}]},

	{"k": "el", "age": 1, "n": "El izleri", "ch": [
		{"t": "Duvardaki eller", "sc": "s_el",
			"d": "{c} oynarken kayaların arasında bir oyuk bulmuş. Duvarı yüzlerce kırmızı el iziyle dolu. En alttaki küçük elin serçe parmağı yok. {y} duyunca elini arkasına sakladı: onun da yok.",
			"o": [
				{"o": "Meşale yakıp içeri girelim", "log": "El izleriyle dolu oyuğu aramaya çıktık.", "tk": {"t": "yer", "l": "elmagara", "n": "El izli mağaraya kafile gönder"}},
				{"o": "Eskilerin yerine dokunmayalım", "end": true, "cult": 8, "log": "Mağaranın ağzına taş dizip eskileri rahat bıraktık."}]},
		{"t": "Boyanın anlattığı", "sc": "x_ruya",
			"d": "Meşale ışığında resimler sıraya girdi: önce bir köy, sonra kabaran bir ırmak, kaçan insanlar, en sonda üstünde filiz çizili bir taş. {y} titreyen elini küçük izin üstüne koydu. Tam oturdu.",
			"o": [
				{"o": "Filizli taşı arayalım", "fl": "tas", "log": "Mağaradaki filizli taşın peşine düştük.", "tk": {"t": "yer", "l": "filiz", "n": "Filizli taşa kafile gönder"}},
				{"o": "Önce biz de elimizi basalım", "fl": "iz", "log": "Eskilerin yanına kendi el izlerimizi bastık.", "tk": {"t": "cult", "n": 40, "n2": "El izleri için 40 kültür kazan"}}]},
		{"t": "Taşın altı", "sc": "h_tohum",
			"d": "Filizli taşın altından ağzı kille sıvanmış bir çömlek çıktı, içi tohum dolu. Kilin üstünde küçük bir el izi daha var. Bunu saklayan, bir gün bulunmasını istemiş.",
			"v": {"iz": {"d": "Boyamız kuruyunca {c} bağırdı: eski ellerin hepsi aynı yöne bakıyor! O yönde filiz çizili bir taş, altında da ağzı kille sıvanmış bir çömlek vardı. İçi tohum dolu."}},
			"o": [
				{"o": "Tohumu kendi tarlamıza ekelim", "fl": "ek", "log": "Eskilerin tohumunu tarlamıza ektik.", "tk": {"t": "c", "c": "harvest", "n": 3, "n2": "Eskilerin tohumuyla 3 hasat kaldır"}},
				{"o": "Yarısını komşulara verelim", "fl": "pay", "rel": 8, "log": "Eskilerin tohumunu komşu ocaklarla paylaştık.", "tk": {"t": "st", "r": "f", "n": 100, "n2": "Tohum şöleni için 100 yiyecek ayır"}}]},
		{"t": "Eksik parmak", "sc": "anlatici",
			"d": "{y} sonunda anlattı: \"Irmak taştığı gece anam beni bu mağaradan sırtında çıkardı. Parmağımı o gece kaybettim. Bana hep 'iz bırak ki geri dönebilesin' derdi.\" Ateşin başında kimse konuşmadı.",
			"o": [
				{"o": "Mağarayı yeniden boyayalım", "fl": "boya", "log": "Solmuş el izlerini aşı boyasıyla tazeledik.", "tk": {"t": "cult", "n": 60, "n2": "Aşı boyası şarkıları: 60 kültür kazan"}},
				{"o": "Anasının adına taş dizelim", "fl": "ana", "log": "Mağaranın ağzına anaların taşını diktik.", "tk": {"t": "st", "r": "s", "n": 90, "n2": "Anaların taşı için 90 taş ayır"}}]},
		{"t": "Yeni eller", "sc": "s_el2", "son": true,
			"d": "Bütün köy mağarada toplandı. En yaşlısından en küçüğüne herkes elini boyaya batırıp duvara bastı. {y} sona kaldı; kendi izini anasının izinin yanına koydu.",
			"v": {"pay": {"d": "Bütün köy mağarada toplandı, tohum verdiğimiz komşular da geldi. Herkes elini duvara bastı; artık orada üç ocağın eli var. {y} kendi izini anasının izinin yanına koydu."}},
			"o": [{"o": "Doğan her çocuğun elini de basalım", "cult": 30, "kp": 4, "mood": [8, 6], "perk": "el", "mark": "elmagara", "log": "Her doğan çocuğun eli mağaranın duvarına basılıyor. Kimse unutulmuyor."}]}]},

	{"k": "halka", "age": 2, "n": "Taş halka", "ch": [
		{"t": "Gölgenin yolu", "sc": "s_golge",
			"d": "{c} dikili taşın gölgesine her sabah bir çakıl koymuş. Çakıllar yıl boyunca aynı yayı çizip geri dönmüş. Şaman heyecanlandı: \"Güneşin bir yolu varsa bir evi de olmalı.\"",
			"o": [
				{"o": "Güneşe taştan bir ev kuralım", "log": "Güneş için taştan bir halka kurmaya karar verdik.", "tk": {"t": "yer", "l": "kazik", "n": "Halkanın yerini kazıklarla işaretle"}},
				{"o": "Taşlar tarlada işe yarar", "end": true, "st": {"s": 40}, "log": "Halkadan vazgeçtik, taşları tarlaya taşıdık."}]},
		{"t": "Hangi taş?", "sc": "s_kazik",
			"d": "Kazıklar çakıldı, ipler gerildi. Şimdi taş gerek. Yakındaki gri kaya bol. Ama {y} çocukken uzak bir yamaçta vurunca çınlayan mavi taşlar gördüğünü söylüyor.",
			"o": [
				{"o": "Yakındaki gri kaya yeter", "fl": "gri", "log": "Halka için gri kayaları seçtik.", "tk": {"t": "st", "r": "s", "n": 220, "n2": "Halka için 220 taş ayır"}},
				{"o": "Çınlayan mavi taşları bulalım", "fl": "mavi", "log": "Uzak yamaçtaki mavi taşların peşine düştük.", "tk": {"t": "yer", "l": "tasocak", "n": "Mavi taş yamacına kafile gönder"}}]},
		{"t": "Yürüyen taşlar", "sc": "s_tasima",
			"d": "Taşların en küçüğü bile on kişiden ağır. Ustalar kızak ve yağlı kütük istiyor. Gençler ise omuz omuza verip çekmek istiyor, şarkısını bile yapmışlar.",
			"o": [
				{"o": "Kızak ve kütük yapın", "pay": {"w": 90}, "log": "Taşları kızaklarla yürüttük.", "tk": {"t": "st", "r": "s", "n": 240, "n2": "Dolgu için 240 taş ayır"}},
				{"o": "Hep birlikte çekelim", "mood": [-3, 4], "cult": 15, "fl": "omuz", "log": "Taşları şarkı söyleyerek omuz omuza çektik.", "tk": {"t": "cult", "n": 80, "n2": "Taş çekme şarkıları: 80 kültür kazan"}}]},
		{"t": "Meraklı komşular", "sc": "elci",
			"d": "Taşların yürüdüğünü duyan uzak ocaklardan insanlar geldi. Kimi ip getirmiş kimi yiyecek. Biri sordu: \"Güneş hepimize doğuyor. Bizim de bir taşımız olabilir mi?\"",
			"o": [
				{"o": "Halka herkesindir", "fl": "acik", "rel": 12, "log": "Halkaya bütün komşular birer taş koydu.", "tk": {"t": "c", "c": "rit", "n": 2, "n2": "Halkada 2 ritüel yap"}},
				{"o": "Bu halka soyumuzundur", "fl": "kapali", "cult": 40, "log": "Halkayı yalnız kendi soyumuz için diktik.", "tk": {"t": "c", "c": "rit", "n": 2, "n2": "Halkada 2 ritüel yap"}}]},
		{"t": "İlk ışık", "sc": "s_halka", "son": true,
			"d": "Yılın en uzun gününde herkes karanlıkta bekledi. Güneş tam iki taşın arasından doğdu, ışığı ortadaki sunağa düştü. {c} fısıldadı: \"Eve geldi.\"",
			"v": {"mavi": {"d": "Yılın en uzun gününde herkes karanlıkta bekledi. Güneş tam iki taşın arasından doğdu; ısınan mavi taşlar tek tek çınladı. {c} fısıldadı: \"Eve geldi.\""}},
			"o": [{"o": "Güneşi selamlayın", "cult": 60, "kp": 5, "mood": [10, 8], "perk": "halka", "mark": "halka", "log": "Taş halka tamamlandı. Her gün kültür veriyor."}],
			"ov": {"mavi": [{"o": "Taşların şarkısını dinleyin", "cult": 90, "kp": 5, "mood": [10, 8], "perk": "halkam", "mark": "halka", "log": "Çınlayan taş halka tamamlandı. Her gün bol kültür veriyor."}]}}]},

	{"k": "buz", "age": 2, "n": "Eriyen buz", "ch": [
		{"t": "Yaz ortasında soğuk su", "sc": "s_dere",
			"d": "Yazın ortasında dere buz gibi ve bulanık akıyor. Sucular suyun her gün bir parmak yükseldiğini söylüyor. {y} dağa baktı: \"Koca kış eriyor.\"",
			"o": [
				{"o": "Suyun başına gidelim", "log": "Soğuk suyun kaynağını aramaya çıktık.", "tk": {"t": "yer", "l": "buz", "n": "Buz duvarına kafile gönder"}},
				{"o": "Dere yolunu bilir", "end": true, "mood": [2, 2], "log": "Yükselen suyu kendi hâline bıraktık."}]},
		{"t": "Buzun ardındaki göl", "sc": "s_buz",
			"d": "Vadinin başında dev bir buz duvarı var. Ardında ucu görünmeyen bir göl birikmiş, duvar çatırdıyor. Bir gün yıkılacak ve bütün o su vadiye inecek.",
			"o": [
				{"o": "Suya yeni bir yol kazalım", "fl": "kanal", "log": "Suyu köyden uzağa çevirmek için kanal kazdık.", "tk": {"t": "st", "r": "w", "n": 240, "n2": "Kanal desteği için 240 odun ayır"}},
				{"o": "Erzakı yükseğe taşıyalım", "fl": "ambar", "log": "Erzakı yüksekteki yeni depoya taşıdık.", "tk": {"t": "b", "b": "store", "n": 1, "n2": "Yeni bir depo kur"}}]},
		{"t": "Çatırtı", "sc": "s_buz",
			"d": "Gece dağdan gök gürültüsü gibi bir ses geldi ama gökte bulut yoktu. Buz duvarı yerinden oynadı. Zaman azalıyor, köy korku içinde.",
			"o": [
				{"o": "Herkes işe koşsun", "mood": [-4, 4], "log": "Gece gündüz çalıştık.", "tk": {"t": "st", "r": "s", "n": 240, "n2": "Set için 240 taş ayır"}},
				{"o": "Dağın ruhunu yatıştıralım", "cult": 10, "log": "Dağın ruhu için törenler yaptık.", "tk": {"t": "c", "c": "rit", "n": 2, "n2": "Dağ için 2 ritüel yap"}}]},
		{"t": "Su geliyor", "sc": "s_sel",
			"d": "Duvar şafakta yıkıldı. Kahverengi bir dağ gibi gelen su bizim yatağımıza döndü ve köyün yanından gürleyerek geçti. Kimsenin burnu kanamadı. Şimdi vadide yeni bir göl var.",
			"v": {"ambar": {"d": "Duvar şafakta yıkıldı. Su vadiyi bastı ama erzak yüksekteydi, herkes tepeye yetişti. Sular çekilince geride kapkara, yumuşacık bir toprak kaldı."}},
			"o": [
				{"o": "Balçığı tarlalara serelim", "fl": "toprak", "log": "Selin getirdiği kara toprağı tarlalara serdik.", "tk": {"t": "c", "c": "harvest", "n": 6, "n2": "Kara topraktan 6 hasat kaldır"}},
				{"o": "Yeni göle balık bırakalım", "fl": "gol", "log": "Yeni göle ağlarla balık taşıdık.", "tk": {"t": "c", "c": "fish", "n": 30, "n2": "Yeni gölde 30 balık tut"}}]},
		{"t": "Yeni toprak", "sc": "g_bolluk", "son": true,
			"d": "Buz geride çıplak bir vadi bırakmıştı. Bu bahar orada ilk otlar bitti. {y} kara toprağı avucunda ufaladı: \"Kış, borcunu ödedi.\"",
			"v": {"gol": {"t": "Yeni göl", "sc": "x_balik", "d": "Bu bahar yeni göl balıkla kaynıyor. Turnalar bile yolunu değiştirip kıyısına kondu. {y} güldü: \"Kış, borcunu ödedi.\""}},
			"o": [{"o": "Toprağa teşekkür edin", "cult": 50, "kp": 5, "mood": [8, 6], "perk": "bereket", "mark": "buz", "log": "Kara toprak tarlalarımızı bereketlendirdi."}],
			"ov": {"gol": [{"o": "Suya teşekkür edin", "cult": 50, "kp": 5, "mood": [8, 6], "perk": "gol", "mark": "buz", "log": "Buzun bıraktığı göl balıkla doldu."}]}}]},

	{"k": "coban", "age": 2, "n": "Sessiz çoban", "ch": [
		{"t": "Sırttaki kaval", "sc": "s_coban",
			"d": "Alacakaranlıkta sırtın üstünden bir kaval sesi geldi. Yanında yirmi keçiyle bir genç köyün dışında durdu. Kim olduğunu sorduk, nereden geldiğini sorduk. Yanıt vermedi, yalnız çaldı.",
			"o": [
				{"o": "Ateşe çağıralım", "log": "Konuşmayan çobanı ateşimize çağırdık.", "tk": {"t": "st", "r": "f", "n": 90, "n2": "Çoban ve sürüsü için 90 yiyecek ayır"}},
				{"o": "Yoluna gitsin", "end": true, "cult": 6, "log": "Sessiz çoban sabah olmadan gitti, ezgisi köyde kaldı."}]},
		{"t": "Konuşan ezgiler", "sc": "anlatici",
			"d": "Günlerdir tek söz etmedi ama {c} fark etti: her ezgi bir şey söylüyor. Biri su, biri kurt, biri ana demek. Dün gece sabaha kadar aynısını çaldı: kurt, kurt, ana.",
			"o": [
				{"o": "Geldiği yere gidelim", "fl": "git", "log": "Sessiz çobanın geldiği yere kafile yolladık.", "tk": {"t": "yer", "l": "agilyeri", "n": "Sırtın ardına kafile gönder"}},
				{"o": "Ezgilerin dilini öğrenelim", "fl": "dil", "log": "Çocuklar çobanın ezgilerini tek tek öğrendi.", "tk": {"t": "cult", "n": 70, "n2": "Ezgileri öğrenirken 70 kültür kazan"}}]},
		{"t": "Adı Alaz", "sc": "s_coban2",
			"d": "Öğrendiğimiz ezgilerle sorduk, o da çalarak anlattı. Adı Alaz. Kurtlar ağılı basmış; anası \"sürüyü kurtar\" deyip onu yollamış. Üç gün arkasına bakmadan yürümüş.",
			"v": {"git": {"t": "Yıkık ağıl", "sc": "s_ocakizi", "d": "Kafile sırtın ardında yıkılmış bir ağıl buldu, kapısında kırık bir kaval asılıydı: anasının kavalı. Genç onu görünce ilk kez ağladı. Kavalın üstüne bir ad kazınmıştı: Alaz."}},
			"o": [
				{"o": "Sürüsüne bizde ağıl yapalım", "fl": "agil", "log": "Alaz'ın keçilerine köyde yer açtık.", "tk": {"t": "b", "b": "pen", "n": 1, "n2": "Alaz'ın sürüsü için ağıl kur", "alt": {"t": "st", "r": "w", "n": 150, "n2": "Ağıl için 150 odun ayır"}}},
				{"o": "Kurtların peşine düşelim", "fl": "kurt", "log": "Alaz'ın kurtlarına karşı ava çıktık.", "tk": {"t": "c", "c": "hunt", "n": 5, "n2": "Kurtların yolunu kesmek için 5 av yap"}}]},
		{"t": "Kurt gecesi", "sc": "s_kurtgece",
			"d": "Kurtlar kokuyu alıp geldi. Alaz çitin önüne çıktı ve o ezgiyi çaldı. Keçiler tek ses çıkarmadan dizildi. Kurtlar uzun uzun dinledi, sonra dönüp gitti. Kimse nefes almıyordu.",
			"o": [
				{"o": "Bu ezgiyi çocuklara öğretsin", "fl": "ders", "log": "Alaz kurt ezgisini çocuklara öğretti.", "tk": {"t": "cult", "n": 90, "n2": "Kurt ezgisi: 90 kültür kazan"}},
				{"o": "Her gece bir ateş yakıp dinleyelim", "fl": "ates", "mood": [3, 4], "log": "Geceleri ağılın yanında ateş yakıp Alaz'ı dinledik.", "tk": {"t": "st", "r": "w", "n": 170, "n2": "Ağıl ateşi için 170 odun ayır"}}]},
		{"t": "İlk söz", "sc": "s_coban3", "son": true,
			"d": "Bir sabah {c} kavalı ters tutup üfledi. Çıkan sese bütün köy güldü. Alaz da güldü ve herkesin duyduğu ilk sözünü söyledi: \"Öyle değil. Bak.\"",
			"o": [
				{"o": "Kal, çobanımız ol", "cult": 40, "kp": 4, "mood": [9, 7], "pop": 1, "ad": "Alaz", "popy": "Sürüsüyle geldi, köyün çobanı oldu.", "perk": "coban", "log": "Alaz köyde kaldı. Sürülerimiz artık onun kavalıyla yürüyor."},
				{"o": "Yol senin, kapımız açık", "cult": 70, "kp": 6, "mood": [6, 6], "perk": "gezgin", "log": "Alaz sürüsüyle yola çıktı. Her mevsim uğrayıp yün ve peynir bırakıyor."}]}]},

	{"k": "yesil", "age": 3, "n": "Yeşil alev", "ch": [
		{"t": "Yeşil alev", "sc": "s_yesil",
			"d": "{c} ateşe bir taş attı ve alev yeşile döndü. Sabah külün içinde parmak kadar, güneş renginde bir damla vardı: bakır! Hem de tüccarın getirdiğinden parlak.",
			"o": [
				{"o": "Bu taşı nereden buldun?", "log": "Yeşil alevli taşın geldiği yeri aramaya çıktık.", "tk": {"t": "yer", "l": "damar", "n": "Yeşil taş yamacına kafile gönder"}},
				{"o": "Damlayı saklayalım, yeter", "end": true, "st": {"cu": 2}, "log": "Yeşil alevin peşine düşmedik, bakır damlasını sakladık."}]},
		{"t": "Dağın karnı", "sc": "s_damar",
			"d": "Yamaçta kol kalınlığında yeşil bir damar var ve dağın içine iniyor. İçerisi dar ve karanlık. {u} çıraklarına bakıp düşünüyor.",
			"o": [
				{"o": "Destek dikip derine inelim", "fl": "derin", "log": "Dağın içine ahşap destekli bir galeri açtık.", "tk": {"t": "st", "r": "w", "n": 320, "n2": "Galeri desteği için 320 odun ayır"}},
				{"o": "Yüzeyden sabırla toplayalım", "fl": "yuzey", "log": "Damarı yüzeyden, acele etmeden işledik.", "tk": {"t": "st", "r": "s", "n": 320, "n2": "Yamacı açmak için 320 taş taşı"}}]},
		{"t": "Yabancı dökümcü", "sc": "x_usta",
			"d": "Uzak bir ülkeden Daru adında yaşlı bir dökümcü geldi. Elleri yanık izi dolu. \"Taşınız iyi, ocağınız kötü\" dedi. \"Beni kış boyu doyurun, bildiğimi öğreteyim.\"",
			"v": {"derin": {"t": "Göçük", "sc": "s_goc", "d": "Galeride bir gürültü koptu, içeride iki çırak kaldı. Tam o sırada yoldan geçen Daru adlı yaşlı bir dökümcü sepetini attı ve kazmaya koştu. Çıraklar kurtuldu; Daru kalıp bildiğini öğretmek istiyor."}},
			"o": [
				{"o": "Kış boyu soframız onun", "pay": {"f": 80}, "fl": "daru", "mood": [3, 4], "log": "Daru kış boyu ocağımızda kaldı.", "tk": {"t": "cult", "n": 150, "n2": "Daru'nun öğrettikleri: 150 kültür kazan"}},
				{"o": "Çalışan doyar, bizimle taş taşısın", "log": "Daru bizimle omuz omuza çalıştı.", "tk": {"t": "st", "r": "s", "n": 340, "n2": "Yeni ocak için 340 taş ayır"}}]},
		{"t": "Ustanın sırrı", "sc": "s_daru",
			"d": "Daru hastalandı. {u} başucunda oturuyor. Yaşlı adam son sırrını fısıldadı: ocağa üflenen havanın yolu. \"Bunu saklarsanız zengin olursunuz. Paylaşırsanız hatırlanırsınız.\"",
			"o": [
				{"o": "Bütün komşulara öğretelim", "fl": "paylas", "rel": 15, "log": "Daru'nun sırrını bütün komşularla paylaştık.", "tk": {"t": "c", "c": "rit", "n": 3, "n2": "Daru'nun anısına 3 ritüel yap"}},
				{"o": "Sır bizim ocağımızda kalsın", "fl": "sakla", "log": "Daru'nun sırrını kendimize sakladık.", "tk": {"t": "st", "r": "w", "n": 360, "n2": "Büyük ocak için 360 odun ayır"}}]},
		{"t": "Daru'nun ocağı", "sc": "s_daru2", "son": true,
			"d": "Bahar geldi, Daru'nun ocağı ilk kez yandı. Alev önce yeşil, sonra beyaz oldu. Çıraklar kalıba dökülen bakırı görünce sustu. Ustanın el izi hâlâ ocağın kilinde duruyor.",
			"o": [{"o": "İlk baltaya adını verin", "cult": 80, "kp": 6, "mood": [8, 6], "st": {"cu": 6, "t": 6}, "perk": "dokum", "mark": "damar", "log": "Daru'nun sırrı bizde kaldı. Bütün ustalar biraz daha hızlı çalışıyor."}],
			"ov": {"paylas": [{"o": "İlk baltaya adını verin", "cult": 120, "kp": 6, "mood": [8, 6], "st": {"cu": 4, "t": 4}, "perk": "yol", "mark": "damar", "log": "Daru'nun öğrettiği komşular bize ara sıra bakır yolluyor."}]}}]},

	{"k": "deniz", "age": 3, "n": "Büyük su", "ch": [
		{"t": "Uğuldayan kabuk", "sc": "s_kabuk",
			"d": "Tüccar giderken {c} için küçük bir kabuk bıraktı. Kulağa tutunca içinden hiç susmayan bir su sesi geliyor. \"Akarsuyun bittiği yerden\" demiş. Kimse akarsuyun bittiğini duymamıştı.",
			"o": [
				{"o": "O suyu görmeye gidelim", "log": "Akarsuyun bittiği yeri görmeye karar verdik.", "tk": {"t": "st", "r": "w", "n": 300, "n2": "Büyük sal için 300 odun ayır"}},
				{"o": "Kabuk çocuğun oyuncağı olsun", "end": true, "mood": [3, 3], "log": "Kabuğu çocuklara bıraktık, yola çıkmadık."}]},
		{"t": "Kim gidecek?", "sc": "s_sal",
			"d": "Sal suyun kenarında hazır, direğine çizgili bir bez gerildi. Gençler hazırlanmaya başladı bile. Ustalar ise akıntıyı bilen biri olmadan gitmenin delilik olduğunu söylüyor.",
			"o": [
				{"o": "Gençler gitsin, dünya onların", "fl": "genc", "mood": [3, 3], "log": "Büyük suya gençleri yolladık.", "tk": {"t": "st", "r": "f", "n": 220, "n2": "Yol azığı için 220 yiyecek ayır"}},
				{"o": "Ustalar gitsin, geri dönsünler", "fl": "usta", "log": "Büyük suya deneyimli ustaları yolladık.", "tk": {"t": "st", "r": "f", "n": 220, "n2": "Yol azığı için 220 yiyecek ayır"}}]},
		{"t": "Yola çıkış", "sc": "s_sal",
			"d": "Azık sala yüklendi. Bütün köy yolcularla birlikte suya kadar yürümek istiyor. {y} hepsinin alnına aşı boyası sürdü ki su onları tanısın.",
			"o": [
				{"o": "Hep birlikte uğurlayalım", "cult": 15, "log": "Yolcuları bütün köy uğurladı.", "tk": {"t": "yer", "l": "sal", "n": "Yolcuları salın yanına götür"}},
				{"o": "Şafakta sessizce gitsinler", "kp": 2, "log": "Yolcular şafakta sessizce yola çıktı.", "tk": {"t": "yer", "l": "sal", "n": "Yolcuları salın yanına götür"}}]},
		{"t": "Haber yok", "sc": "s_bekleyis", "gun": 14,
			"d": "On dört gün geçti, akarsudan yalnız boş dallar geliyor. Yolcuların çocukları her akşam kıyıya iniyor. Köy umudunu diri tutmak istiyor.",
			"o": [
				{"o": "Kıyıda her gece ateş yakalım", "pay": {"w": 100}, "fl": "ates", "log": "Dönüş yolunu bulsunlar diye kıyıda ateş yaktık.", "tk": {"t": "cult", "n": 120, "n2": "Kıyı şarkıları: 120 kültür kazan"}},
				{"o": "Ruhlara seslenelim", "log": "Yolcular için ritüeller yaptık.", "tk": {"t": "c", "c": "rit", "n": 3, "n2": "Yolcular için 3 ritüel yap"}}]},
		{"t": "Denizi görenler", "sc": "s_donus", "son": true,
			"d": "Sal akşamüstü göründü, hepsi üstünde! Yüzleri tuzdan bembeyaz. Bir suyun gökle birleştiğini, balıkların kulübeden büyük olduğunu anlattılar. Kimse inanmadı, herkes dinledi.",
			"v": {"genc": {"d": "Sal akşamüstü göründü, hepsi üstünde! Giden gençler başka insanlar olmuş. Bir suyun gökle birleştiğini, balıkların kulübeden büyük olduğunu anlattılar. Kimse inanmadı, herkes dinledi."}},
			"o": [
				{"o": "Her kış anlatsınlar", "cult": 100, "kp": 10, "mood": [8, 6], "perk": "deniz", "mark": "sal", "log": "Denizi görenler her gün yeni bir şey anlatıyor. Kültürümüz büyüyor."},
				{"o": "Kabukları herkese dağıtın", "cult": 60, "kp": 4, "mood": [12, 10], "perk": "kabuk", "mark": "sal", "log": "Herkesin boynunda bir deniz kabuğu var. Köy daha neşeli."}]}]},

	{"k": "kehribar", "age": 3, "n": "Güneş taşı", "ch": [
		{"t": "Boş araba", "sc": "s_araba",
			"d": "Çayırda bir tüccar arabası duruyor. Yükü yerinde ama öküzü yok, insanı yok. Tekerleğin altından bal renginde bir taş çıktı; içinde kanatları açık bir sinek uyuyor.",
			"o": [
				{"o": "Sahibini arayalım", "log": "Boş arabanın sahibini aramaya çıktık.", "tk": {"t": "yer", "l": "araba", "n": "Boş arabaya kafile gönder"}},
				{"o": "Yükü alıp köye dönelim", "end": true, "st": {"h": 10, "fl": 4}, "rel": -6, "mood": [-3, 4], "log": "Sahipsiz arabanın yükünü aldık. Kimse bununla övünmedi."}]},
		{"t": "İki iz", "sc": "s_izler",
			"d": "Arabadan iki iz çıkıyor. Biri koşan ayaklar, ormana giriyor. Öteki on kişinin ağır adımları, tepeye çıkıyor. {u} toprağı yokladı: ikisi de üç günlük.",
			"o": [
				{"o": "Koşanın izini sürelim", "fl": "orman", "log": "Ormana kaçan ayak izlerinin peşine düştük.", "tk": {"t": "c", "c": "hunt", "n": 4, "n2": "Ormanı tararken 4 av getir"}},
				{"o": "Tepeyi uzaktan gözleyelim", "fl": "tepe", "log": "Tepedekileri günlerce uzaktan gözledik.", "tk": {"t": "st", "r": "w", "n": 220, "n2": "Gözcü ateşleri için 220 odun ayır"}}]},
		{"t": "Ağaçtaki tüccar", "sc": "s_haydut",
			"d": "Tüccar Miro'yu bir meşenin tepesinde bulduk, aç ve öfkeliydi. \"Güneş taşı taşıyanı soyuyorlar\" dedi, sonra sesi kısıldı: \"Kızım onların elinde.\"",
			"v": {"tepe": {"t": "Tepedeki kamp", "d": "Tepede bir haydut kampı var: on adam, köşede eli bağlı bir kız. Dönüşte yolda babası Miro'ya rastladık. \"Güneş taşımızı istiyorlar\" dedi. \"Kızım onların elinde.\""}},
			"o": [
				{"o": "Kızı yiyecekle geri alalım", "fl": "takas", "log": "Miro'nun kızı için haydutlarla pazarlık ettik.", "tk": {"t": "st", "r": "f", "n": 260, "n2": "Kurtulmalık olarak 260 yiyecek ayır"}},
				{"o": "Gece kampı basalım", "fl": "baskin", "mood": [-2, 3], "log": "Haydut kampını gece bastık.", "tk": {"t": "yer", "l": "haydut", "n": "Haydut kampına kafile gönder"}}]},
		{"t": "Avuçtaki ışık", "sc": "s_kehribar",
			"d": "Kız sağ salim köyde. Avucunu açtı: içinde yumruk kadar bir güneş taşı var. \"Bunun için peşimizdeydiler\" dedi. \"Fırtınadan sonra kuzey kıyısına vuruyor. Arabamız olsa yine gideriz.\"",
			"v": {"baskin": {"d": "Kampı ses çıkarmadan bastık, haydutlar silahlarını bırakıp kaçtı. Kız avucunu açtı: içinde yumruk kadar bir güneş taşı. \"Bunu hiç bulamadılar\" dedi gülerek. \"Arabamız olsa kıyıya yine gideriz.\""}},
			"o": [
				{"o": "Arabanızı onaralım, borcunuz yok", "fl": "borcsuz", "rel": 6, "log": "Miro'nun arabasını karşılıksız onardık.", "tk": {"t": "st", "r": "w", "n": 260, "n2": "Miro'nun arabası için 260 odun ayır"}},
				{"o": "Onarırız ama payımızı isteriz", "fl": "pay", "log": "Arabayı onardık, güneş taşlarından pay istedik.", "tk": {"t": "st", "r": "w", "n": 260, "n2": "Miro'nun arabası için 260 odun ayır"}}]},
		{"t": "Güneş taşı yolu", "sc": "s_araba2", "son": true,
			"d": "Araba yeniden yola çıktı. Miro giderken köyün girişine bir direk dikti, tepesine bir güneş taşı bağladı. \"Bunu gören tüccar bilsin\" dedi. \"Burada insan var.\"",
			"v": {"pay": {"d": "Araba yeniden yola çıktı. Miro payımızı sayıp bıraktı, elini uzatmadan gitti. Kızı ise dönüp baktı ve avucundaki son taşı çocuklara attı."}},
			"o": [{"o": "Yolunuz açık olsun", "cult": 70, "kp": 9, "mood": [9, 7], "perk": "kehribar", "mark": "araba", "log": "Tüccarlar güneş taşı asılı direği biliyor. Köye daha sık uğruyorlar."}],
			"ov": {"pay": [{"o": "Taşları kapıların üstüne asalım", "cult": 110, "kp": 6, "mood": [6, 6], "perk": "gunes", "mark": "araba", "log": "Kapıların üstünde güneş taşları parlıyor. Her gün kültür veriyor."}]}}]},

	{"k": "dag", "age": 4, "n": "Uyanan dağ", "ch": [
		{"t": "Ilık dere", "sc": "s_dag",
			"d": "Dere günlerdir ılık akıyor, balıklar yüzeye vuruyor. Geceleri uzaktaki dağın tepesi kızarıyor. {y} dedesinden duymuş: \"Dağ uyanınca gök kararır, tarla susar.\"",
			"o": [
				{"o": "Dağa gözcü yollayalım", "log": "Uyanan dağa gözcü yolladık.", "tk": {"t": "yer", "l": "dag", "n": "Dağın eteğine kafile gönder"}},
				{"o": "Dağlar insanla uğraşmaz", "end": true, "mood": [-4, 5], "log": "Dağı kendi hâline bıraktık. Haftalarca kül kokusuyla uyuduk."}]},
		{"t": "Dağın nefesi", "sc": "s_dag2",
			"d": "Yamaçta toprak ayak yakıyor, çatlaklardan çürük yumurta kokan duman çıkıyor. {u} kulağını dağa dayadı. \"İçinde bir şey yürüyor\" dedi. \"Az vaktimiz var.\"",
			"o": [
				{"o": "Çatıları destekleyip kalalım", "fl": "kal", "log": "Kül yağmuruna karşı çatıları destekledik.", "tk": {"t": "st", "r": "w", "n": 420, "n2": "Çatı desteği için 420 odun ayır"}},
				{"o": "Çocuklarla yaşlıları uzağa alalım", "fl": "goc", "mood": [-4, 5], "log": "Çocuklarla yaşlıları kül yağmayan bir vadiye götürdük.", "tk": {"t": "st", "r": "f", "n": 380, "n2": "Vadidekiler için 380 yiyecek ayır"}}]},
		{"t": "Kara kar", "sc": "s_kul",
			"d": "Öğle vakti gök karardı. Kar gibi kül yağdı, çatılar inledi ama dayandı. {c} avucuna alıp üfledi: \"Kar bu, ama kuru.\" Kimse gülmedi. Tarlalar gri bir örtünün altında.",
			"v": {"goc": {"d": "Öğle vakti gök karardı, kar gibi kül yağdı. Köyde yalnız sağlam olanlar kaldı; çatıları gece gündüz kürüdüler. Çocuklar uzaktan bakıp soruyor: \"Ev hâlâ orada mı?\" Tarlalar gri."}},
			"o": [
				{"o": "Külü tarlalardan kürüyelim", "fl": "tarla", "log": "Günlerce tarlalardan kül kürüdük.", "tk": {"t": "c", "c": "harvest", "n": 5, "n2": "Külün altından 5 hasat kurtar"}},
				{"o": "Dağ için taş dikip susmasını dileyelim", "fl": "adak", "log": "Dağa dönük taşlar dikip susmasını diledik.", "tk": {"t": "st", "r": "s", "n": 380, "n2": "Dağa dönük taşlar için 380 taş ayır"}}]},
		{"t": "Kül içindekiler", "sc": "s_kul2",
			"d": "Dağın eteğindeki ocaklardan insanlar geliyor, saçları kül beyazı. Aralarında dostlarımız da var, eskiden kavga ettiklerimiz de. İçeri girmiyorlar, köyün kıyısında bekliyorlar.",
			"o": [
				{"o": "Herkese yer var", "pay": {"f": 150}, "fl": "ac", "rel": 12, "mood": [4, 5], "log": "Külden kaçan herkesi köye aldık.", "tk": {"t": "b", "b": "hut", "n": 2, "n2": "Külden gelenler için 2 kulübe kur"}},
				{"o": "Azık verip yola koyalım", "pay": {"f": 80}, "fl": "azik", "log": "Külden kaçanlara azık verip yola koyduk.", "tk": {"t": "cult", "n": 150, "n2": "Gidenlerin ardından: 150 kültür kazan"}}]},
		{"t": "Siyah toprak", "sc": "s_dag3", "son": true,
			"d": "Yağmurlar külü toprağa karıştırdı. İlk ekin diz boyu değil, bel boyu çıktı. Dağ sustu, tepesi yeniden kar tuttu. {y} toprağı avuçlayıp güldü: \"Yaktığı kadar da doyurdu.\"",
			"o": [{"o": "Dağa teşekkür edelim", "cult": 140, "kp": 12, "mood": [9, 8], "perk": "kul", "mark": "dag", "log": "Dağ sustu. Külüyle yumuşayan toprakta tarla işi hızlandı."}],
			"ov": {"ac": [{"o": "Sofrayı bütün ocaklara açalım", "cult": 110, "kp": 10, "mood": [11, 9], "pop": 5, "popy": "Dağın külünden kaçıp geldi, köyde kaldı.", "perk": "kul", "mark": "dag", "log": "Külden gelenler artık bizden. Kara toprak hepimizi doyuruyor."}]}}]},
]

## kalıcı armağanlar: [ad, ne işe yarar]
const PERK := {
	"kardes": ["Kardeş ocak", "5 günde bir armağan yollar"],
	"avci": ["Kara Pençe'nin postu", "avcılar %6 hızlı"],
	"bekci": ["Sessiz bekçi", "kurtlar %25 seyrek gelir"],
	"halka": ["Taş halka", "günde +3 kültür"],
	"halkam": ["Çınlayan taş halka", "günde +5 kültür"],
	"bereket": ["Kara toprak", "tarla işi %6 hızlı"],
	"gol": ["Buzun gölü", "balıkçılar %10 hızlı"],
	"dokum": ["Daru'nun sırrı", "bütün işler %3 hızlı"],
	"yol": ["Daru'nun çırakları", "8 günde bir bakır ve deri yollar"],
	"deniz": ["Denizi görenler", "günde +6 kültür"],
	"kabuk": ["Deniz kabukları", "herkesin keyfi +2"],
	"el": ["El izleri mağarası", "5 günde bir +1 bilgi"],
	"coban": ["Alaz'ın kavalı", "çobanlar %15 hızlı, kurtlar %15 seyrek"],
	"gezgin": ["Alaz'ın yolu", "5 günde bir yün ve yiyecek bırakır"],
	"kehribar": ["Güneş taşı direği", "tüccar kafilesi daha sık uğrar"],
	"gunes": ["Güneş taşları", "günde +4 kültür"],
	"kul": ["Dağın külü", "tarla işi %10 hızlı"],
}
## haritadaki yerler: [ad, çevresinde boş kalacak yarıçap]
const YER := {"ocakizi": ["Sönmüş ocak", 1], "kamp": ["Kardeş ocak", 2], "iz": ["Pençe izleri", 1], "in": ["Kara Pençe'nin ini", 1], "kazik": ["Kazıklı meydan", 2], "halka": ["Taş halka", 2],
	"tasocak": ["Mavi taş yamacı", 1], "buz": ["Buz duvarı", 2], "damar": ["Yeşil taş damarı", 1], "sal": ["Büyük sal", 1],
	"elmagara": ["El izli mağara", 1], "filiz": ["Filizli taş", 1], "agilyeri": ["Yıkık ağıl", 1], "araba": ["Miro'nun arabası", 1], "haydut": ["Haydut kampı", 1], "dag": ["Dumanlı yamaç", 1], "tapinak": ["Ata tapınağı", 2], "yavru": ["Yavru köy", 3]}

static func bos() -> Dictionary:
	return {"k": "", "c": 0, "ph": "", "at": 0, "fl": [], "tk": {}, "site": null, "next": 0, "done": [], "book": [], "perk": [], "eski": {}}

static func bul(k: String) -> Dictionary:
	for s in SAGA:
		if s.k == k:
			return s
	return {}

static func acik(g) -> bool:
	return not (g.scen in ["kosu", "gunluk"]) and not g.over

## bayraklara göre bölüm: metin (v) ve seçenek (ov) değişir
static func bolum(g) -> Dictionary:
	var s := bul(g.saga.k)
	if s.is_empty() or int(g.saga.c) >= s.ch.size():
		return {}
	var b: Dictionary = s.ch[int(g.saga.c)].duplicate()
	for f in b.get("v", {}):
		if g.saga.fl.has(f):
			b.merge(b.v[f], true)
	for f in b.get("ov", {}):
		if g.saga.fl.has(f):
			b.o = b.ov[f]
	return b

static func _kisi(g, tur: String) -> String:
	var best = null
	for v in g.vil:
		if tur == "c" and not v.child or tur != "c" and v.child:
			continue
		if best == null or (tur == "y" and v.age > best.age) or (tur == "u" and g.lvl(v, v.role) > g.lvl(best, best.role)):
			best = v
	return best.name if best != null else {"y": "En yaşlımız", "c": "Küçük bir çocuk", "u": "Ustamız"}[tur]

# ---------------- günlük akış ----------------
static func gun(g) -> void:
	var s: Dictionary = g.saga
	# kalıcı armağanlar
	if s.perk.has("halka"):
		g.cult += 1.5 * g.GU
	if s.perk.has("halkam"):
		g.cult += 2.5 * g.GU
	if s.perk.has("deniz"):
		g.cult += 3.0 * g.GU
	if s.perk.has("kardes") and g.day % g.gs(10) == 0:
		var r := "f" if g.st.f < g.scap() * 0.7 else "h"
		var n := 12 if r == "f" else 4
		g.st[r] += n
		g.toast.emit("Kardeş ocaktan armağan geldi: +%d %s." % [n, "yiyecek" if r == "f" else "deri"], false)
	if s.perk.has("gunes"):
		g.cult += 2.0 * g.GU
	if s.perk.has("el") and g.day % g.gs(10) == g.gs(5):
		g.gain_kp(1, "mağaradaki el izleri")
	if s.perk.has("gezgin") and g.day % g.gs(10) == g.gs(2):
		g.st.yu = int(g.st.get("yu", 0)) + 3
		g.st.f += 12
		g.toast.emit("Alaz sürüsüyle uğradı: +3 yün, +12 yiyecek.", false)
	if s.perk.has("yol") and g.day % g.gs(15) == 0:
		g.st.cu += 1
		g.st.h += 4
		g.toast.emit("Daru'nun çırakları selam yolladı: +1 bakır, +4 deri.", false)
	if s.ph == "is":
		_is_gun(g)
	if s.k != "" or g.age < 1 or not acik(g) or (g.tut >= 0 and g.day < g.gs(60)):
		return
	if int(s.next) == 0:
		s.next = g.day + g.gs(6)
	if g.day < int(s.next):
		return
	for x in SAGA:
		if x.age <= g.age and not s.done.has(x.k):
			s.k = x.k
			s.c = 0
			s.ph = "kart"
			s.at = g.day
			s.fl = []
			s.tk = {}
			s.site = null
			s.eski = {}
			return

## stok işi: köy her gün artandan pay ayırır (kış yakacağına ve sofraya dokunmaz); uzun süren iş hafifler, hikâye takılmaz
static func _is_gun(g) -> void:
	var tk: Dictionary = g.saga.tk
	if tk.t == "st" and not g.hostile_active():
		var fc: Dictionary = g.forecast()
		var alt: int = {"w": maxi(20, int(fc.wood_req) if g.season() >= 2 else 20), "s": 15, "f": roundi(g.vil.size() * 6 * g.GU)}[tk.r]
		var p: int = clampi(int(g.st[tk.r]) - alt, 0, mini(ceili(tk.n / 8.0 * g.GU), int(tk.n) - int(tk.v)))
		g.st[tk.r] -= p
		tk.v = int(tk.v) + p
	var gec: int = g.day - int(g.saga.get("isg", g.day))
	if gec < g.gs(30):
		return
	if tk.t == "yer":
		if gec % g.gs(5) == 0:
			git(g)       # oyuncu unuttuysa kafile kendi toplanır
	elif gec % g.gs(30) == 0 and int(tk.n) > 1:
		tk.n = ceili(int(tk.n) / 2.0)
		tk.ad = tk.ad.replace(str(int(tk.n) * 2), str(int(tk.n)))
		g.toast.emit("Bütün köy hikâye işine el verdi: iş yarıya indi.", false)
	if gec >= g.gs(100):
		_bitti(g)

## bugün hikâye kartı açılsın mı (new_day olay sırasında sorulur)
static func sira(g) -> bool:
	return g.saga.k != "" and g.saga.ph == "kart" and g.day >= int(g.saga.at) and acik(g) and g.day - g.last_event >= g.gs(2) and not g.hostile_active() and g.vil.size() >= 4

static func kart(g) -> Dictionary:
	var b := bolum(g)
	if b.is_empty():
		return {}
	var s := bul(g.saga.k)
	var ad := {"y": _kisi(g, "y"), "c": _kisi(g, "c"), "u": _kisi(g, "u")}
	var os := []
	var pay := []
	for o in b.o:
		var p: Dictionary = o.get("pay", {})
		var ps := []
		for r in p:
			ps.append("%d %s" % [p[r], {"w": "odun", "s": "taş", "f": "yiyecek"}[r]])
		os.append(o.o + (" (%s)" % ", ".join(ps) if not ps.is_empty() else ""))
		pay.append(p)
	return {"id": "s_kart", "sk": g.saga.k, "sc": b.sc, "alt": "%s · bölüm %d/%d" % [s.n, int(g.saga.c) + 1, s.ch.size()], "t": b.t, "d": _kucult(b.d.format(ad)), "o": os, "pay": pay}

## adı olmayan kişi ("Küçük bir çocuk") cümle ortasında küçük harfle yazılır
static func _kucult(d: String) -> String:
	for f in ["En yaşlımız", "Küçük bir çocuk", "Ustamız"]:
		var i := d.find(f)
		while i >= 0:
			if i > 1 and not d[i - 2] in ".!?:\"":
				d = d.substr(0, i) + d[i].to_lower() + d.substr(i + 1)
			i = d.find(f, i + 1)
	return d

static func sec(g, e: Dictionary, k: int) -> void:
	if g.saga.k != str(e.get("sk", "")) or g.saga.ph != "kart":
		return
	var b := bolum(g)
	k = clampi(k, 0, b.o.size() - 1)
	for r in b.o[k].get("pay", {}):
		if g.eldeki(r) < int(b.o[k].pay[r]):
			g.toast.emit("Bunun için yeterli malımız yok.", true)
			for q in b.o.size():
				if not b.o[q].has("pay"):
					k = q
			break
	var o: Dictionary = b.o[k]
	for r in o.get("pay", {}):
		g.mal_al(r, int(o.pay[r]))
	if o.has("fl"):
		g.saga.fl.append(o.fl)
	g.cult += float(o.get("cult", 0))
	if o.has("mood"):
		g.add_mood(o.mood[0], o.mood[1])
	if o.has("rel"):
		for tb in g.tribes:
			if tb.met:
				g.tribe_rel(tb, int(o.rel))
	for r in o.get("st", {}):
		g.st[r] = int(g.st.get(r, 0)) + int(o.st[r])
	if o.has("kp"):
		g.gain_kp(int(o.kp), bul(g.saga.k).n)
	if o.has("pop"):
		var f = g.fire()
		for q in int(o.pop):
			var v: Dictionary = g.Kisi.gelen(g, f.i + 0.5 + (randf() - 0.5) * 3, f.j + 1.5 + randf(), q == 3)
			g.vlog(v, str(o.get("popy", "Kardeş ocaktan geldi.")))
			if o.has("ad"):
				v.name = o.ad
		g.jobs_changed.emit()
	if o.has("perk"):
		g.saga.perk.append(o.perk)
		g.toast.emit("%s: %s." % PERK[o.perk], false)
	if o.has("mark"):
		_iz_birak(g, o.mark)
	g.saga.book.append([g.day, bul(g.saga.k).n, o.log])
	g.Oyku.yaz(g, "saga", "%s: %s" % [bul(g.saga.k).n, o.log])
	if o.get("end", false) or b.get("son", false):
		_bitir(g, b.get("son", false))
		return
	_is_ver(g, o.tk)

static func _bitir(g, tam: bool) -> void:
	g.saga.done.append(g.saga.k)
	if tam:
		g.stats.saga = int(g.stats.get("saga", 0)) + 1
	g.saga.k = ""
	g.saga.ph = ""
	g.saga.tk = {}
	g.saga.site = null
	g.saga.eski = {}
	g.saga.next = g.day + g.gs(ARA)

# ---------------- işler ----------------
static func _is_ver(g, t0: Dictionary) -> void:
	var t: Dictionary = t0
	if t.t == "b" and g.BD[t.b].has("tech") and not g.tech.has(g.BD[t.b].tech):
		t = t.alt
	if t.t == "c" and t.c == "rit" and g.count("shaman") == 0:       # şamanı olmayan köy şarkı ve resimle anar
		t = {"t": "cult", "n": int(t.n) * 25, "n2": "Şarkı ve resimlerle an: %d kültür kazan" % (int(t.n) * 25)}
	elif t.t == "c" and {"hunt": "lodge", "fish": "fish", "harvest": "field"}.get(t.c, "") != "" and g.count({"hunt": "lodge", "fish": "fish", "harvest": "field"}[t.c]) == 0:
		t = {"t": "st", "r": "f", "n": 80, "n2": "Ortak sofra için 80 yiyecek ayır"}
	var tk := {"t": t.t, "n": int(t.get("n", 1)) if t.t != "yer" else 1, "ad": t.get("n2", str(t.n)), "b0": 0}
	for q in ["r", "c", "b", "l"]:
		if t.has(q):
			tk[q] = t[q]
	g.saga.tk = tk
	g.saga.ph = "is"
	g.saga.isg = g.day
	if tk.t == "st":
		tk.v = 0
	elif tk.t == "yer":
		g.saga.site = _yer_sec(g, tk.l)
		if g.saga.site == null:      # hiç yer yoksa hikâye takılmasın
			_bitti(g)
			return
		g.reveal(g.saga.site.i + 0.5, g.saga.site.j + 0.5, 5)
	else:
		tk.b0 = _say(g, tk)
	g.toast.emit("Hikâye: %s." % tk.ad, false)

static func _say(g, tk: Dictionary) -> int:
	match str(tk.t):
		"st": return int(tk.get("v", 0))
		"c": return int(g.qc.get(tk.c, 0))
		"b": return g.count(tk.b)
		"cult": return int(g.cult)
	return 0

static func ilerleme(g) -> Array:
	var tk: Dictionary = g.saga.tk
	if tk.is_empty():
		return [0, 1]
	return [clampi(_say(g, tk) - int(tk.b0), 0, int(tk.n)), int(tk.n)]

static func yokla(g) -> void:
	if g.saga.ph == "is" and g.saga.tk.get("t", "") != "yer":
		var p := ilerleme(g)
		if p[0] >= p[1]:
			_bitti(g)
	elif g.saga.ph == "is" and g.saga.tk.has("yol") and yolda(g) == 0:
		# kurt ya da akın yüzünden dönen kafile, tehlike geçince sabah kendiliğinden yeniden yola çıkar
		if not g.saga.tk.has("don"):
			g.saga.tk.don = 1
			g.toast.emit("Kafile yoldan döndü. Tehlike geçince sabah yeniden çıkacak.", true)
		var f: float = g.day_frac()
		if f > 0.13 and f < 0.5 and g.day > int(g.saga.tk.yol):
			git(g)

static func _bitti(g) -> void:
	var c := int(g.saga.c)
	g.toast.emit("Hikâye işi tamam: %s." % g.saga.tk.ad, false)
	g.gain_kp(1, "hikâye")
	g.saga.c = c + 1
	g.saga.ph = "kart"
	for v in g.vil:
		if v.job != null and v.job.type == "saga":
			v.job = null
			v.path = []
	var sonraki := bolum(g)
	g.saga.at = g.day + g.gs(int(sonraki.get("gun", GAP[mini(c, GAP.size() - 1)])))
	g.saga.tk = {}

# ---------------- haritadaki yer ----------------
static func _bos_mu(g, i: int, j: int, r: int) -> bool:
	for b in range(-r, r + 1):
		for a in range(-r, r + 1):
			if not g.inb(i + a, j + b):
				return false
			var q: int = (j + b) * g.N + i + a
			var t: Dictionary = g.T(i + a, j + b)
			if t.t == "w" or t.get("hl", false) or g.res_at[q] != null or g.bld_at[q] != null or g.spec_at.has(q):
				return false
	return true

static func _yer_sec(g, l: String):
	var f = g.fire()
	for tur in 3:      # önce geniş ve yakın yer, olmazsa daha dar
		var r: int = maxi(1, int(YER[l][1]) - tur) if tur < 2 else 0
		for q in 500:
			var a := randf() * TAU
			var d := 14.0 + randf() * (12.0 + 8.0 * tur)
			var i: int = f.i + roundi(cos(a) * d)
			var j: int = f.j + roundi(sin(a) * d)
			if not _bos_mu(g, i, j, r) or iz_yakin(g, i, j, 5) or g.tribe_near(i, j, 6):
				continue
			if l == "sal" and tur < 2 and not range(-4, 5).any(func(x): return g.is_water(i + x, j) or g.is_water(i, j + x)):
				continue
			if g.camp != null and Vector2(g.camp.x - i, g.camp.y - j).length() < 9:
				continue
			if g.comp_link(f.i, f.j, i, j):
				return {"i": i, "j": j, "hk": l}
	return null

static func iz_yakin(g, i: int, j: int, r := -1) -> bool:
	for m in yerler(g):
		var k: int = r if r >= 0 else int(YER[m.hk][1])
		if absi(int(m.i) - i) <= k and absi(int(m.j) - j) <= k:
			return true
	return false

## haritada çizilecek yerler: kalıcı izler + şimdiki işin yeri
static func yerler(g) -> Array:
	var o: Array = g.marks.duplicate()
	if g.saga.k != "":
		o.append_array(g.saga.get("eski", {}).values())
		var s = g.saga.site
		if s != null and not o.any(func(m): return m.i == s.i and m.j == s.j):
			o.append(s)
	if not g.imece.tap.is_empty() or not g.imece.koy.is_empty() or not g.imece.aday.is_empty():
		o.append_array(g.Ime.yerler(g))
	return o

static func _iz_birak(g, l: String) -> void:
	var s = g.saga.site
	if s == null or not (s.hk in {"kamp": ["kamp"], "in": ["in"], "halka": ["kazik"], "buz": ["buz"], "damar": ["damar"], "sal": ["sal"]}.get(l, [l])):
		s = g.saga.get("eski", {}).get(l)
	if s == null:
		s = _yer_sec(g, l)
	if s != null:
		g.marks.append({"i": int(s.i), "j": int(s.j), "hk": l})

## kafile yola çıkabilir mi ("" = evet)
static func git_neden(g) -> String:
	if g.saga.ph != "is" or g.saga.tk.get("t", "") != "yer" or g.saga.site == null:
		return "gidilecek yer yok"
	if yolda(g) > 0:
		return "kafile yolda"
	if g.hostile_active():
		return "önce tehlike geçsin"
	if _uygun(g).size() < 2:
		return "sağlam iki yetişkin gerek"
	return ""

static func yolda(g) -> int:
	return g.vil.filter(func(v): return v.job != null and v.job.type == "saga").size()

static func _uygun(g) -> Array:
	return g.adults().filter(func(v): return not v.sick and not v.hidden and v.age < 60 and str(v.get("cr", "")) == "" and not (v.job != null and v.job.type in ["flee", "fight", "scout"]))

static func git(g) -> String:
	var w := git_neden(g)
	if w != "":
		return w
	var s: Dictionary = g.saga.site
	var on := ["", "gather", "wood", "stone", "hunt"]
	var c := _uygun(g)
	c.sort_custom(func(a, b): return (on.find(a.role) if on.has(a.role) else 9) < (on.find(b.role) if on.has(b.role) else 9))
	var n := 0
	for v in c:
		if n >= KISI or (n >= 2 and g.adults().size() < 6):
			break
		g.release(v)
		v.carry = null
		for d in [[1, 1], [-1, 1], [1, -1], [0, 1], [1, 0], [-1, 0], [0, -1], [-1, -1], [0, 0], [2, 2], [-2, 2], [2, -2]].slice(n):
			if g.walk(s.i + d[0], s.j + d[1]) and g.go_to(v, s.i + d[0], s.j + d[1]):
				v.job = {"type": "saga", "ph": "go"}
				g.vlog(v, "%s için yola çıktı." % bul(g.saga.k).n)
				n += 1
				break
	if n == 0:
		return "oraya yol yok"
	g.toast.emit(("%d kişilik kafile yeniden yola çıktı: %s." if g.saga.tk.has("don") else "%d kişilik kafile yola çıktı: %s.") % [n, YER[s.hk][0]], false)
	g.saga.tk.yol = g.day
	g.saga.tk.erase("don")
	return ""

## kafiledeki köylünün işi (Game.run_job çağırır)
static func is_yap(g, v: Dictionary, j: Dictionary, dt: float) -> void:
	if g.saga.site == null or g.saga.ph != "is" or g.saga.tk.get("t", "") != "yer":
		v.job = null
		v.cool = 1.0
		return
	if j.ph == "go":
		if g.move(v, dt):
			j.ph = "work"
			v.timer = 6.0 * g.SF
			v.face = 1 if (g.saga.site.i - g.saga.site.j) - (v.x - v.y) > 0 else -1
		return
	v.timer -= dt
	v.an += dt * g.an_k
	if v.timer <= 0:
		var s: Dictionary = g.saga.site
		# yer hikâye bitene dek haritada kalır, sonda aynı yer kalıcı ize dönüşür
		g.saga.eski = g.saga.get("eski", {})
		g.saga.eski["halka" if s.hk == "kazik" else s.hk] = s
		g.say("Kafile vardı: %s." % YER[s.hk][0], false, v.x, v.y)
		v.job = null
		_bitti(g)

static func yukle(d) -> Dictionary:
	var s := bos()
	if d is Dictionary:
		s.merge(d, true)
	for k in ["c", "at", "next"]:
		s[k] = int(s[k])
	if s.site != null:
		s.site.i = int(s.site.i)
		s.site.j = int(s.site.j)
	for k in s.get("eski", {}):
		s.eski[k].i = int(s.eski[k].i)
		s.eski[k].j = int(s.eski[k].j)
	return s

# ---------------- arayüz için ----------------
static func satir(g) -> Array:
	if g.saga.ph != "is":
		return []
	var p := ilerleme(g)
	return [g.saga.tk.ad, p[0], 0 if g.saga.tk.t == "yer" else p[1], "yolda" if yolda(g) > 0 else ""]

## Durum sekmesi: [başlık, metin, iş satırı ya da []]
static func ozet(g) -> Array:
	var s := bul(g.saga.k)
	if s.is_empty():
		return []
	var son := ""
	for q in g.saga.book:
		if q[1] == s.n:
			son = q[2]
	if g.saga.ph != "is":
		son += (" " if son != "" else "") + "Hikâyenin devamı yakında."
	return ["%s · bölüm %d/%d" % [s.n, int(g.saga.c) + 1, s.ch.size()], son, satir(g)]

static func kart_yazi(g, m: Dictionary) -> String:
	if m.hk in ["tapinak", "yavru"]:
		return g.Ime.kart_yazi(g, m)
	if is_same(m, g.saga.site) and g.saga.ph == "is":
		return "%s. %s" % [g.saga.tk.ad, "Kafile yolda." if yolda(g) > 0 else "En çok %d yetişkin gider, varınca döner." % KISI]
	return {"kamp": "Umay'ın halkının ocağı. Dumanı dumanımızı görüyor.", "in": "Karanlıkta iki yeşil göz parlıyor. Yaklaşmadan geçmek en iyisi.", "halka": "Güneşin evi. Yılın en uzun günü tam iki taşın arasından doğar.",
		"buz": "Koca kıştan kalan son buz. Önünde küçük bir göl var.", "damar": "Yeşil alevin taşı buradan çıkıyor.", "sal": "Denizi gören sal. Çocuklar üstünde oynuyor.",
		"elmagara": "Duvarında bütün köyün elleri var. Her doğan çocuk buraya getiriliyor.", "araba": "Tepesinde güneş taşı asılı direk. Uzak tüccarlar yolu buradan buluyor.", "dag": "Toprağı hâlâ ılık. Dağ uyuyor."}.get(m.hk, "Hikâyemizin geçtiği bir yer.")
