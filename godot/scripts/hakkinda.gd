## Hakkında penceresi: yapımcılar, gizlilik politikası, açık kaynak lisansları.
## Gizlilik metninin tek kaynağı burası: docs/gizlilik.html bundan üretilir (tests/gizlilik_yaz.gd). Metni ya da izinleri
## değiştirince o betiği yeniden koş, TARIH'i güncelle; Play Console'daki "Veri güvenliği" formu da aynı şeyi söylemeli.
const Stil := preload("res://scripts/stil.gd")

const YAPIMCI := "ESAKA"           # mağazadaki geliştirici adıyla aynı olmalı
const EPOSTA := ""                 # boşken "mağaza sayfasındaki adres" denir
const TARIH := "27 Aralık 2026"
const OFL := "res://assets/yazi/OFL.txt"

const YAPIM := [
	["Tasarım ve yapım", YAPIMCI],
	["Müzik ve sesler", "Ezgiler bu oyun için yazıldı. Çalgı kayıtları: Versilian Community Sample Library (kamu malı, CC0)."],
	["Oyun motoru", "Godot Engine · Juan Linietsky, Ariel Manzur ve katkıda bulunanlar"],
	["Üç boyutlu modelleme", "Blender"],
	["Başlık yazısı", "Skranji · Font Diner. Türkçe ve Lehçe harfler eklendi."],
	["Öteki dillerin yazısı", "Noto Sans (Google, Adobe) ve Underdog (Sergey Steblina, Jovanny Lemonad)"],
]

static func iletisim() -> String:
	return ("%s adresine yazabilirsin." % EPOSTA) if EPOSTA != "" else "Google Play'deki Stone Age Village sayfasında, geliştirici iletişim bilgilerinde yazan e-posta adresine yazabilirsin."

## [başlık, [paragraf…]]
static func gizlilik() -> Array:
	return [
		["Kısaca", ["Stone Age Village senden kişisel bilgi istemez ve oyun kayıtlarını geliştiriciye göndermez. Oyunda hesap, reklam, izleme ya da istatistik toplayan bir araç yoktur. Oyun internetsiz oynanır; internet yalnız Google Play'den tam sürümü alırken ve satın alımını denetlerken kullanılır."]],
		["Kim için", ["Bu politika, %s tarafından yapılan Stone Age Village: Tribe Sim oyununun Android ve tarayıcı sürümleri için geçerlidir." % YAPIMCI]],
		["Cihazında saklananlar", ["Köyünün kaydı, kayıt yuvaların, ayarların, miras puanın ve başarımların yalnız kendi cihazında, oyunun kendi alanında durur. Geliştirici bunları göremez."]],
		["İzinler", ["Android sürümünün izinleri titreşim, Google Play'den satın alma ve bunun için gereken internet ile ağ durumudur. Titreşim oyunun Ayarlar bölümünden kapatılır; interneti yalnız Google'ın ödeme bileşeni kullanır. Konum, kamera, mikrofon, rehber ya da dosyalarına erişim izni yoktur."]],
		["Yalnız sen isteyince yapılanlar", [
			"Fotoğraf kipinde Kaydet'e basarsan köyünün resmi Resimler klasörüne yazılır.",
			"Yedek al'a basarsan kayıtların bir kod olarak panoya kopyalanır ve İndirilenler klasörüne yazılır. Bu kodda yalnız oyun kayıtların ve ayarların bulunur.",
			"Geri yükle'ye basarsan yalnız o anda panodaki yazı ya da seçtiğin dosya okunur."]],
		["Google'ın hizmetleri", [
			"Telefonunda Google yedeklemesi açıksa Android, oyun kayıtlarını senin Google hesabına yedekleyebilir. Geliştirici bu yedeğe erişemez. Telefonunun yedekleme ayarlarından kapatabilirsin.",
			"Tam sürümü oyunun içinden Google Play ile alırsın. Ödemeyi Google yürütür; geliştirici kart bilgini görmez, yalnız siparişi (tarih, tutar, ülke, sipariş numarası) görür. Oyun, tam sürümün sende olup olmadığını Google Play'e sorar ve yanıtı telefonunda saklar. Google'ın ödeme bileşeni Google'a teknik kayıtlar gönderebilir.",
			"Telefonunda kullanım ve teşhis bilgisi paylaşımı açıksa Google, çökmelerle ilgili teknik bilgiyi kimliğini belirtmeden geliştiriciye gösterebilir.",
			"Bunlar Google'ın gizlilik politikasına bağlıdır: policies.google.com/privacy"]],
		["Tarayıcı sürümü", ["Tarayıcı sürümü GitHub Pages üzerinde durur. GitHub, sayfayı açanların IP adresini güvenlik için kaydeder; geliştirici bu kayıtları görmez. Oyun çerez kullanmaz; kayıtların tarayıcının kendi alanında durur. GitHub'ın politikası: docs.github.com (GitHub Privacy Statement)"]],
		["Çocuklar", ["Oyun, çocuklar dahil hiç kimseden kişisel bilgi istemez. Oyunda sohbet ya da reklam yoktur. Tek satın alma oyunun tam sürümüdür; bir kez ödenir."]],
		["Saklama ve silme", [
			"Oyun kayıtların geliştiricide durmaz, bu yüzden silinecek bir şey yoktur. Satın alma kaydın Google hesabındadır. Uygulamayı kaldırınca cihazındaki kayıtlar silinir; tarayıcıda site verilerini temizlemek yeterlidir.",
			"Resimler ve İndirilenler klasörlerine kaydettiğin dosyalar sende kalır, istersen kendin silersin. Google yedeğini Google hesabından silebilirsin."]],
		["Güvenlik", ["Oyun, kayıtlarını cihazından dışarı göndermediği için kayıtların telefonunun kendi güvenliğiyle korunur. Yedek kodunu paylaşırsan alan kişi köyünü açabilir."]],
		["Değişiklikler", ["Bu politika değişirse yeni metin ve tarihi bu sayfada ve oyunun içinde yayımlanır."]],
		["İletişim", ["Gizlilikle ilgili soruların için " + iletisim() + " Yazarsan e-posta adresin yalnız sana yanıt vermek için kullanılır."]],
	]

## docs/gizlilik.html: Türkçesi, altında İngilizcesi
static func _bolum(c) -> String:
	var s := ""
	for b in gizlilik():
		s += "<h2>%s</h2>\n" % str(c._get_message(b[0], &"") if c != null else b[0]).xml_escape()
		for p in b[1]:
			var t: String = str(c._get_message(p, &"") if c != null else p).xml_escape()
			t = t.replace("policies.google.com/privacy", "<a href=\"https://policies.google.com/privacy\">policies.google.com/privacy</a>")
			t = t.replace("docs.github.com (GitHub Privacy Statement)", "<a href=\"https://docs.github.com/en/site-policy/privacy-policies/github-general-privacy-statement\">GitHub Privacy Statement</a>")
			s += "<p>%s</p>\n" % t
	return s

static func html() -> String:
	var c = load("res://scripts/ceviri.gd").new()
	c.yukle("en")
	c.locale = "en"
	var s := _bolum(null)
	var en := _bolum(c)
	return """<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Stone Age Village: Privacy Policy · Gizlilik Politikası</title>
<style>
:root{color-scheme:light dark;--zemin:#faf5ec;--yazi:#2f261d;--soluk:#6d5d4c;--vurgu:#97500f}
@media (prefers-color-scheme:dark){:root{--zemin:#1e1812;--yazi:#efe4d2;--soluk:#b9a88f;--vurgu:#f0a850}}
body{margin:0;background:var(--zemin);color:var(--yazi);font:17px/1.6 system-ui,sans-serif}
main{max-width:42rem;margin:0 auto;padding:2.5rem 1.25rem 4rem}
h1{font-size:1.8rem;line-height:1.2;margin:0 0 .25rem}
h2{font-size:1.15rem;margin:2rem 0 .4rem;color:var(--vurgu)}
p{margin:.5rem 0;overflow-wrap:anywhere}
.tarih{color:var(--soluk);margin:0}
a{color:var(--vurgu)}
</style>
</head>
<body>
<main>
<h1>Stone Age Village Gizlilik Politikası</h1>
<p class="tarih">Geçerlilik tarihi: %s · <a href="#en">English</a></p>
%s</main>
<main lang="en" id="en">
<h1>Stone Age Village Privacy Policy</h1>
<p class="tarih">Effective date: %s</p>
%s</main>
</body>
</html>
""" % [TARIH, s, c._get_message(TARIH, &""), en]

# ---------------- pencere ----------------
var ui
var kutu: PanelContainer
var govde: VBoxContainer
var sekme := {}

func _init(u) -> void:
	ui = u
	var m: Array = ui._modal(600)
	kutu = m[0]
	m[2].text = "Hakkında"
	m[3].visible = false
	ui._modal_kapat(m[2], func(): kutu.visible = false)
	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 6)
	m[1].add_child(sr)
	var gr := ButtonGroup.new()
	for e in [["yapim", "Yapımcılar"], ["gizli", "Gizlilik"], ["lisans", "Lisanslar"]]:
		var b: Button = ui._button(e[1])
		b.toggle_mode = true
		b.button_group = gr
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): goster(e[0]))
		sr.add_child(b)
		sekme[e[0]] = b
	govde = VBoxContainer.new()
	govde.add_theme_constant_override("separation", 5)
	m[1].add_child(govde)

func ac(k := "yapim") -> void:
	goster(k)
	kutu.visible = true
	ui.ustte(kutu)

func _satir(t: String, boy := 15, renk = null) -> void:
	govde.add_child(Stil.yazi(t, boy, renk if renk != null else Color(ui.INK, 0.92), true))

func goster(k: String) -> void:
	for c in govde.get_children():
		govde.remove_child(c)
		c.queue_free()
	sekme[k].button_pressed = true
	match k:
		"yapim":
			var ad := Stil.yazi("Stone Age Village", 28, ui.FIRE)
			Stil.tac(ad)
			govde.add_child(ad)
			_satir("Sürüm %s" % ProjectSettings.get_setting("application/config/version"), 14, Color(ui.INK, 0.75))
			for e in YAPIM:
				var kt := Stil.kutu([10, 5, 10, 7])
				var v := VBoxContainer.new()
				v.add_theme_constant_override("separation", 0)
				kt.add_child(v)
				v.add_child(Stil.yazi(e[0], 14, ui.FIRE))
				v.add_child(Stil.yazi(e[1], 16, null, true))
				govde.add_child(kt)
			_satir("Oynadığın için teşekkürler.")
		"gizli":
			_satir("Geçerlilik tarihi: " + TARIH, 14, Color(ui.INK, 0.75))
			for b in gizlilik():
				_satir(b[0], 17, ui.FIRE)
				for p in b[1]:
					_satir(p)
		"lisans":
			_satir("Stone Age Village açık kaynak parçalar kullanır. Lisans metinleri, lisansların istediği gibi İngilizce asıllarıyla verilir.")
			_acilir("Godot Engine (MIT)", func(): return [Engine.get_license_text()])
			_acilir("Yazı tipleri (OFL 1.1)", func(): return [FileAccess.get_file_as_string(OFL).replace("\r", "")])
			_acilir("Motorun kullandığı parçalar", parcalar)
			_acilir("Bu parçaların lisans metinleri", metinler)
	kutu.get_child(0).scroll_vertical = 0
	ui.fit_modals.call_deferred()

## başlığına dokununca açılan uzun metin (ilk açılışta kurulur: 77 bin harf baştan dizilmesin)
func _acilir(ad: String, f: Callable) -> void:
	var b: Button = ui._mbtn(govde, ad, func(): pass, "bilgi")
	var v := VBoxContainer.new()
	v.visible = false
	govde.add_child(v)
	b.pressed.connect(func():
		v.visible = not v.visible
		ui.fit_modals.call_deferred()
		if v.has_meta("dolu"):
			return
		v.set_meta("dolu", true)
		for t in f.call():   # her karede bir metin: telefonda pencere donmasın
			if not is_instance_valid(v) or not v.is_inside_tree():
				return
			var y: Label = Stil.yazi(t, 13, Color(ui.INK, 0.9), true)
			y.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # lisanslar asıl hâliyle: çevirici "can" sözcüğünü Türkçe sanıyordu
			v.add_child(y)
			await v.get_tree().process_frame)

## motorun kendi listesinde olmayan parçalar (Android paketi: BUNDLE-METADATA/…/dependencies.pb; tarayıcı sürümü: Emscripten)
const EK_PARCA := [
	["Kotlin Standard Library, JetBrains Annotations (Android)", "JetBrains s.r.o. and Kotlin Programming Language contributors", "Apache-2.0"],
	["kotlinx.coroutines (Android)", "2000-2020 JetBrains s.r.o. and Kotlin Programming Language contributors", "Apache-2.0"],
	["AndroidX: Activity, Annotation, Arch Core, Collection, Concurrent, Core, Core SplashScreen, CustomView, DocumentFile, Fragment, Lifecycle, Loader, ProfileInstaller, SavedState, Startup, Tracing, VersionedParcelable, ViewPager (Android)", "The Android Open Source Project", "Apache-2.0"],
	["Guava ListenableFuture (Android)", "The Guava Authors", "Apache-2.0"],
	["Godot Google Play Billing plugin (Android)", "2020 Godot Engine contributors", "Expat"],
	["Google Data Transport, Firebase Encoders, javax.inject (Android)", "Google LLC, The JSR-330 Expert Group", "Apache-2.0"],
	["Google Play Billing Library, Google Play services (Android)", "Google LLC", "Android Software Development Kit License: developer.android.com/studio/terms"],
	["JSpecify (Android)", "The JSpecify Authors", "Apache-2.0"],
	["LLVM libc++ (Android, Web)", "LLVM Project contributors", "Apache-2.0 WITH LLVM-exception"],
	["Emscripten (Web)", "2010-2014 Emscripten authors", "Expat"],
	["musl libc (Web)", "2005-2020 Rich Felker, et al.", "Expat"],
]
const LLVM := """LLVM-exception

As an exception, if, as a result of your compiling your source code, portions of this Software are embedded into an Object form of such source code, you may redistribute such embedded portions in such Object form without complying with the conditions of Sections 4(a), 4(b) and 4(d) of the License.

In addition, if you combine or link compiled forms of this Software with software that is licensed under the GPLv2 ("Combined Software") and if a court of competent jurisdiction determines that the patent provision (Section 3), the indemnity provision (Section 9) or other Section of the License conflicts with the conditions of the GPLv2, you may retroactively and prospectively choose to deem waived or otherwise exclude such Section(s) of the License, but only in their entirety and only with respect to the Combined Software."""

static func parcalar() -> Array:
	var out := []
	for c in Engine.get_copyright_info():
		if c.name == "Godot Engine":
			continue
		var s: String = c.name
		for p in c.parts:
			for x in p.copyright:
				s += "\n© " + x
			s += "\n" + p.license
		out.append(s)
	for e in EK_PARCA:
		out.append("%s\n© %s\n%s" % e)
	return out

static func metinler() -> Array:
	var L: Dictionary = Engine.get_license_info()
	var out := []
	for k in L:
		out.append("%s\n\n%s" % [k, L[k]])
	out.append(LLVM)
	return out
