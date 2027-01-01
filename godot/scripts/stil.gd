extends RefCounted
## Arayüz görünüşü: dikişli deri paneller, kabartmalı düğmeler, çizgi simgeler, atlas simgeleri.
## Hepsi çizimle yapılır; ekran çözünürlüğü ne olursa olsun kenarlar keskin kalır.

const INK := Color("f3e6cf")
const FIRE := Color("f0a63a")
const SOLUK := Color(0.95, 0.88, 0.76, 0.62)
const KOYU := Color("2a1a0a")
const YESIL := Color("8fd14f")
const KIRMIZI := Color("ff9a7a")
const IYI := Color("a9dd7c")

## deri kutu: gövde + doku + üstte ışık + kenar dikişi
class Deri extends StyleBox:
	@export var bg := Color(0.155, 0.105, 0.068, 0.955)
	@export var kenar := Color(0.62, 0.44, 0.25, 0.75)
	@export var r := 12
	@export var kalin := 1.5
	@export var dikis := true
	@export var golge := 0
	@export var cerceve := false   # iple bağlı dallardan çerçeve (büyük paneller)
	@export var pah := 0           # köşeler düz kesik (küçük şeritler)
	var _sb: StyleBoxFlat
	var _ust: StyleBoxFlat
	var _tx: Texture2D   # elde tutulmalı: bırakılınca doku silinir, yerine beyaz çizilir
	static func yap(m: Array, p := {}) -> Deri:
		var d := Deri.new()
		for k in p:
			d.set(k, p[k])
		d.content_margin_left = m[0]
		d.content_margin_top = m[1]
		d.content_margin_right = m[2]
		d.content_margin_bottom = m[3]
		return d
	var _cer: Texture2D
	func _kur() -> void:
		_sb = StyleBoxFlat.new()
		_sb.bg_color = bg
		_sb.set_corner_radius_all(r)
		_sb.border_color = kenar
		_sb.set_border_width_all(0 if cerceve else int(ceilf(kalin)))
		if golge > 0:
			_sb.shadow_color = Color(0, 0, 0, 0.42)
			_sb.shadow_size = golge
			_sb.shadow_offset = Vector2(0, 3)
		if pah > 0:
			_sb.corner_detail = 1
			_sb.set_corner_radius_all(pah)
		_ust = StyleBoxFlat.new()   # iç kenarda ince koyu çizgi: panel derinlik kazanır
		_ust.draw_center = false
		_ust.border_color = Color(0, 0, 0, 0.32)
		_ust.set_border_width_all(1)
		_ust.set_corner_radius_all(maxi(0, r - 2))
		if pah > 0:
			_ust.corner_detail = 1
			_ust.set_corner_radius_all(maxi(0, pah - 1))
	func _draw(ci: RID, rc: Rect2) -> void:
		if _sb == null:
			_kur()
		_sb.draw(ci, rc)
		var ic := rc.grow(-4)
		if ic.size.x < 8 or ic.size.y < 8:
			return
		# deri dokusu: 128'lik karolar
		if _tx == null:
			_tx = load("res://assets/deri.png")
		var y := ic.position.y
		while y < ic.end.y:
			var h := minf(128.0, ic.end.y - y)
			var x := ic.position.x
			while x < ic.end.x:
				var w := minf(128.0, ic.end.x - x)
				RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(x, y, w, h), _tx.get_rid(), Rect2(0, 0, w * 2.0, h * 2.0), Color(1, 1, 1, 0.5))
				x += 128.0
			y += 128.0
		if cerceve:
			# dalların deriye düşen gölgesi: içeri doğru açılan üç halka
			for k in 4:
				_ust.border_color = Color(0, 0, 0, [0.4, 0.28, 0.17, 0.08][k])
				_ust.set_border_width_all(2)
				_ust.set_corner_radius_all(3)
				_ust.draw(ci, rc.grow(-3.5 - k * 2.0))
			_cerceve(ci, rc.grow(20.0))
		else:
			_ust.draw(ci, rc.grow(-kalin))
		if dikis:
			var pts := PackedVector2Array()
			var q := rc.grow(-5.5)
			var k := float(r) - 2.0
			for e in [[q.position + Vector2(k, 0), Vector2(1, 0), q.size.x - 2 * k], [Vector2(q.position.x + k, q.end.y), Vector2(1, 0), q.size.x - 2 * k], [q.position + Vector2(0, k), Vector2(0, 1), q.size.y - 2 * k], [Vector2(q.end.x, q.position.y + k), Vector2(0, 1), q.size.y - 2 * k]]:
				var L: float = e[2]
				var n := int(L / 9.0)
				if n < 1:
					continue
				var ad := L / n
				for i in n:
					pts.append(e[0] + e[1] * (ad * i + 2.0))
					pts.append(e[0] + e[1] * (ad * i + ad - 2.0))
			if pts.size() > 1:
				var gp := PackedVector2Array()
				for p in pts:
					gp.append(p + Vector2(0, 0.8))
				RenderingServer.canvas_item_add_multiline(ci, gp, PackedColorArray([Color(0, 0, 0, 0.4)]), 1.0)
				RenderingServer.canvas_item_add_multiline(ci, pts, PackedColorArray([Color(0.80, 0.60, 0.36, 0.42)]), 1.0)

	## dokuz parçalı dal çerçevesi (resim 320×214 css, 3 piksel/css; köşe 46 css)
	func _cerceve(ci: RID, q: Rect2) -> void:
		if _cer == null:
			_cer = load("res://assets/cerceve.png")
		var k := 46.0
		var w := 320.0
		var h := 214.0
		var xs := [[q.position.x, k, 0.0, k], [q.position.x + k, q.size.x - 2 * k, k, w - 2 * k], [q.end.x - k, k, w - k, k]]
		var ys := [[q.position.y, k, 0.0, k], [q.position.y + k, q.size.y - 2 * k, k, h - 2 * k], [q.end.y - k, k, h - k, k]]
		for i in 3:
			for j in 3:
				if (i == 1 and j == 1) or xs[i][1] <= 0.0 or ys[j][1] <= 0.0:
					continue
				RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(xs[i][0], ys[j][0], xs[i][1], ys[j][1]), _cer.get_rid(), Rect2(xs[i][2] * 3.0, ys[j][2] * 3.0, xs[i][3] * 3.0, ys[j][3] * 3.0))

## kabartmalı düğme: altta kalın koyu kenar, üstte ışık çizgisi
class Kabart extends StyleBox:
	@export var bg := Color(0.27, 0.185, 0.115, 0.97)
	@export var kenar := Color(0.66, 0.48, 0.28, 0.6)
	@export var r := 10
	@export var basili := false
	var _alt: StyleBoxFlat
	var _ust: StyleBoxFlat
	var _isik: StyleBoxFlat
	static func yap(m: Array, p := {}) -> Kabart:
		var d := Kabart.new()
		for k in p:
			d.set(k, p[k])
		d.content_margin_left = m[0]
		d.content_margin_top = m[1]
		d.content_margin_right = m[2]
		d.content_margin_bottom = m[3]
		return d
	func _draw(ci: RID, rc: Rect2) -> void:
		if _alt == null:
			_alt = StyleBoxFlat.new()
			_alt.bg_color = Color(bg.r * 0.42, bg.g * 0.42, bg.b * 0.42, bg.a)
			_alt.set_corner_radius_all(r)
			_ust = StyleBoxFlat.new()
			_ust.bg_color = bg
			_ust.border_color = kenar
			_ust.set_border_width_all(1)
			_ust.set_corner_radius_all(r)
			_isik = StyleBoxFlat.new()
			_isik.bg_color = Color(1, 0.9, 0.7, 0.13 if not basili else 0.28)
			_isik.set_corner_radius_all(maxi(0, r - 2))
			_isik.corner_radius_bottom_left = 3
			_isik.corner_radius_bottom_right = 3
		var d := 1.0 if basili else 2.5
		_alt.draw(ci, rc)
		var u := Rect2(rc.position, rc.size - Vector2(0, d))
		_ust.draw(ci, u)
		if u.size.y > 12 and u.size.x > 12:
			_isik.draw(ci, Rect2(u.position + Vector2(2, 2), Vector2(u.size.x - 4, 4.0)))

## düğmeye bir görünüş giydirir. tur: "ana" (turuncu), "sekme", "kart", "tehlike"
static func giydir(b: Button, tur: String, m := []) -> void:
	var mm: Array = m if not m.is_empty() else [10, 5, 10, 7]
	match tur:
		"ana":
			b.add_theme_stylebox_override("normal", Kabart.yap(mm, {"bg": Color(0.80, 0.47, 0.13), "kenar": Color(1, 0.82, 0.5, 0.75)}))
			b.add_theme_stylebox_override("hover", Kabart.yap(mm, {"bg": Color(0.85, 0.52, 0.17), "kenar": Color(1, 0.86, 0.56, 0.9)}))
			b.add_theme_stylebox_override("pressed", Kabart.yap(mm, {"bg": Color(0.68, 0.38, 0.1), "kenar": Color(1, 0.82, 0.5, 0.75), "basili": true}))
			b.add_theme_stylebox_override("disabled", Kabart.yap(mm, {"bg": Color(0.2, 0.145, 0.1, 0.85), "kenar": Color(0.6, 0.45, 0.28, 0.25)}))
			for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
				b.add_theme_color_override(c, Color("fff3dc"))
		"tehlike":
			b.add_theme_stylebox_override("normal", Kabart.yap(mm, {"bg": Color(0.46, 0.14, 0.09), "kenar": Color(1, 0.55, 0.4, 0.5)}))
			b.add_theme_stylebox_override("hover", Kabart.yap(mm, {"bg": Color(0.52, 0.17, 0.11), "kenar": Color(1, 0.6, 0.45, 0.65)}))
			b.add_theme_stylebox_override("pressed", Kabart.yap(mm, {"bg": Color(0.62, 0.2, 0.12), "kenar": Color(1, 0.6, 0.45, 0.8), "basili": true}))
			for c in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
				b.add_theme_color_override(c, INK)
		"sekme":
			# sekmeler: seçili olan dolu, ötekiler düz
			for s in ["normal", "hover", "focus", "disabled"]:
				var f := StyleBoxFlat.new()
				f.bg_color = Color(0, 0, 0, 0.0 if s == "focus" else 0.22)
				f.set_corner_radius_all(8)
				_pay(f, mm)
				b.add_theme_stylebox_override(s, f)
			for s in ["pressed", "hover_pressed"]:
				b.add_theme_stylebox_override(s, Kabart.yap(mm, {"bg": FIRE, "kenar": Color(1, 0.88, 0.6, 0.8), "r": 8, "basili": true}))
			b.add_theme_color_override("font_color", Color(INK, 0.8))

## düğmenin temadaki görünüşünü dar kenar boşluğuyla kullan
static func dar(b: Button, m: Array) -> void:
	b.add_theme_stylebox_override("normal", Kabart.yap(m))
	b.add_theme_stylebox_override("hover", Kabart.yap(m, {"bg": Color(0.31, 0.215, 0.135, 0.98)}))
	b.add_theme_stylebox_override("pressed", Kabart.yap(m, {"bg": FIRE, "kenar": Color(1, 0.9, 0.62, 0.85), "basili": true}))
	b.add_theme_stylebox_override("disabled", Kabart.yap(m, {"bg": Color(0.17, 0.12, 0.082, 0.85), "kenar": Color(0.6, 0.45, 0.28, 0.22)}))

static func _pay(s: StyleBox, m: Array) -> void:
	s.content_margin_left = m[0]
	s.content_margin_top = m[1]
	s.content_margin_right = m[2]
	s.content_margin_bottom = m[3]

## liste satırı / bilgi kartı zemini: panele gömülü koyu alan
static func satir(m := [8, 5, 8, 5], serit = null, acik := false) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = Color(1, 0.86, 0.64, 0.085) if acik else Color(0.03, 0.018, 0.01, 0.34)
	f.set_corner_radius_all(9)
	f.border_color = Color(1, 0.84, 0.6, 0.09)
	f.set_border_width_all(1)
	if serit != null:
		f.border_color = serit
		f.set_border_width_all(0)
		f.border_width_left = 3
	_pay(f, m)
	return f

static func kutu(m := [8, 5, 8, 5], serit = null, acik := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", satir(m, serit, acik))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

static func yazi(t: String, boy: int, renk = null, sar := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", boy)
	if renk != null:
		l.add_theme_color_override("font_color", renk)
	if sar:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## dar kutudaki tek satır: sığmayan yazı üç noktayla kesilmesin, önce küçülür (en az 11)
static func sigdir(l: Label, boy: int) -> Label:
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.set_meta("sig", boy)
	l.resized.connect(sig_ayar.bind(l))
	return l

## düğme yazısı düğmenin enine göre küçülür; düğme yazıya göre genişleyip satırı taşırmaz (çeviride uzun sözcük)
static func dugme_sig(b: Button, boy: int) -> Button:
	b.clip_text = true
	b.set_meta("dsig", boy)
	b.resized.connect(dugme_ayar.bind(b))
	return b

static func dugme_ayar(b: Button) -> void:
	var w := b.size.x - b.get_theme_stylebox("normal").get_minimum_size().x
	if w < 8.0:
		return
	var f := b.get_theme_font("font")
	var n: int = b.get_meta("dsig")
	var t := b.tr(b.text)
	while n > 10 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x > w:
		n -= 1
	if b.get_theme_font_size("font_size") != n:
		b.add_theme_font_size_override("font_size", n)

## dar yerde önce biraz küçülür, yine sığmazsa iki satıra bölünür (kart adı, kazanç satırı)
static func sar(l: Label, boy: int) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("sig", boy)
	l.set_meta("sar", true)
	l.resized.connect(sig_ayar.bind(l))
	return l

static func _sar_boy(f: Font, t: String, boy: int, en: float) -> int:
	for b in range(boy, maxi(boy - 3, 11), -1):
		if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x <= en:
			return b
	for b in range(boy, 11, -1):
		if f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, en, b).y <= f.get_height(b) * 2.1 and not Array(t.split(" ")).any(func(s): return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, b).x > en):
			return b
	return 11

## yan yana sığan kart sayısı: kartın eni yazı boyuyla büyür
static func sutun(ui, en: float, kart: float, ust: int) -> int:
	return clampi(int((en - 36.0) / (kart * ui.yazi_boy.boy(14) / 14.0)), 1, ust)

static func sig_ayar(l: Label) -> void:
	if l.size.x < 8.0:
		return
	var f := l.get_theme_font("font")
	var b: int = l.get_meta("sig")
	if l.has_meta("sar"):
		b = _sar_boy(f, l.tr(l.text), b, l.size.x - 2.0)
	var az: int = l.get_meta("en_az") if l.has_meta("en_az") else (11 if TranslationServer.get_locale() == "tr" else 10)
	while b > az and not l.has_meta("sar") and f.get_string_size(l.tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, b).x > l.size.x - 2.0:
		b -= 1
	if l.get_theme_font_size("font_size") != b:
		l.add_theme_font_size_override("font_size", b)

const YAZI := preload("res://assets/yazi/baslik.ttf")
## başlık yazı tipi (yontma taş havasında)
static func tac(l: Control) -> Control:
	l.add_theme_font_override("font", YAZI)
	return l

## simgeli sekme: üstte resim, altta küçük ad (panelin başlığının yerini tutar)
static func sekme_ic(ui, b: Button, ikon: String, ad: String) -> void:
	b.text = ""
	b.tooltip_text = ad
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = 4.0 + str(TranslationServer.translate(ad)).length()   # uzun ad (Savunma) yandaki sekmeye taşmasın
	giydir(b, "sekme", [2, 3, 2, 3])
	var im := resim(ui, ikon, 25)
	im.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	im.offset_top = 3
	im.offset_bottom = 28
	b.add_child(im)
	var l := yazi(ad, 13, Color(INK, 0.85))
	l.set_meta("yz_sabit", true)   # sekmeler dar: yazı boyu ayarı büyütmez
	l.set_meta("en_az", 9)
	sigdir(l, 13)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -20
	l.offset_bottom = -1
	b.add_child(l)
	im.modulate.a = 0.75
	b.toggled.connect(func(on):
		im.modulate.a = 1.0 if on else 0.75
		l.add_theme_color_override("font_color", Color("2a1a0a") if on else Color(INK, 0.8)))

## günün saati: yay üstünde güneş ya da ay, altta mevsim renginde toprak
class Gokyuzu extends Control:
	var o := 0.3        # günün kesri
	var mevsim := 0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func ver(f: float, m: int) -> void:
		if absf(f - o) > 0.008 or m != mevsim:
			o = f
			mevsim = m
			queue_redraw()
	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) - 1.0
		var gece := o >= 0.9 or o < 0.12
		var alaca := clampf(1.0 - absf(o - 0.82) / 0.09, 0.0, 1.0) + clampf(1.0 - absf(o - 0.14) / 0.06, 0.0, 1.0)
		var gok := Color("1b2745") if gece else Color("6fa9cf").lerp(Color("e38a4c"), clampf(alaca, 0.0, 1.0))
		draw_circle(c, r, gok, true, -1.0, true)
		# gündüz 0.12–0.9 soldan sağa; gece aynı yayda ay
		var u := (o - 0.12) / 0.78 if not gece else fposmod(o - 0.9, 1.0) / 0.22
		var a := PI + PI * clampf(u, 0.0, 1.0)
		var p := c + Vector2(cos(a) * (r - 5.5), sin(a) * (r - 6.0) + 3.0)
		if gece:
			for q in 4:
				draw_circle(c + Vector2([-7, 3, 8, -2][q], [-6, -10, -3, -1][q]), 0.7, Color(1, 1, 1, 0.8))
			draw_circle(p, 3.6, Color("f1ecd2"), true, -1.0, true)
			draw_circle(p + Vector2(1.8, -1.0), 3.0, gok, true, -1.0, true)
		else:
			draw_circle(p, 6.2, Color(1, 0.85, 0.45, 0.3), true, -1.0, true)
			draw_circle(p, 4.0, Color("ffd860"), true, -1.0, true)
		var yer: Color = [Color("6f9a45"), Color("8aa53c"), Color("b87a35"), Color("e6ecee")][mevsim]
		if gece:
			yer = yer.darkened(0.45)
		var pts := PackedVector2Array()
		for q in 17:
			pts.append(c + Vector2.from_angle(lerpf(PI * 0.1, PI * 0.9, q / 16.0)) * r)
		draw_colored_polygon(pts, yer)
		draw_arc(c, r, 0, TAU, 40, Color(0.62, 0.45, 0.27), 1.6, true)

## bölüm başlığı: simge, ad, sağa uzanan ince çizgi
static func baslik(t: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.add_child(tac(yazi(t, 15, FIRE)))
	var c := Cizgi.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(10, 8)
	h.add_child(c)
	return h

class Cizgi extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var y := size.y * 0.5 + 1.0
		var c := Color("f0a63a")
		draw_colored_polygon(PackedVector2Array([Vector2(0, y), Vector2(3.5, y - 3.5), Vector2(7, y), Vector2(3.5, y + 3.5)]), Color(c, 0.75))
		draw_polygon(PackedVector2Array([Vector2(10, y - 0.6), Vector2(size.x, y - 0.6), Vector2(size.x, y + 0.6), Vector2(10, y + 0.6)]), PackedColorArray([Color(c, 0.5), Color(c, 0.0), Color(c, 0.0), Color(c, 0.5)]))

## kaynak ve iş simgeleri: oyun anahtarı -> atlas resmi
const KAYNAK := {"bl": "ik_bal", "fi": "ik_fi", "w": "ic_wood", "s": "ic_stone", "f": "ic_berry", "wa": "ic_drop", "p": "ic_pot", "h": "ik_h", "b": "ik_b", "fl": "ik_fl", "c": "ik_c", "cu": "ik_cu", "sn": "ik_sn", "t": "ik_t", "ar": "ik_ar", "kp": "ik_kp", "pop": "ic_people", "hap": "ic_happy",
	"to_arpa": "@to_arpa", "to_bugday": "@to_bugday", "to_mercimek": "@to_mercimek", "to_cavdar": "@to_cavdar", "to_keten": "@to_keten", "to_pamuk": "@to_pamuk", "li": "ik_lif", "yu": "ik_yun", "kc": "ik_kislik", "yk": "ik_yak", "ot": "ik_ot", "ta": "ik_ta", "un": "ik_un", "hd": "ik_hd",
	"et": "ik_et", "ke": "ik_ke", "ok": "ik_okd", "sm": "ik_sm", "tz": "ik_tz", "km": "ik_km", "bk": "ik_bk", "tn": "ik_tn", "ab": "ik_zirh"}
const IS := {"wood": "ik_t", "yar": "ik_yak", "ot": "c_ot", "ogut": "ik_un", "firin": "ik_ekmek", "derici": "gerpost", "orman": "r_pine", "kurut": "ik_ke", "doku": "ik_km", "dokum": "ik_bk", "stone": "ic_cekic", "gather": "ic_berry", "water": "ic_drop", "farm": "ic_wheat", "hunt": "ik_yay", "fish": "ic_fish", "potter": "ic_pot", "tool": "ik_fl", "tailor": "ik_c", "heal": "ik_ot", "herd": "goat_graze", "guard": "b_tower", "shaman": "b_totem", "": "ic_people", "child": "ic_people"}
const BULUS := {"ekmek": "ik_ekmek", "kemik": "ik_b", "deri": "ik_c", "kurutma": "b_rack", "otlar": "ik_ot", "kuyu": "b_well", "ruhlar": "b_totem", "kopek": "dog_sit", "age1": "ik_fl", "cakmak": "ik_t", "evcil": "goat_graze", "yay": "ik_yay",
	"sanat": "b_menhir", "kazik": "wl_wall_seg", "tutsu": "b_tutsu", "sal": "ik_sal", "okucu": "ik_miz1", "kalkan": "ik_kalkan", "kislik": "ik_kislik", "bitki": "ik_ot", "takvim": "ik_takvim", "age2": "ic_wheat", "saban": "ik_saban", "dokuma": "ik_dokuma", "deri_zirh": "ik_ar",
	"yerlesik": "b_longhouse_a2", "ambar": "b_granary_a2", "gubre": "sheep_graze", "bakir": "ik_cu", "yuk": "horse_graze", "bakir_silah": "ik_miz2", "bakir_zirh": "ik_zirh", "ticaret": "b_market", "tunc": "ik_topuz3",
	"tunc_alet": "ik_talet", "tunc_silah": "ik_miz3", "tekerlek": "ik_tekerlek", "muhur": "ik_muhur"}
const GELENEK := {"top": "ic_berry", "av": "ik_yay", "tar": "ic_wheat", "yapi": "ic_cekic", "sifa": "ik_ot", "ocak": "b_fire_a1"}

## atlas resmini verilen alana sığdırıp çizer
static func ciz(ci: CanvasItem, view, n: String, rc: Rect2, col := Color.WHITE, golge := true) -> void:
	if view == null:
		return
	if n == "im_rozet":   # haritada renklenen boş rozet: panelde yıldızlı rozet
		var m := rc.get_center()
		var y := minf(rc.size.x, rc.size.y) * 0.5
		ci.draw_circle(m, y * 0.92, Color(Color("2a1a0e"), col.a), true, -1.0, true)
		ci.draw_circle(m, y * 0.80, Color(Color("d9912c"), col.a), true, -1.0, true)
		var ps := PackedVector2Array()
		for i in 10:
			ps.append(m + Vector2.UP.rotated(TAU * i / 10.0) * y * (0.58 if i % 2 == 0 else 0.25))
		ci.draw_colored_polygon(ps, Color(Color("fff0cf"), col.a))
		return
	var src: Rect2
	var tx: Texture2D
	if view.SP.has(n):
		var s: Array = view.SP[n]
		tx = view.sheet_of(n)
		src = Rect2(s[0], s[1], s[2], s[3])
	else:
		return
	if n == "b_totem":
		src.size.y *= 0.34   # totemin kartal başı
	var k := minf(rc.size.x / src.size.x, rc.size.y / src.size.y)
	var z := src.size * k
	var o := rc.position + (rc.size - z) * 0.5
	if golge:
		ci.draw_texture_rect_region(tx, Rect2(o + Vector2(0, 1.2), z), src, Color(0, 0, 0, 0.45 * col.a))
	ci.draw_texture_rect_region(tx, Rect2(o, z), src, col)

## düğme simgesi olarak atlas resmi
static func doku(view, n: String) -> AtlasTexture:
	var t := AtlasTexture.new()
	if view != null and view.SP.has(n):
		var s: Array = view.SP[n]
		t.atlas = view.sheet_of(n)
		t.region = Rect2(s[0], s[1], s[2], s[3])
	return t

class Resim extends Control:
	var ui
	var ad := "":
		set(v):
			if v != ad:
				ad = v
				queue_redraw()
	var soluk := false:
		set(v):
			if v != soluk:
				soluk = v
				queue_redraw()
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var n := ad
		if ad == "@tarla":   # küçük tarla (tools/ekin.py)
			n = "ek_simge"
		elif ad.begins_with("@to_"):   # tohum: o ekinin olgun öbeği
			n = "ek%d_0" % ui.main.view.EKS[ad.substr(4)][3]
		var S = load("res://scripts/stil.gd")
		S.ciz(self, ui.main.view, n, Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.45) if soluk else Color.WHITE)

static func resim(ui, ad: String, b := 22.0) -> Resim:
	var r := Resim.new()
	r.ui = ui
	r.ad = ad
	r.custom_minimum_size = Vector2(b, b)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

## köylü yüzü: yuvarlak çerçevede baş ve omuz, kenarı iş renginde; altında keyif çubuğu
class Yuz extends Control:
	var ui
	var v: Dictionary
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false
	func _draw() -> void:
		if v.is_empty():
			return
		var view = ui.main.view
		var r := size.x * 0.5
		var c := Vector2(r, r)
		var rc: Color = Color(Game.ROLE_COL.get(v.role, "cdb89a")) if not v.child else Color("e9d9b8")
		draw_circle(c, r, Color(0.30, 0.22, 0.14))
		draw_circle(c + Vector2(0, r * 0.35), r * 0.62, Color(0.40, 0.30, 0.19))
		var pre: String = view.rig_prefix(v)
		if pre != "" and view.SP.has(pre + "_head"):
			var tx: Texture2D = view.sheet_of(pre + "_head")
			var h: Array = view.SP[pre + "_head"]
			var k: float = size.y * 0.80 / float(h[3])
			if view.SP.has(pre + "_body"):
				var b: Array = view.SP[pre + "_body"]
				# omuzlar: çerçevenin altına taşmayan üst parça
				var pay := size.y * 0.24
				var sh: float = minf(float(b[3]), pay / k)
				draw_texture_rect_region(tx, Rect2(c.x - b[2] * k * 0.5 - r * 0.1, size.y - pay - 1.0, b[2] * k, sh * k), Rect2(b[0], b[1], b[2], sh))
			var yer := Rect2(c.x - h[2] * k * 0.5, 0.0, h[2] * k, h[3] * k)
			draw_texture_rect_region(tx, yer, Rect2(h[0], h[1], h[2], h[3]))
			if not v.child and v.age > Game.Kisi.AGARMA and view.SP.has(pre + "_ak"):   # ağaran saç
				var a: Array = view.SP[pre + "_ak"]
				draw_texture_rect_region(tx, yer, Rect2(a[0], a[1], a[2], a[3]), Color(1, 1, 1, Game.Kisi.ak(v)))
		draw_arc(c, r - 0.4, 0, TAU, 40, rc, 1.8, true)

static func yuz(ui, v: Dictionary, b := 34.0) -> Yuz:
	var y := Yuz.new()
	y.ui = ui
	y.v = v
	y.custom_minimum_size = Vector2(b, b)
	y.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return y

## ince gösterge çubuğu
class Cubuk extends Control:
	var o := 0.5:
		set(v):
			if absf(v - o) > 0.004:
				o = v
				queue_redraw()
	var renk := Color("f0a63a")
	func renk_ver(c: Color) -> void:
		if c != renk:
			renk = c
			queue_redraw()
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var _zb: StyleBoxFlat
	var _db: StyleBoxFlat
	func _draw() -> void:
		if _zb == null:
			_zb = StyleBoxFlat.new()
			_zb.bg_color = Color(0, 0, 0, 0.55)
			_zb.set_corner_radius_all(int(size.y * 0.5))
			_db = StyleBoxFlat.new()
			_db.set_corner_radius_all(int(size.y * 0.5))
		draw_style_box(_zb, Rect2(Vector2.ZERO, size))
		if o > 0.01:
			_db.bg_color = renk
			draw_style_box(_db, Rect2(1, 1, maxf(size.y - 2.0, (size.x - 2.0) * clampf(o, 0.0, 1.0)), size.y - 2.0))

static func cubuk(o: float, renk: Color, gen := 60.0, h := 6.0) -> Cubuk:
	var c := Cubuk.new()
	c.o = o
	c.renk = renk
	c.custom_minimum_size = Vector2(gen, h)
	return c

## Açık/Kapalı anahtarı
class Anahtar extends Button:
	var kay := -1.0
	func _init() -> void:
		toggle_mode = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(54, 44)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		for s in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
	func _process(dt: float) -> void:
		var h := 1.0 if button_pressed else 0.0
		if kay < 0.0:
			kay = h
			queue_redraw()
		elif absf(kay - h) > 0.001:
			kay = move_toward(kay, h, dt * 7.0)
			queue_redraw()
	func _draw() -> void:
		var k := clampf(kay, 0.0, 1.0)
		var w := 48.0
		var h := 25.0
		var o := Vector2(size.x - w - 2.0, (size.y - h) * 0.5)
		var f := StyleBoxFlat.new()
		f.bg_color = Color(0.09, 0.06, 0.04, 0.95).lerp(Color(0.44, 0.62, 0.2), k)
		f.border_color = Color(0.62, 0.45, 0.27, 0.8).lerp(Color(0.78, 0.92, 0.5, 0.9), k)
		f.set_border_width_all(1)
		f.set_corner_radius_all(13)
		draw_style_box(f, Rect2(o, Vector2(w, h)))
		var c := o + Vector2(lerpf(12.5, w - 12.5, k), h * 0.5)
		draw_circle(c + Vector2(0, 1.3), 9.6, Color(0, 0, 0, 0.4), true, -1.0, true)
		draw_circle(c, 9.6, Color(0.66, 0.56, 0.43).lerp(Color("fff3dc"), k), true, -1.0, true)
		draw_circle(c, 5.5, Color(0.52, 0.43, 0.32).lerp(Color("ecd9b0"), k), true, -1.0, true)

## çizgi simgeler (menü ve kapatma düğmeleri)
class Simge extends Control:
	var ad := ""
	var renk := Color("f3e6cf")
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _yol(a: Array, w := 2.0) -> void:
		var k := minf(size.x, size.y) / 24.0
		var o := (size - Vector2(24, 24) * k) * 0.5
		var p := PackedVector2Array()
		for i in range(0, a.size(), 2):
			p.append(o + Vector2(a[i], a[i + 1]) * k)
		draw_polyline(p, renk, w * k, true)
		draw_circle(p[0], w * k * 0.5, renk, true, -1.0, true)
		draw_circle(p[-1], w * k * 0.5, renk, true, -1.0, true)
	func _halka(x: float, y: float, r: float, w := 2.0) -> void:
		var k := minf(size.x, size.y) / 24.0
		var o := (size - Vector2(24, 24) * k) * 0.5
		draw_arc(o + Vector2(x, y) * k, r * k, 0, TAU, 32, renk, w * k, true)
	func _draw() -> void:
		match ad:
			"kapat":
				_yol([6, 6, 18, 18], 2.6)
				_yol([18, 6, 6, 18], 2.6)
			"devam":
				_yol([8, 5, 19, 12, 8, 19, 8, 5], 2.2)
			"yeni":
				_yol([3, 20, 12, 4, 21, 20, 3, 20])
				_yol([12, 4, 10.5, 1.8])
				_yol([12, 4, 13.5, 1.8])
				_yol([9.5, 20, 12, 13, 14.5, 20])
			"kayit":
				_yol([4, 5, 20, 5, 20, 10, 4, 10, 4, 5])
				_yol([4, 14, 20, 14, 20, 19, 4, 19, 4, 14])
				_yol([10, 7.5, 14, 7.5], 1.6)
				_yol([10, 16.5, 14, 16.5], 1.6)
			"yedek":
				_yol([12, 3, 12, 14])
				_yol([7.5, 9.8, 12, 14.3, 16.5, 9.8])
				_yol([4, 15, 4, 20, 20, 20, 20, 15])
			"grafik":
				_yol([4, 4, 4, 20, 20, 20])
				_yol([7.5, 15.5, 11, 11, 14.5, 13, 19, 6])
			"ayar":
				for e in [[6, 15], [12, 8], [18, 17]]:
					_yol([4, e[0], e[1] - 2.8, e[0]])
					_yol([e[1] + 2.8, e[0], 20, e[0]])
					_halka(e[1], e[0], 2.4)
			"foto":
				_yol([3, 8, 8, 8, 9.5, 5, 14.5, 5, 16, 8, 21, 8, 21, 19, 3, 19, 3, 8])
				_halka(12, 13.2, 3.4)
			"kart":
				_yol([4, 3.5, 20, 3.5, 20, 20.5, 4, 20.5, 4, 3.5])
				_yol([6.5, 13, 10, 8, 12.5, 11, 14.5, 9, 17.5, 13])
				_yol([8, 17, 16, 17])
			"menu":
				for y in [6, 12, 18]:
					_yol([4, y, 20, y], 2.6)
			"geri":
				_yol([14.5, 5, 7.5, 12, 14.5, 19], 2.4)
			"bilgi":
				_halka(12, 12, 9.0)
				_yol([9, 9.6, 10, 7.6, 12, 7, 14, 7.6, 15, 9.4, 14, 11.3, 12, 12.4, 12, 14])
				_yol([12, 17, 12, 17.2], 2.2)
			"kisi":
				_halka(12, 8, 3.8)
				_yol([4.5, 20, 5.6, 16.6, 8.4, 14.8, 12, 14.3, 15.6, 14.8, 18.4, 16.6, 19.5, 20, 4.5, 20])
			"kilit":
				_yol([5.5, 11, 18.5, 11, 18.5, 20, 5.5, 20, 5.5, 11])
				_yol([8.5, 11, 8.5, 7.5, 10, 5, 12, 4.2, 14, 5, 15.5, 7.5, 15.5, 11])
			"ok":
				_yol([4, 12, 19, 12], 2.2)
				_yol([13.5, 6.5, 19.2, 12, 13.5, 17.5], 2.2)

static func simge(ad: String, b := 20.0, renk = null) -> Simge:
	var s := Simge.new()
	s.ad = ad
	if renk != null:
		s.renk = renk
	s.custom_minimum_size = Vector2(b, b)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return s

## yazısı yanında simge olan düğme (yazı ortada kalır)
static func simgeli(b: Button, ad: String, boy := 19.0) -> void:
	var s := simge(ad, boy, FIRE)
	s.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	s.offset_left = 13
	s.offset_right = 13 + boy
	s.offset_top = -boy * 0.5 - 1
	s.offset_bottom = boy * 0.5 - 1
	b.add_child(s)
	b.resized.connect(_simge_yer.bind(b, s, boy))

## ortalı yazı simgenin üstüne geliyorsa sağa yaslanır, yine sığmazsa küçülür (uzun yazılı diller)
static func _simge_yer(b: Button, s: Control, boy: float) -> void:
	var w := b.size.x
	if w < 90.0:   # daha yerleşmedi
		return
	var f := b.get_theme_font("font")
	if not b.has_meta("simge_boy"):
		b.set_meta("simge_boy", b.get_theme_font_size("font_size"))
	var n: int = b.get_meta("simge_boy")
	var t := b.tr(b.text)
	var en := func(k: int) -> float: return f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, k).x
	var dar: bool = (w - en.call(n)) * 0.5 < 13.0 + boy + 4.0
	var sol := 9.0 if dar else 13.0
	s.offset_left = sol
	s.offset_right = sol + boy
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT if dar else HORIZONTAL_ALIGNMENT_CENTER
	var pay := b.get_theme_stylebox("normal").get_margin(SIDE_RIGHT)
	while dar and n > (12 if TranslationServer.get_locale() == "tr" else 10) and en.call(n) > w - pay - sol - boy - 4.0:
		n -= 1
	if b.get_theme_font_size("font_size") != n:
		b.add_theme_font_size_override("font_size", n)

static func kapat(b: Button) -> void:
	b.text = ""
	b.custom_minimum_size = Vector2(48, 46)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var s := simge("kapat", 18)
	s.set_anchors_preset(Control.PRESET_CENTER)
	s.offset_left = -9
	s.offset_right = 9
	s.offset_top = -10
	s.offset_bottom = 8
	b.add_child(s)

## kademe noktaları (dolu, açık, henüz kapalı)
class Pips extends Control:
	var lv := 0
	var mx := 5
	var r := 4.0
	func _init(yari := 4.0) -> void:
		r = yari
		custom_minimum_size = Vector2(r * 13.4, r * 2.6)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for i in 5:
			var c := Vector2(r + 1.0 + i * r * 2.85, size.y * 0.5)
			if i < lv:
				draw_circle(c, r, Color("f0a63a"), true, -1.0, true)
			else:
				draw_circle(c, r - 0.6, Color(1, 1, 1, 0.32 if i < mx else 0.12), false, 1.2, true)

## Gelişim pencerelerinin ortak kartı: simge, ad ve alt satır (`alt`), sağda düğme; altında açıklama (`d`), kazanç (`e`) ve bedel (`bd`)
static func is_karti(ui, ikon: String, ad: String, dugme: String) -> Dictionary:
	var p := kutu([12, 8, 10, 9], null, true)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	var im := resim(ui, ikon, 34)
	im.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(im)
	var o := VBoxContainer.new()
	o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	o.add_theme_constant_override("separation", 1)
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(o)
	var n := sar(yazi(ad, 16, FIRE), 16)
	o.add_child(n)
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", 5)
	alt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.add_child(alt)
	var b: Button = ui._button(dugme)
	giydir(b, "ana")
	b.custom_minimum_size = Vector2(92, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 14)
	h.add_child(b)
	var d := yazi("", 14, Color(INK, 0.9), true)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d.visible = false
	v.add_child(d)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sh)
	var e := sar(yazi("", 14, IYI), 14)
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sh.add_child(e)
	var bd := HBoxContainer.new()
	bd.add_theme_constant_override("separation", 7)
	bd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh.add_child(bd)
	return {"p": p, "n": n, "alt": alt, "b": b, "d": d, "e": e, "bd": bd}

## bedel: simge + sayı çiftleri. e: [[kaynak, miktar, yeter mi], ...]
static func bedel(ui, kap: HBoxContainer, e: Array, boy := 12, ik := 16.0) -> void:
	for c in kap.get_children():
		kap.remove_child(c)
		c.queue_free()
	for q in e:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 1)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(resim(ui, KAYNAK.get(q[0], q[0]), ik))
		h.add_child(yazi(str(q[1]), boy, INK if q[2] else KIRMIZI))
		kap.add_child(h)
