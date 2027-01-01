extends Node2D
## Su dalgaları, kaynaklar, binalar ve köylüler. Her karede derinliğe göre sıralanıp çizilir.

var g: Game
var atlas2: Texture2D   # köylü parçaları ve eldeki eşyaların sayfası (Rig hepsini tek dokudan çizer)
const Avlu := preload("res://scripts/avlu.gd")
const Stil := preload("res://scripts/stil.gd")
const KORK := ["korkuluk0", "korkuluk1"]
var _avlu := []         # bugünün avluları (Avlu.liste)
var _avlu_an := Vector2i(-1, -1)
var SNOWN := {}         # ad -> karlı hâlinin adı
var snowy := false      # kar örtüsü varken spr() karlı hâli çizer
var SP := {}
var sel = null          # seçili nesne (Dictionary) ya da null
var hover := Vector2i(-1, -1)
var mode := ""          # inşa kipi
var follow = null       # kameranın izlediği köylü
var rt := 0.0
const VEC := {}   # kodla çizilen bina kalmadı; b_* fonksiyonları yedek olarak duruyor
var _al := 1.0
const SHADOW := Color(0.04, 0.07, 0.02, 0.34)
const SHB := {"rack": [20, 7], "totem": [9, 3.5], "pen": [0, 0], "tailor": [30, 12]}
const CARRY_SPR := {"w": "v_c_wood", "s": "v_c_stone", "berry": "v_c_berry", "grain": "v_c_grain", "meat": "v_c_meat", "fish": "v_c_fish", "clay": "v_c_pot", "wa": "v_c_pot", "body": "v_c_grain", "deri": "v_c_grain", "kemik": "v_c_stone", "cevher": "v_c_stone", "ok": "v_c_wood", "milk": "v_c_pot"}

var shadow_tex: Texture2D
var long_shadows := true   # Ayarlar: güneşe göre uzayan gölgeler (kapalıysa yalnız temas gölgesi)
var draw_us := 0
var lod := false   # uzaktan bakarken küçük ayrıntılar atlanır

func _make_shadow() -> void:
	# yumuşak kenarlı yuvarlak gölge dokusu: her gölge tek bir doku çizimi olur
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.55, Color(1, 1, 1, 0.9))
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	shadow_tex = gt

func _ready() -> void:
	_make_shadow()
	tarla = Node2D.new()
	tarla.set_script(load("res://scripts/tarla.gd"))
	tarla.wv = self
	add_child(tarla)
	shadow_layer = ShadowLayer.new()
	shadow_layer.wv = self
	shadow_layer.show_behind_parent = true
	add_child(shadow_layer)
	Cizim.yukle()
	SP = Cizim.SP
	atlas2 = Cizim.SAYFA.pm00_head
	Props.silah_yukle()
	Props.ot_tex = Cizim.SAYFA.c_ot
	for k in Props.SJ:
		SP[k] = Props.SJ[k]
	for k in SP:
		if SP.has(k + "_snow") and not k.begins_with("r_pine") and not k.begins_with("yol"):
			SNOWN[k] = k + "_snow"
	count_looks()

var acc := 0.0
var last_zoom := 0.0
var draw_avg := 0.0
var every := true

func _process(dt: float) -> void:
	rt += dt
	acc += dt
	# kamera kaydırması çizimi gerektirmez, yakınlaştırınca hemen çizilir
	var z := get_viewport().get_canvas_transform().get_scale().x
	# çizim hızlıysa her karede çizilir (yürüyüş akıcı), ağırsa düzenli olarak her 2. karede
	# (eşikteki pay, 60 Hz ekranda kare atlamasını önler)
	draw_avg = lerpf(draw_avg, float(draw_us), 0.1)
	if draw_avg > 6500.0:
		every = false
	elif draw_avg < 4000.0:
		every = true
	var gap := 0.0 if every else 1.0 / 30.0 - 0.005
	if acc >= gap or absf(z - last_zoom) > 0.001:
		acc = 0.0
		last_zoom = z
		queue_redraw()

func sheet_of(n: String) -> Texture2D:
	return Cizim.SAYFA[n] if Cizim.SAYFA.has(n) else Props.sil

var SPC := {}   # ad -> [sayfa, kaynak dikdörtgeni, sol, üst, en, boy] (1 kat için hazır ölçüler)

func _spc(n: String) -> Array:
	var s: Array = SP[n]
	var f: float = 1.0 / s[6]
	var r := [sheet_of(n), Rect2(s[0], s[1], s[2], s[3]), s[4] * f, s[5] * f, s[2] * f, s[3] * f]
	SPC[n] = r
	return r

func spr(n: String, p: Vector2, k := 1.0, flip := false, col := Color.WHITE) -> void:
	if snowy and SNOWN.has(n):
		n = SNOWN[n]
	var s = SPC.get(n)
	if s == null:
		if not SP.has(n):
			return
		s = _spc(n)
	if flip:
		# eksi genişlik resmi aynalar ama sol kenarı yerinde bırakır: aynalanmış resmin sol kenarı buraya
		draw_texture_rect_region(s[0], Rect2(p.x + (s[2] - s[4]) * k, p.y - s[3] * k, -s[4] * k, s[5] * k), s[1], col)
	else:
		draw_texture_rect_region(s[0], Rect2(p.x - s[2] * k, p.y - s[3] * k, s[4] * k, s[5] * k), s[1], col)

# bu karenin gölgeleri (orta, yarıçap, renk): arkadaki katman tek seferde çizer
var sh_c := PackedVector2Array()
var sh_r := PackedVector2Array()
var sh_k := PackedColorArray()
var shadow_layer: Node2D

## gölgeler: her biri dibinde yumuşak bir temas gölgesi + güneşe göre uzayan, yön değiştiren bir gölge.
## Hepsi tek üçgen dizisiyle (tek çizim komutu) çizilir.
class ShadowLayer extends Node2D:
	var wv
	var uvs := PackedVector2Array()   # her dörtgende aynı: yalnız sayı artınca uzatılır
	var idx := PackedInt32Array()
	func _draw() -> void:
		var t: Texture2D = wv.shadow_tex
		var f: float = wv.g.day_frac() if wv.g != null else 0.5
		# gündüz 0.2–0.8: güneş soldan doğar, sağdan batar; gölge sağdan sol-aşağıya döner
		var s := clampf((f - 0.2) / 0.6, 0.0, 1.0)
		var day := f > 0.17 and f < 0.83
		var elev := sin(PI * s)
		var L := 1.0 + 1.5 * (1.0 - elev) if day else 1.0
		var ang := lerpf(-0.15, 2.3, s)
		var dir := Vector2(cos(ang), sin(ang) * 0.5).normalized()
		var nrm := Vector2(-dir.y, dir.x)
		var cast_a := (0.5 if day and wv.long_shadows else 0.0) * (0.4 + 0.6 * minf(1.0, (1.0 - elev) * 1.6 + 0.35))
		var C: PackedVector2Array = wv.sh_c
		var R: PackedVector2Array = wv.sh_r
		var K: PackedColorArray = wv.sh_k
		var n := C.size()
		if n == 0:
			return
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		pts.resize(n * 8)
		cols.resize(n * 8)
		var ca := 0.75 if day else 0.9
		var q := 0
		for e in n:
			var c := C[e]
			var rx := R[e].x
			var ry := R[e].y
			var col := K[e]
			var al := col.a
			# temas gölgesi (dikey eksenli)
			pts[q] = Vector2(c.x - rx, c.y - ry)
			pts[q + 1] = Vector2(c.x + rx, c.y - ry)
			pts[q + 2] = Vector2(c.x + rx, c.y + ry)
			pts[q + 3] = Vector2(c.x - rx, c.y + ry)
			col.a = al * ca
			cols[q] = col
			cols[q + 1] = col
			cols[q + 2] = col
			cols[q + 3] = col
			q += 4
			if cast_a <= 0.01 or rx < 7.0:
				continue
			# uzayan gölge: tabandan güneşin tersine
			var ha := rx * 0.75 * L
			var cc := c + dir * (ha - rx * 0.55)
			var ax := dir * ha
			var bx := nrm * (ry * 1.12)
			pts[q] = cc - ax - bx
			pts[q + 1] = cc + ax - bx
			pts[q + 2] = cc + ax + bx
			pts[q + 3] = cc - ax + bx
			col.a = al * cast_a
			cols[q] = col
			cols[q + 1] = col
			cols[q + 2] = col
			cols[q + 3] = col
			q += 4
		pts.resize(q)
		cols.resize(q)
		while uvs.size() < q:
			var k := uvs.size()
			uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
			idx.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx.slice(0, q / 4 * 6), pts, cols, uvs.slice(0, q), PackedInt32Array(), PackedFloat32Array(), t.get_rid())

func ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	if lod and rx < 12:
		return
	sh_c.append(c)
	sh_r.append(Vector2(rx * 1.15, ry * 1.15))
	sh_k.append(col)

func ring(c: Vector2, rx: float, ry: float) -> void:
	draw_set_transform(c, 0, Vector2(1, ry / rx))
	draw_arc(Vector2.ZERO, rx, 0, TAU, 48, Color("ffd34a"), 2.4 * clampf(1.3 / maxf(last_zoom, 0.1), 0.42, 1.1), true)   # yakınlaşınca kalın bir simide dönmez
	draw_set_transform_matrix(Transform2D.IDENTITY)

var zone_a := Vector2i(-1, -1)

# ---------------- tarla ----------------
var tarla: Node2D        # toprak katmanı (tarla.gd)
var fr := Rect2i()       # çizilmekte olan tarla ("field" kipi)
var fr_old := Rect2i()   # büyütülen tarlanın şimdiki yeri
var fr_fg := -1
var fr_info := {}
const FR_C := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]   # köşeler: üst, sağ, alt, sol

## ekin -> evre başına resim satırı (filiz, genç, boylu, olgun)
const EKS := {"bugday": [0, 1, 2, 3], "arpa": [0, 1, 5, 6], "cavdar": [0, 1, 7, 8], "keten": [0, 1, 9, 10], "mercimek": [0, 11, 12, 13], "pamuk": [0, 11, 14, 15]}

static var EKAD := range(16).map(func(st): return range(4).map(func(v): return "ek%d_%d" % [st, v]))   # resim adları (her karede yeniden yazılmasın)

func fr_corner(q: int) -> Vector2:
	return Game.iso(fr.position.x + fr.size.x * FR_C[q].x, fr.position.y + fr.size.y * FR_C[q].y)

## başak bağlayan tahıl solgun nane yeşiliydi, tarlada tüy gibi duruyordu: tona sıcak yeşil katılır
const EK_TON := {2: Color(0.93, 0.95, 0.72), 5: Color(0.82, 0.85, 0.55), 7: Color(0.94, 0.96, 0.8)}
func ekin_kare(p: Vector2, st: int, h: int, col := Color.WHITE, k := 1.0) -> void:
	spr(EKAD[st][h % 4], p, k, false, col * EK_TON[st] if EK_TON.has(st) else col)

func ekin_evre(b: Dictionary, h: int) -> int:
	if not b.done:
		return -1
	match b.stage:
		"ripe": return EKS[Game._ck(b)][3]
		"growing":
			var t: float = b.g / Game.GROW + float(h % 7) * 0.02
			return EKS[Game._ck(b)][0 if t < 0.3 else (1 if t < 0.62 else 2)]
	return 4 if b.get("ns", false) and not b.rest else -1

## tarla numarası -> [yeri, karesi, biten iş]. Karede bir kez, tek geçişte: field_rect/field_sum her çağrıda
## bütün yapıları süzer, büyük köyde tarla başına üç kez çağırmak pahalı
var tar_tab := {}

func _tarla_tab() -> void:
	tar_tab = {}
	for b in g.bld:
		if b.k != "field":
			continue
		var r := Rect2i(b.i, b.j, b.w, b.h)
		var a := float(b.w * b.h)
		var pr := a if b.done else a * clampf(b.prog / g.work_of(b), 0.0, 1.0)
		var e = tar_tab.get(b.fg)
		if e == null:
			tar_tab[b.fg] = [r, a, pr]
		else:
			e[0] = e[0].merge(r)
			e[1] += a
			e[2] += pr

## parsel üstü: sel, yangın; tarla başına bir kez: seçim çizgisi, öncelik bayrağı, yapım göstergesi
func draw_field_marks(seen_f: Dictionary) -> void:
	var fgs := {}
	for b in seen_f.values():
		fgs[b.fg] = b
		var c := Game.iso_v(Game.bld_mid(b))
		if b.get("fl", -9) == g.day:
			zquad(b.i, b.j, b.i + b.w - 1, b.j + b.h - 1, Color(0.3, 0.45, 0.6, 0.45), Color(0, 0, 0, 0))
		if b.get("burn", 0.0) > 0.0:
			flame(c + Vector2(0, -6), 1.1, b.i)
			flame(c + Vector2(-14, 2), 0.8, b.j)
	for fg in fgs:
		var r: Rect2i = tar_tab[fg][0]
		var m := Game.iso(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5)
		if sel != null and sel.get("k", "") == "field" and sel.get("fg", -1) == fg and mode == "":
			zquad(r.position.x, r.position.y, r.end.x - 1, r.end.y - 1, Color(1, 0.83, 0.3, 0.07), Color("ffd34a"))
		if fgs[fg].pri:
			flag(m)
		var pr: float = tar_tab[fg][2] / maxf(1.0, tar_tab[fg][1])
		if pr < 0.999:
			bar(m + Vector2(0, -10), pr)

## çizilen tarla: kare kare uygunluk, sınır, dört köşe tutamağı
func cizim() -> bool:
	return mode == "field" or mode == "yik"

var yik_l := []   # alan çizerken yıkılmak üzere seçilenler

## sökülecek (kırmızı çarpı) ve güçlendirilen (çekiç) yapıların işareti; alan çizerken seçilenler de
func draw_yik() -> void:
	var z: float = 1.0 / maxf(0.75, get_viewport().get_canvas_transform().get_scale().x)
	for b in g.bld:
		if b.get("yk", false):
			_yik_im(b, z, float(b.ykp) / Game.Yik.emek(g, b), true)
		elif b.get("dg", "") != "":
			var p := Game.iso(b.i + 0.5, b.j + 0.5) - Vector2(0, 30)
			draw_circle(p, 8.5 * z, Color(0.16, 0.09, 0.04, 0.85), true, -1.0, true)
			draw_circle(p, 7.0 * z, Color("f0a63a"), true, -1.0, true)
			var o := Vector2(0, 3.8 * z)   # yukarı ok
			draw_line(p + o, p - o, Color("2a1a0a"), 1.8 * z, true)
			draw_polyline(PackedVector2Array([p - o + Vector2(-3, 3) * z, p - o, p - o + Vector2(3, 3) * z]), Color("2a1a0a"), 1.8 * z, true)
			if b.dgp > 0.0:
				bar(p + Vector2(0, 11), b.dgp / Game.BD[b.dg].work)
	if mode == "yik" and main_yik_geri():
		return
	for b in yik_l:
		for q in (g.field_group(b.fg) if b.k == "field" else [b]):
			_yik_im(q, z, 0.0, false)

func main_yik_geri() -> bool:
	return not yik_l.is_empty() and yik_l[0].get("yk", false)

func _yik_im(b: Dictionary, z: float, pr: float, kesin: bool) -> void:
	var p := Game.iso_v(Game.bld_mid(b))
	if b.k == "field":
		zquad(b.i, b.j, b.i + b.w - 1, b.j + b.h - 1, Color(0.85, 0.2, 0.14, 0.28), Color(1, 0.45, 0.35, 0.8))
	elif not kesin or b.k == "road":
		dia(p, Color(0.9, 0.2, 0.14, 0.4))
	if b.k != "road" and b.k != "field":
		p.y -= 20.0 if Game.WALLS.has(b.k) else 34.0
	draw_circle(p, 8.5 * z, Color(0.16, 0.05, 0.03, 0.85), true, -1.0, true)
	draw_circle(p, 7.0 * z, Color(0.86, 0.24, 0.17) if kesin else Color(0.95, 0.42, 0.3), true, -1.0, true)
	var o := Vector2(3.2, 3.2) * z
	draw_line(p - o, p + o, Color("fff3dc"), 2.0 * z, true)
	o.x = -o.x
	draw_line(p - o, p + o, Color("fff3dc"), 2.0 * z, true)
	if pr > 0.0:
		bar(p + Vector2(0, 11), pr)

func draw_field_ghost() -> void:
	if not cizim() or fr.size == Vector2i.ZERO:
		return
	var yk := mode == "yik"
	var bad: Array = [] if yk else fr_info.get("bad", [])
	var iyi: bool = bad.is_empty()
	if fr_fg >= 0:   # küçülen kenar: eskiden tarla olan yer kırmızı
		for c in [Rect2i(fr_old.position.x, fr_old.position.y, fr_old.size.x, fr.position.y - fr_old.position.y), Rect2i(fr_old.position.x, fr.end.y, fr_old.size.x, fr_old.end.y - fr.end.y),
				Rect2i(fr_old.position.x, fr_old.position.y, fr.position.x - fr_old.position.x, fr_old.size.y), Rect2i(fr.end.x, fr_old.position.y, fr_old.end.x - fr.end.x, fr_old.size.y)]:
			if c.size.x > 0 and c.size.y > 0:
				zquad(c.position.x, c.position.y, c.end.x - 1, c.end.y - 1, Color(0.85, 0.2, 0.14, 0.35), Color(1, 0.45, 0.35, 0.8))
	zquad(fr.position.x, fr.position.y, fr.end.x - 1, fr.end.y - 1, Color(0.85, 0.2, 0.14, 0.13) if yk else Color(0.42, 0.27, 0.13, 0.5), Color("ff8a70") if yk or not iyi else Color("ffe08a"))
	for i in range(fr.position.x + 1, 0 if yk else fr.end.x):
		draw_line(Game.iso(i, fr.position.y), Game.iso(i, fr.end.y), Color(1, 0.9, 0.6, 0.22), 1.0)
	for j in range(fr.position.y + 1, 0 if yk else fr.end.y):
		draw_line(Game.iso(fr.position.x, j), Game.iso(fr.end.x, j), Color(1, 0.9, 0.6, 0.22), 1.0)
	for c in bad:
		dia(Game.iso(c.x + 0.5, c.y + 0.5), Color(0.95, 0.25, 0.18, 0.6))
	var z: float = get_viewport().get_canvas_transform().get_scale().x
	for q in 4:
		var p := fr_corner(q)
		draw_circle(p, 13.0 / z, Color(0.16, 0.09, 0.04, 0.9), true, -1.0, true)
		draw_circle(p, 10.5 / z, Color("f0a63a"), true, -1.0, true)
		var o := (p - (fr_corner((q + 2) % 4))).normalized() * 5.0 / z   # dışa bakan iki uçlu ok
		draw_line(p - o, p + o, Color("2a1a0a"), 2.6 / z, true)

func zquad(i0: int, j0: int, i1: int, j1: int, fill: Color, edge: Color) -> void:
	var pts := PackedVector2Array([Game.iso(i0, j0), Game.iso(i1 + 1, j0), Game.iso(i1 + 1, j1 + 1), Game.iso(i0, j1 + 1)])
	draw_colored_polygon(pts, fill)
	pts.append(pts[0])
	draw_polyline(pts, edge, 1.5)

func dia(c: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16), c + Vector2(32, 0), c + Vector2(0, 16), c + Vector2(-32, 0)]), col)

func bar(p: Vector2, v: float) -> void:
	hap(Rect2(p.x - 17, p.y, 34, 6), v, Color("f0a63a"))

var _hap := [StyleBoxFlat.new(), StyleBoxFlat.new()]

## yuvarlak uçlu gösterge (yapım, can)
func hap(r: Rect2, v: float, c: Color) -> void:
	if temiz:
		return
	for q in 2:
		_hap[q].set_corner_radius_all(ceili(r.size.y * 0.5))
	_hap[0].bg_color = Color(0.08, 0.05, 0.03, 0.8)
	_hap[1].bg_color = c
	draw_style_box(_hap[0], r)
	var ic := r.grow(-r.size.y * 0.17)
	ic.size.x = maxf(ic.size.y, ic.size.x * clampf(v, 0.0, 1.0))
	draw_style_box(_hap[1], ic)

func _view_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var vs := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - vs / 2 - Vector2(80, 80), vs + Vector2(160, 200))

func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	sh_c.clear()
	sh_r.clear()
	sh_k.clear()
	_draw_all()
	shadow_layer.queue_redraw()
	draw_us = Time.get_ticks_usec() - t0

func _draw_all() -> void:
	if not g or g.tiles.is_empty():
		return
	lod = get_viewport().get_canvas_transform().get_scale().x < 0.7
	var vr := _view_rect()
	var s := g.vis_season()
	snowy = s == 3
	_tree_prep(s)
	smoke_d = 0.62 + (0.14 if g.season() == 3 else 0.0) + (0.08 if g.is_night() else 0.0)
	var N := Game.N
	# ekranda görünen kare aralığı
	var i0 := N
	var i1 := 0
	var j0 := N
	var j1 := 0
	for pt in [vr.position, vr.position + Vector2(vr.size.x, 0), vr.position + Vector2(0, vr.size.y), vr.end]:
		var ti: float = (pt.x / 32.0 + pt.y / 16.0) / 2.0
		var tj: float = (pt.y / 16.0 - pt.x / 32.0) / 2.0
		i0 = mini(i0, floori(ti)); i1 = maxi(i1, ceili(ti))
		j0 = mini(j0, floori(tj)); j1 = maxi(j1, ceili(tj))
	i0 = clampi(i0 - 1, 0, N - 1); i1 = clampi(i1 + 1, 0, N - 1)
	j0 = clampi(j0 - 1, 0, N - 1); j1 = clampi(j1 + 1, 0, N - 1)
	# su dalgaları artık su gölgelendiricisinde (scripts/water.gdshader)
	# inşa önizlemesi
	if mode != "" and not cizim() and g.inb(hover.x, hover.y):
		var c := Vector2((hover.x - hover.y) * 32, (hover.x + hover.y + 1) * 16)
		var ok := false
		if mode == "goto":
			ok = g.walk(hover.x, hover.y)
		elif mode == "move":
			ok = sel != null and sel.has("k") and Game.BD.has(sel.k) and g.can_place(hover.x, hover.y, sel.k)
		elif mode.begins_with("zone_"):
			ok = true
			if zone_a.x >= 0:
				zquad(mini(zone_a.x, hover.x), mini(zone_a.y, hover.y), maxi(zone_a.x, hover.x), maxi(zone_a.y, hover.y), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.8))
		else:
			ok = g.can_place(hover.x, hover.y, mode) and g.afford(mode)
		dia(c, Color(0.45, 0.9, 0.35, 0.45) if ok else Color(0.9, 0.27, 0.2, 0.45))
		ghost_ok = ok
	var zon: bool = mode.begins_with("zone_")
	for z in g.zones:
		var zc := Color(0.9, 0.3, 0.2) if z.k == "nocut" else Color(0.35, 0.8, 0.95)
		zquad(z.i0, z.j0, z.i1, z.j1, Color(zc, 0.2 if zon else 0.04), Color(zc, 0.9 if zon else 0.14))
	# ormancı alanı yalnız kulübe seçiliyken ya da kurulurken görünür (hep çizilince köyün üstünde yeşil çizgi ağı oluyordu)
	if mode == "forester" and g.inb(hover.x, hover.y):
		_orman_alani(hover.x, hover.y, true)
	for b in g.bld:
		if b.k == "forester" and (is_same(sel, b) or mode == "forester"):
			_orman_alani(b.i, b.j, true)
	_deco_check()
	var dq := []
	var fq := []
	var L := []
	var flat := []
	var kpl := []
	var seen_f := {}   # görünen parseller
	# her sırada yalnız ekrana düşen kareler gezilir (kare ortası x = (i-j)*32, y = (i+j+1)*16)
	var res_at: Array = g.res_at
	var bld_at: Array = g.bld_at
	var dx0 := ceili(vr.position.x / 32.0)
	var dx1 := ceili(vr.end.x / 32.0) - 1
	var dy0 := ceili(vr.position.y / 16.0) - 1
	var dy1 := ceili(vr.end.y / 16.0) - 2
	var pud: bool = g.wet > 0.24 and not lod and s != 3
	for j in range(j0, j1 + 1):
		var row := j * N
		for i in range(maxi(i0, maxi(j + dx0, dy0 - j)), mini(i1, mini(j + dx1, dy1 - j)) + 1):
			var o = res_at[row + i]
			var b = bld_at[row + i]
			var dk := deco[row + i]
			if o == null and b == null and dk == 0 and not pud:
				continue
			var p := Vector2((i - j) * 32.0, (i + j + 1) * 16.0)
			if dk == 16:
				if s != 3 and g.is_seen(i + 0.5, j + 0.5):
					fq.append([p, i * 31 + j * 17])
			elif dk != 0 and o == null and b == null:
				dq.append([dk, p, i * 31 + j * 17])
			if o != null:
				if o.k != "rock":   # ağaç ve çalılar kare ortasından biraz kayık: düz sıra gibi dizilmesin
					var hk: int = absi((i * 73856093) ^ (j * 19349663))
					p += Vector2(float(hk % 19) - 9.0, float((hk >> 6) % 9) - 4.0)
				L.append([i + j + 1.0, 0, o, p])
			elif pud and b == null:
				var hp: int = absi((i * 73856093) ^ (j * 19349663))
				if hp % 19 == 0 and g.T(i, j).t != "w" and not Game.Sel.suda(g, i, j):
					puddle(p, hp / 19)
			if b != null:
				if b.k == "field":
					seen_f[b.j * N + b.i] = b
					var eh: int = absi((i * 73856093) ^ (j * 19349663)) >> 4 & 1023
					var ev := ekin_evre(b, eh)
					if ev >= 0:
						L.append([i + j + 1.0, 30, Vector2i(ev, eh), p])
				elif b.k == "road":
					flat.append([b, p])
				elif (b.k == "kopru" or b.k == "iskele"):   # döşeme yassı; öndeki halat üstünden geçenin önünde
					kpl.append([b, p, Vector2i(i, j)])
					if kopru_var(b, i, j) >= 1.0:
						L.append([i + j + 1.55, 34, b, p])
				else:
					L.append([i + j + 1.0, 1, b, p])
					if b.k == "pen" and b.done:   # ön çit, içindeki hayvanlardan sonra
						L.append([i + j + 1.2, 37, b, p])
	if s != 3 and not lod:   # şifalı ot öbekleri (sifa.gd)
		for o in g.otlar:
			if o.i < i0 or o.i > i1 or o.j < j0 or o.j > j1 or o.r > g.day or bld_at[o.j * N + o.i] != null:
				continue
			var p := Vector2((o.i - o.j) * 32.0, (o.i + o.j + 1) * 16.0)
			if vr.has_point(p) and g.is_seen(o.i, o.j):
				L.append([o.i + o.j + 0.99, 32, o, p])
	if not lod:   # fındık çalıları ve mantarlar (yemis.gd)
		for o in g.yemis:
			if o.i < i0 or o.i > i1 or o.j < j0 or o.j > j1 or bld_at[o.j * N + o.i] != null:
				continue
			var p := Vector2((o.i - o.j) * 32.0, (o.i + o.j + 1) * 16.0)
			if vr.has_point(p) and g.is_seen(o.i, o.j):
				var yr: String = Game.Yem.resim(g, o, s)
				if yr != "":
					L.append([o.i + o.j + 0.99, 38, yr, p, o])
	var av := Vector2i(g.day, g.bld.size())
	if av != _avlu_an:
		_avlu_an = av
		_avlu = Avlu.liste(g)
	for a in _avlu:
		if vr.has_point(a[2]):
			L.append([a[0], 36, a, a[2]])
	_cift = 0
	for yg in g.yig:
		var p := Game.iso(yg.x, yg.y)
		if vr.has_point(p):
			L.append([yg.x + yg.y - 0.02, 33, yg, p])
	Game.Ezgi.bak(g)
	var ddt := clampf(rt - _onde_t, 0.0, 0.1)
	if int(rt * 0.5) != int(_onde_t * 0.5) and not _onde.is_empty():   # ölenlerin ve eski oyunun yerleri boşalsın
		var yasa := {}
		for v in g.vil:
			yasa[v.id] = true
		for k in _onde.keys():
			if not yasa.has(k):
				_onde.erase(k)
	_onde_t = rt
	for v in g.vil:
		if v.hidden or Game.Oyn.binik(v):
			_onde.erase(v.id)
			continue
		var y := _vil_yer(v, ddt)
		if y.z > 0.02 and vr.has_point(Vector2(y.x, y.y)):
			L.append([y.y / 16.0 + 0.01, 2, v, y])
	for d in g.deer:
		var p := Game.iso(d.x, d.y)
		if vr.has_point(p):
			L.append([d.x + d.y, 3, d, p])
	for w in g.wolves:
		var p := Game.iso(w.x, w.y)
		if vr.has_point(p):
			L.append([w.x + w.y, 4, w, p])
	var kk := 5
	for arr in [g.wild, g.bears, g.raiders, g.dogs]:
		for o in arr:
			var p := Game.iso(o.x, o.y)
			if vr.has_point(p):
				if kk == 5 and o.pen != null and o.t != "ox":   # ağılın içinde: arka çitle ön çit arasında
					var ak: int = o.pen.i + o.pen.j
					L.append([ak + clampf(1.05 + (o.x + o.y - ak) * 0.1, 1.01, 1.17), kk, o, p])
				else:
					L.append([o.x + o.y, kk, o, p])
		kk += 1
	for bd in g.bodies:
		if bd.cl and bd.get("x", 0) >= 0 and _carried(bd):
			continue
		var bp := Game.iso(bd.x, bd.y)
		if vr.has_point(bp):
			L.append([bd.x + bd.y - 0.01, 10, bd, bp])
	for o in g.campers:
		var cpp := Game.iso(o.x, o.y)
		if vr.has_point(cpp):
			L.append([o.x + o.y, 7, o, cpp])
	if g.camp_ruin != null and g.day < g.camp_ruin.until:
		var rq := Game.iso(g.camp_ruin.x, g.camp_ruin.y)
		if vr.grow(60).has_point(rq):
			L.append([g.camp_ruin.x + g.camp_ruin.y, 13, g.camp_ruin, rq])
	if g.camp != null:
		var cq := Game.iso(g.camp.x, g.camp.y)
		if vr.grow(60).has_point(cq):
			L.append([g.camp.x + g.camp.y, 11, g.camp, cq])
	for tb in g.tribes:
		if not g.is_seen(tb.i + 0.5, tb.j + 0.5):
			continue
		var tq := Game.iso(tb.i + 0.5, tb.j + 0.5)
		if vr.grow(140).has_point(tq):
			L.append([tb.i + tb.j + 1.0, 14, tb, tq])
	for sp in g.specs:
		if not g.is_seen(sp.i + 0.5, sp.j + 0.5):
			continue
		var sq := Game.iso(sp.i + 0.5, sp.j + 0.5)
		if vr.grow(40).has_point(sq):
			L.append([sp.i + sp.j + 1.0, 12, sp, sq])
	for m in Game.Saga.yerler(g):
		var mq := Game.iso(m.i + 0.5, m.j + 0.5)
		if vr.grow(150).has_point(mq):
			if m.hk == "halka":      # köylü halkanın ortasından geçebilsin: arka ve ön yarı ayrı sırada
				L.append([m.i + m.j + 1.0 - 1.1, 17, m, mq])
				L.append([m.i + m.j + 1.0 + 1.6, 18, m, mq])
			else:
				L.append([m.i + m.j + 1.0, 17, m, mq])
	for ka in g.kardan:
		if ka.p > 0.0 and bld_at[ka.j * N + ka.i] == null and vr.has_point(Game.iso(ka.i + 0.5, ka.j + 0.5)):
			L.append([ka.i + ka.j + 1.0, 35, ka, Game.iso(ka.i + 0.5, ka.j + 0.5)])
	for cv in g.caravans:
		var cq := Game.iso(cv.x, cv.y)
		if vr.has_point(cq) and g.is_seen(cv.x, cv.y):
			L.append([cv.x + cv.y, 15, cv, cq])
	if g.trader != null:
		var tp := Game.iso(g.trader.x, g.trader.y)
		if vr.has_point(tp):
			L.append([g.trader.x + g.trader.y, 9, g.trader, tp])
	if g.trw != null:
		if g.trw.out and g.trw.k > 0.0 and vr.has_point(Game.iso_v(g.trw.at)):
			L.append([g.trw.at.x + g.trw.at.y, 9, g.trw, Game.iso_v(g.trw.at)])
		for n in 3:
			var wp: Vector2 = g.trw_at(TRW_BACK[n])
			if g.is_seen(wp.x, wp.y) and vr.has_point(Game.iso_v(wp)):
				L.append([wp.x + wp.y, 16, n, Game.iso_v(wp)])
	draw_deco(dq, s)
	draw_fowl(fq)
	_fish_fx(i0, i1, j0, j1, s)
	if Game.Dug.suruyor(g) and g.dugun.ok:
		_dugun_yer()
	for e in kpl:
		draw_kopru(e[0], e[1], e[2], s)
	if g.tech.has("sal") and s != 3:
		for e in kpl:   # iskeleye bağlı kayık
			if e[0].k == "iskele" and e[0].done and Game.Isk.uc(e[0]) == e[2] and not g.vil.any(func(v): return v.has("kyk") and v.job != null and v.job.has("isk") and is_same(v.job.isk, e[0])):
				var kd: Vector2i = Game.Isk.yonu(e[0])
				var kp: Vector2 = Game.iso(e[2].x + kd.x + 0.5, e[2].y + kd.y + 0.5) + Vector2(0, 2.0 + 0.7 * sin(rt * 1.6))
				draw_line(e[1] + Vector2(0, -2), kp + Vector2(0, -4), Color("b59560"), 0.8, true)
				_kayik(kp, int(e[0].yon), false)
				_kayik(kp, int(e[0].yon), true)
	Game.Buz.ciz(self, g, vr.grow(20), lod, rt)
	for e in flat:
		draw_bld(e[0], e[1], s)
		if is_same(e[0], sel):
			ring(e[1], 24, 11)
		if e[0].pri:
			flag(e[1])
	if seen_f.is_empty():
		tar_tab = {}
	else:
		_tarla_tab()
	var kork := {}
	for b in seen_f.values():
		if not kork.has(b.fg):
			kork[b.fg] = true
			var kr: Rect2i = tar_tab[b.fg][0]
			if kr.get_area() >= 16 and Avlu.tohum(kr.position.x, kr.position.y) % 5 < 2:   # büyük tarlaların beşte ikisinde korkuluk
				var kc := Vector2(kr.position) + Vector2(floorf(kr.size.x * 0.5), floorf(kr.size.y * 0.5))
				var kb = g.bld_at[int(kc.y) * N + int(kc.x)]
				if kb != null and kb.k == "field" and kb.done:
					L.append([kc.x + kc.y + 0.02, 31, Avlu.tohum(kr.position.x, kr.position.y) & 3, Game.iso_v(kc)])
	var sel_v: bool = Game.Sel.seviye(g) > 0.45
	# derinlik sırası: yerleşik (hızlı) sayı sıralamasıyla
	var keys := PackedFloat64Array()
	keys.resize(L.size())
	for n in L.size():
		keys[n] = roundf(L[n][0] * 100.0) * 100000.0 + n
	keys.sort()
	for kq in keys:
		var e: Array = L[int(fmod(kq, 100000.0))]
		var o = e[2]
		if e[1] == 2:
			_al = e[3].z
			draw_vil(o, Vector2(e[3].x, e[3].y))
			_al = 1.0
			if sel_v:
				_su_izi(o, Vector2(e[3].x, e[3].y), 9.0)
			continue
		var p: Vector2 = e[3]
		match e[1]:
			0:
				draw_res(o, p, s)
				if is_same(sel, o):
					ring(p, 16, 8)
				if o.pri:
					flag(p + Vector2(8, -20))
			1:
				draw_bld(o, p, s)
				if o.k == "fire" and o.done and not g.sonuk():
					sparks(p, o.i * 1.3 + o.j)
				if o.done and not lod and (o.k == "hut" or o.k == "fire") and not g.sonuk():
					smoke(p + (Vector2(6, -40) if o.k == "hut" else Vector2(0, -16)), o.i * 0.37 + o.j * 0.11, 1.0 if o.k == "hut" else 1.4)
				if (o.k == "dokum" or (o.k == "rack" and o.lv >= 2)) and o.done and not lod and g.t - float(o.get("sicak", -99.0)) < 4.0:
					smoke(p + (Vector2(3, -56) if o.k == "dokum" else Vector2(0, -58)), o.i * 0.37, 1.3)
				if o.k == "pen" and o.done and int(g.st.sm) > 0 and SP.has("sm_yigin"):
					spr("sm_yigin", p + Vector2(26, 6), 0.55 + 0.45 * minf(1.0, g.st.sm / 60.0))
				if o.k == "firin" and o.done and not lod and g.t - float(o.get("sicak", -99.0)) < 4.0:
					smoke(p + Vector2(1, -36), o.i * 0.37, 1.1)   # çalışan fırın tüter
				if o.get("burn", 0.0) > 0.0:
					flame(p + Vector2(-6, -26), 1.0, o.i)
					flame(p + Vector2(10, -16), 0.85, o.j + 1)
				if is_same(sel, o) and not (o.k == "pen" and o.done):
					ring(p + Vector2(0, 2), 24, 11)
				if o.pri:
					flag(p + Vector2(18, -30))
			30:   # ekin (17 ve 18 hikâye işaretlerinin)
				if s == 3 and o.x == 4:
					spr("aniz_kar%d" % (o.y & 3), p)
				else:
					ekin_kare(p, o.x, o.y, Color(0.86, 0.9, 1.0) if s == 3 else Color.WHITE)
			33:
				ellipse(p + Vector2(2, 1), 15, 6, Color(SHADOW, 0.25))
				if o.get("uz", false):   # yıkıntı: odun istifi ve taş
					if o.r.has("w"):
						spr("ic_wood", p + Vector2(-3, -7), 1.15)
					if o.r.has("s"):
						spr("ic_stone", p + Vector2(13 if o.r.has("w") else 0, -3), 0.85)
				else:
					spr("yg_av" if o.r.has("et") else "yg_mal", p)
			37:
				_agil_on(p + Vector2(0, 4))
				if is_same(sel, o):
					ring(p + Vector2(-3, -10), 34, 17)
			35:
				draw_kardan(o, p)
			34:
				spr("kp_%sf%s" % ["xy"[int(o.yon)], "_snow" if s == 3 else ""], p)
			32:
				spr(SOT[e[2].k], e[3])
			38:
				if e[4].k == 0:
					ellipse(e[3] + Vector2(2, 1), 11, 5, Color(0.08, 0.12, 0.04, 0.26))
				spr(e[2], e[3], 0.86 if e[4].k == 0 else 0.62, (e[4].i * 7 + e[4].j * 3) % 2 == 0)
			31:   # korkuluk
				ellipse(p + Vector2(1.5, 0), 6, 2.3, SHADOW)
				spr(KORK[o & 1], p, 0.82, (o & 2) != 0)
			36:
				spr(o[1], p, o[3])
			3:
				ellipse(p + Vector2(2, 0), 10, 3, Color(0.08, 0.12, 0.04, 0.22))
				if o.tx != null:
					spr(Cizim.kare("deer_walk", float(o.get("ad", 0.0))), p, 1.0, o.face < 0)
				else:
					spr("deer_graze%d" % (int(rt * 0.8 + o.x * 3) % 4), p, 1.0, o.face < 0)
				if sel_v:
					_su_izi(o, p, 12.0)
			4:
				ellipse(p + Vector2(2, 0), 11, 3.5, Color(0.08, 0.12, 0.04, 0.28))
				# ava koşarken ve kaçarken koşu, dolaşırken tırıs (gece gözleri parlar), yolu yoksa dört ayak yerde
				var dur: bool = o.path.is_empty() or o.get("du", false)
				var n := "wolf_run" if (o.tgt != null or o.leave) and not dur else ("wolf_eye" if g.is_night() else "wolf_walk")
				n = "wolf_atk2" if o.bite > 1.0 else (n + "_dur" if dur else Cizim.kare(n, float(o.get("ad", 0.0))))
				spr(n, p, 1.0, o.face < 0)
				if o.hp < 3:
					hap(Rect2(p.x - 7, p.y - 24, 14, 3), o.hp / 3.0, Color("e5481d"))
				if sel_v:
					_su_izi(o, p, 12.0)
			5:
				draw_wild(o, p)
				if sel_v:
					_su_izi(o, p, WSH[o.t][0] * 1.1)
			6:
				draw_bear(o, p)
			7:
				draw_raider(o, p)
			9:
				var ta := 1.0
				if g.trw != null:
					ta = clampf(g.trw.k, 0.0, 1.0) if g.trw.out or g.trw.path.is_empty() else 0.0
				if ta > 0.01:
					draw_trader(p, ta)
			16:
				draw_trw(o, p)
			15:
				draw_caravan(o, p)
			10:
				draw_body(p)
			13:
				spr("camp_ruin", p, 1.0)
			12:
				draw_spec(o, p, s)
				if is_same(sel, o):
					ring(p + Vector2(0, 2), 26, 12)
			14:
				draw_tribe(o, p)
			17:
				draw_mark(o, p)
			18:
				spr("hk_halka_o", p, 1.0, false, HK_MAVI if g.saga.perk.has("halkam") else Color.WHITE)
			11:
				draw_camp(o, p)
				if is_same(sel, o):
					ring(p + Vector2(0, 2), 40, 18)
			8:
				ellipse(p + Vector2(1, 0), 7, 2.4, Color(0.08, 0.12, 0.04, 0.25))
				var mv: bool = not o.path.is_empty()
				spr(Cizim.kare("dog_run", float(o.get("ad", 0.0))) if mv else "dog_sit", p, Game.Kpk.boy(g, o), o.face < 0)
	draw_birds(vr)
	draw_ambient(vr)
	draw_fx()
	draw_arrows()
	draw_field_marks(seen_f)
	draw_yik()
	draw_field_ghost()
	draw_ghost()
	# köylülerin başındaki küçük simgeler (tools/gorsel_pro.py: im_*)
	if temiz:
		badges = []
		states = []
		minds = []
		sozler = []
		warns = []
		kule_bos = []
	var rk := 0.85 * clampf(1.05 / maxf(last_zoom, 0.1), 0.5, 1.0)   # yakınlaşınca iş noktası yüzü örtecek kadar büyümesin
	for bd in badges:
		spr("im_rozet", bd[0], rk, false, bd[1])
	badges = []
	for q in crowns:
		spr("im_tac", q + Vector2(0, -1))
	crowns = []
	for q in states:
		spr(q[1], q[0], 0.85)
	states = []
	# köylü aklı: krizde kara bulut (şimşekli), ilhamda parlayan yıldız
	if Game.Dug.suruyor(g) and g.dugun.ok:
		_dugun_hava()
	for mi in minds:
		if mi[1] == "cr":
			spr("im_bulut", mi[0], 0.9)
		else:
			spr("im_ilham", mi[0], 0.9 + 0.1 * sin(rt * 6.0))
	minds = []
	for q0 in sozler:
		_soz_balonu(q0, rk)
	sozler = []
	# işini yapamayan köylünün başında turuncu "!" (nedeni kartta ve uzun basınca)
	var wb := absf(sin(rt * 4.0)) * 1.5
	for q0 in warns:
		spr("im_unlem", q0 - Vector2(0, wb))
	warns = []
	if not temiz:
		_istekler()
	# oku biten kule: büyük, sıçrayan "!" (kuleok.gd)
	for q0 in kule_bos:
		spr("im_unlem", q0 - Vector2(0, wb * 2.0), 1.5)
	kule_bos = []
	if yon_demo:
		draw_yon_gallery()
	if silah_demo:
		draw_silah_gallery()
	if rig_demo and not lod:
		draw_rig_gallery()

## Köylü ile bina: kapalı bir binanın karesine giren köylü çatının üstünde yürümez, kapıdan girer gibi silinir. İşi
## o binadaysa (alet ustası, dikişçi, şifacı, arıcı, inşaatçı…) evin önünde, herkes ayrı yerde çalışır.
const ACIK := {"field": 1, "road": 1, "trap": 1, "set": 1, "kopru": 1, "iskele": 1, "sepet": 1, "fence": 1, "wall": 1, "swall": 1, "kapi": 1, "pen": 1, "grave": 1, "oyun": 1, "kutuk": 1, "market": 1, "anit": 1, "bahce": 1, "ciceklik": 1, "mesale": 1, "flama": 1, "kafatasi": 1}
const ONDE_YER := [Vector2(-15, 9), Vector2(15, 9), Vector2(0, 15), Vector2(-27, 3), Vector2(27, 3), Vector2(-8, 20), Vector2(9, 21)]
var _onde := {}      # köylü id -> [bina, yer no, görünürlük]
var _onde_t := 0.0

## köylü bu binada, durduğu yerde çalışıyor mu
func _onde_mi(v: Dictionary, b: Dictionary) -> bool:
	if v.job == null or not v.path.is_empty():
		return false
	var ph: String = str(v.job.get("ph", ""))
	if ph == "" or ph == "go" or ph == "back":
		return false
	return not ACIK.has(b.k) if b.done else v.job.type == "build"

## köylünün çizileceği yer (x, y) ve görünürlüğü (z)
var _bk := {}   # köylü kimliği -> buzun üstüne adım (kare)
func _vil_yer(v: Dictionary, ddt: float) -> Vector3:
	var p := Game.iso(v.x, v.y)
	var e = _onde.get(v.id)
	var b = g.bld_at[clampi(floori(v.y), 0, Game.N - 1) * Game.N + clampi(floori(v.x), 0, Game.N - 1)]
	if b == null and e == null:
		# donmuş suda deliğin başında: kıyıdan buzun üstüne bir adım (yalnız görüntü)
		var bh := Vector2.ZERO
		if v.job != null and v.job.has("buz") and not v.job.has("isk") and v.job.ph != "go":
			bh = Vector2(v.job.spot.wa, v.job.spot.wb) * 0.26
		if bh != Vector2.ZERO or _bk.has(v.id):
			var bs: Vector2 = _bk.get(v.id, Vector2.ZERO).move_toward(bh, ddt * 0.6)
			_bk[v.id] = bs
			if bs == Vector2.ZERO:
				_bk.erase(v.id)
			p += Game.iso_v(bs)
		return Vector3(p.x, p.y, 1.0)
	var on: bool = b != null and _onde_mi(v, b)
	if on and v.job.type == "watch":
		return Vector3(p.x, p.y, 0.0)   # nöbetçi kulenin tepesinde (draw_tower)
	if on and (e == null or not is_same(e[0], b)):
		var dolu := {}
		for q in _onde.values():
			if is_same(q[0], b):
				dolu[q[1]] = true
		var n := 0
		while dolu.has(n):
			n += 1
		e = [b, n, 0.0]
		_onde[v.id] = e
		var f: float = ONDE_YER[n % ONDE_YER.size()].x
		if f != 0.0:
			v.face = 1 if f < 0.0 else -1   # yüzü binaya
	if e != null:
		e[2] = move_toward(e[2], 1.0 if on else 0.0, ddt * 5.0)
		if on or e[2] > 0.0:
			var c: Vector2 = Game.iso(e[0].i + 0.5, e[0].j + 0.5) + ONDE_YER[e[1] % ONDE_YER.size()]
			return Vector3(c.x, c.y, e[2])
		_onde.erase(v.id)
	if b == null or not b.done or ACIK.has(b.k):
		return Vector3(p.x, p.y, 1.0)
	var fx := fposmod(v.x, 1.0)
	var fy := fposmod(v.y, 1.0)
	return Vector3(p.x, p.y, 1.0 - smoothstep(0.03, 0.22, minf(minf(fx, 1.0 - fx), minf(fy, 1.0 - fy))))

## dokunma için köylünün ekranda göründüğü yer; binanın içindeyse (görünmüyorsa) çok uzak
func vil_nerede(v: Dictionary) -> Vector2:
	var q := _vil_yer(v, 0.0)
	return Vector2(q.x, q.y) if q.z > 0.3 else Vector2(1e6, 1e6)

## taşkında suyun içinde duran canlı: ayakları suyun altında kalır, çevresinde halkalar yayılır
func _su_izi(o: Dictionary, p: Vector2, w: float) -> void:
	if not Game.Sel.suda(g, floori(o.x), floori(o.y)):
		return
	_oval(p + Vector2(0, -1.0), w * 1.25, w * 0.42, Color(0.15, 0.40, 0.48, 0.80))
	_oval(p + Vector2(0, -0.4), w, w * 0.30, Color(0.17, 0.44, 0.52, 0.95))
	for q in 2:
		var u := fmod(rt * 0.55 + q * 0.5 + p.x * 0.013, 1.0)
		draw_set_transform(p + Vector2(0, -1.0), 0.0, Vector2(1.0, 0.36))
		draw_arc(Vector2.ZERO, w * (0.55 + 0.75 * u), 0.0, TAU, 20, Color(0.80, 0.93, 0.95, 0.40 * (1.0 - u)), 0.9, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func _orman_alani(i: int, j: int, belirgin: bool) -> void:
	var R: int = Game.Orm.R
	var c := Color(0.45, 0.85, 0.35)
	zquad(maxi(0, i - R), maxi(0, j - R), mini(Game.N - 1, i + R), mini(Game.N - 1, j + R), Color(c, 0.16 if belirgin else 0.04), Color(c, 0.9 if belirgin else 0.4))

var kule_bos: Array = []
var temiz := false   # fotoğraf ve köy kartı: işaretsiz, göstergesiz manzara
var _cift := 0   # bu karede çizilen saban çifti
var badges: Array = []
var states: Array = []   # üşüme/hastalık: [yer, resim]
var crowns: Array = []
var minds: Array = []

func _mind_icon(v: Dictionary) -> String:
	if v.get("cr", "") != "":
		return "cr"
	if int(v.get("insp", -1)) == g.day:
		return "in"
	return ""
var warns: Array = []

const GALLERY := [["walk", ""], ["walk", "", 0.25], ["carry", "c_berry"], ["carryb", "b_wood"], ["spear", "spear"], ["elder", "staff"], ["chop", "axe"], ["mine", "hammer"], ["bend", ""], ["kneel", ""], ["sit", ""], ["fish", "rod"], ["dance", ""], ["mizrakla", "sl_miz1", 1.0, {"zir": "sl_zirh0", "kal": 2}], ["idle", ""], ["okla", "sl_yay"], ["vur", "sl_topuz2", 1.0, {"kal": 2, "zir": "sl_zirh1"}], ["savur", "sl_sapan"], ["durus", "sl_miz3", 1.0, {"kal": 1}], ["durus", "sl_yay"]]

const SILAH_G := [["durus", "sl_sopa", {}], ["durus", "sl_miz0", {"zir": "sl_zirh0", "kal": 1}], ["spear", "sl_miz1", {"kal": 1}], ["durus", "sl_yay", {}], ["durus", "sl_topuz0", {"zir": "sl_zirh0", "kal": 1}], ["durus", "sl_sapan", {}],
	["mizrakla", "sl_miz2", {"zir": "sl_zirh1", "kal": 2}], ["mizrakla", "sl_miz3", {"zir": "sl_zirh1"}], ["okla", "sl_yay", {"ok": "sl_ok2"}], ["vur", "sl_topuz2", {"zir": "sl_zirh1", "kal": 2}], ["vur", "sl_topuz1", {}], ["savur", "sl_sapan", {"zir": "sl_zirh0"}]]
var silah_demo := false   # #demosilah

func draw_silah_gallery() -> void:
	var base := _view_rect().get_center() + Vector2(-88, -8)
	for q in SILAH_G.size():
		var e: Array = SILAH_G[q]
		var P := Rig.pose(e[0], rt + q * 0.31)
		if e[0] == "spear":
			P.tool = PI - 0.1 - P.uan - P.eln
		elif e[1] == "sl_sapan" and e[0] == "durus":
			P.tool = -P.uan - P.eln
		var p := base + Vector2((q % 6) * 35, (q / 6) * 46)
		ellipse(p + Vector2(2, 1), 7, 3, Color(0.08, 0.12, 0.04, 0.28))
		Rig.draw(self, atlas2, SP, _look("m" if q % 2 == 0 else "f", q), P, p, 1.0, 1.0, Color.WHITE, e[1], float(P.tool), e[2])

var yon_demo := false   # #demoyon
const YON_G := [["walk", ""], ["carry", "c_berry"], ["carryb", "b_wood"], ["spear", "sl_miz1", {"zir": "sl_zirh0", "kal": 1}], ["walk", "", {"zir": "sl_kurk", "kurk": true}], ["elder", "staff"], ["idle", ""], ["sit", ""], ["dance", ""], ["durus", "sl_yay", {"kal": 1}], ["carry", "c_water", {"zir": "sl_kurk", "kurk": true}], ["walk", ""]]

var giysi_demo := ""   # #demoyonm / #demoyonf: bütün yetişkin görünüşleri iş renginde, önden, yandan, arkadan
func draw_yon_gallery() -> void:
	var o := _view_rect()
	draw_rect(o, Color("6d7d52"))
	if giysi_demo != "":
		var R: Array = Game.ROLE_COL.keys()
		for q in 60:
			var P := Rig.pose(["idle", "anlat", "walk"][(q / 3) % 3], rt + q * 0.7)
			var p := o.get_center() + Vector2(-160 + (q / 3 % 7) * 53.0 + (q % 3 - 1) * 16.5, -26 + (q / 21) * 46)
			ellipse(p + Vector2(0, 1), 7, 3, Color(0.08, 0.12, 0.04, 0.28))
			Rig.draw(self, atlas2, SP, _look(giysi_demo, q / 3), P, p, 1.0, 1.0, Color.WHITE, "", 1.4, {"yon": [1, 0, -1][q % 3], "kum": _kumas_rengi(R[(q / 3 * 5) % R.size()], "")})
		return
	for q in YON_G.size() * 3:
		var e: Array = YON_G[q / 3]
		var y := q % 3
		var P := Rig.pose(e[0], rt + (q / 3) * 0.41)
		if e[0] == "spear":
			P.tool = PI - 0.1 - P.uan - P.eln
		elif e[0] == "elder":
			P.tool = 3.14
		var ek: Dictionary = (e[2] as Dictionary).duplicate() if e.size() > 2 else {}
		ek.yon = [1, 0, -1][y]
		var p := o.get_center() + Vector2(-172 + (q / 3 % 4) * 92 + y * 27, -34 + (q / 12) * 50)
		ellipse(p + Vector2(0, 1), 7, 3, Color(0.08, 0.12, 0.04, 0.28))
		var cl: String = ["m", "f", "m", "f", "c"][(q / 3) % 5]
		Rig.draw(self, atlas2, SP, _look(cl, q / 3 * 3 + 1), P, p, 1.0 if (q / 3) % 2 == 0 else -1.0, 0.68 if cl == "c" else 1.0, Color.WHITE, e[1], float(P.tool), ek)

func draw_rig_gallery() -> void:
	var vr := _view_rect()
	var base := vr.get_center() + Vector2(-88, -40)
	for q in GALLERY.size():
		var gq: Array = GALLERY[q]
		var P := Rig.pose(gq[0], rt * (0.6 if gq.size() == 3 else 1.0))
		var p := base + Vector2((q % 5) * 44, (q / 5) * 40)
		ellipse(p + Vector2(2, 1), 7, 3, Color(0.08, 0.12, 0.04, 0.28))
		var cl: String = ["m", "f", "c"][q % 3]
		var pre: String = ("p%s%02d" % [cl, q % rig_looks[cl]]) if rig_looks.get(cl, 0) > 0 else "px_" + cl
		var tl: float = float(P.tool)
		if gq[0] == "elder":
			tl = 3.14
		Rig.draw(self, atlas2, SP, pre, P, p, 1.0, 0.68 if q % 3 == 2 else 1.0, Color.WHITE, gq[1], tl, gq[3] if gq.size() > 3 else {})
		draw_string(ThemeDB.fallback_font, p + Vector2(-14, 10), gq[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color.WHITE)
var ghost_ok := false

var _risk := {}
var _risk_k := -1

func _set_yeri(p: Vector2) -> void:
	var key: int = g.bld.size() * 100000 + g.day * 10 + Game.Sel.setler(g).size()
	if key != _risk_k:
		_risk_k = key
		_risk = Game.Sel.bolge(g)
	for q in _risk:
		var i: int = q % Game.N
		var j: int = q / Game.N
		if absi(i - hover.x) < 16 and absi(j - hover.y) < 16:
			var kr: bool = Vector2(i - hover.x, j - hover.y).length() <= Game.Sel.YARICAP
			dia(Game.iso(i + 0.5, j + 0.5), Color(0.55, 0.95, 0.5, 0.42) if kr else Color(0.3, 0.62, 0.95, 0.34))
	var r: float = Game.Sel.YARICAP * 45.0
	ring(p, r, r * 0.5)

## inşa kipinde seçilen karede binanın yarı saydam hayaleti
func draw_ghost() -> void:
	if mode == "" or mode == "goto" or Game.WALLS.has(mode) or mode == "road" or not g.inb(hover.x, hover.y):
		return
	var k: String = mode
	if mode == "move":
		if sel == null or not sel.has("k"):
			return
		k = sel.k
	var p := Game.iso(hover.x + 0.5, hover.y + 0.5)
	var col := Color(0.92, 1, 0.86, 0.85) if ghost_ok else Color(1, 0.5, 0.45, 0.7)
	if k != "field":   # gece de seçilsin: yerde nefes alan parlak çerçeve
		var hr := Vector2(32, 16) * (1.12 + 0.06 * sin(rt * 5.0))
		var ho := p
		draw_polyline(PackedVector2Array([ho + Vector2(0, -hr.y), ho + Vector2(hr.x, 0), ho + Vector2(0, hr.y), ho + Vector2(-hr.x, 0), ho + Vector2(0, -hr.y)]), Color(0.75, 1.0, 0.55, 0.95) if ghost_ok else Color(1.0, 0.4, 0.3, 0.95), 2.0, true)
	if k == "field":
		return
	if k == "kapi":
		spr("kapi_%s0" % "xy"[Game.Kapi.yon(g, hover.x, hover.y)], p, 1.0, false, col)
		return
	if k == "kopru" or k == "iskele":
		var kb := Game.Kop.bul(g, hover.x, hover.y) if k == "kopru" else Game.Isk.bul(g, hover.x, hover.y)
		if not kb.is_empty():
			kb.done = true
			for q in maxi(kb.w, kb.h):
				var c := Vector2i(kb.i + (0 if kb.yon else q), kb.j + (q if kb.yon else 0))
				draw_kopru(kb, Game.iso(c.x + 0.5, c.y + 0.5), c, 0, col)
				spr("kp_%sf" % "xy"[int(kb.yon)], Game.iso(c.x + 0.5, c.y + 0.5), 1.0, false, col)
		return
	if k == "set":      # korunacak yer ve taşkında su altında kalacak kareler
		_set_yeri(p)
	if k in ["well", "trap", "forester", "grave", "shaman", "menhir"]:   # yerinde nasıl çizilecekse öyle, saydam
		dia(p, col * Color(1, 1, 1, 0.45))
		spr("b_" + k, p, 1.0, false, col)
	elif k == "tower" or k == "anit":
		spr("b_" + k, p, 1.0, false, col)
		if k == "tower":
			spr("b_tower_f", p, 1.0, false, col)
	else:
		spr("b_" + k, p + Vector2(0, 4), 1.0, false, col)

const MOLOZ := [Vector2(3.0, -2.6), Vector2(-5.5, -1.4), Vector2(6.8, 0.2), Vector2(-1.2, 1.0), Vector2(3.4, 2.6)]

func draw_res(o: Dictionary, p: Vector2, s: int) -> void:
	var z: float = o.sz
	match o.k:
		"tree":
			if o.amt > 0 or not o.has("fd"):
				ellipse(p + Vector2(7, 2), 22 * z, 8 * z, SHADOW)
			if o.amt <= 0 and o.has("fd"):   # ormancının diktiği fidan: günden güne büyür
				var fk: float = 0.2 + 0.42 * minf(1.0, o.rg / 20.0)
				var ft: Array = tree_tab[agac_no(o)]
				ellipse(p + Vector2(1, 1), 7, 3, Color(0.2, 0.13, 0.07, 0.5))
				spr(ft[0], p, fk * z, z > 1.02, ft[1])
			elif o.amt <= 0:
				spr("r_stump", p, 0.32 * z, false, Color(0.35, 0.3, 0.28) if o.get("burnt", false) else Color.WHITE)
			elif o.get("burn", 0.0) > 0.0:
				spr("r_pine_dry" if o.v == 0 else "r_oak3", p, 0.78 * z, z > 1.02, Color(0.42, 0.34, 0.30) if o.v == 0 else Color(0.36, 0.28, 0.24))
				flame(p + Vector2(1, -8 * z), 0.9 * z, o.i + 5)
				flame(p + Vector2(0, -30 * z), 1.1 * z, o.i)
				flame(p + Vector2(-8, -18 * z), 0.8 * z, o.j + 2)
				flame(p + Vector2(9, -22 * z), 0.7 * z, o.i + o.j)
			else:
				var tb: Array = tree_tab[agac_no(o)]
				spr(tb[0], p, 0.78 * z, z > 1.02, tb[1])
		"rock":
			if o.amt <= 0:   # taşı bitti: yerinde birkaç kırık parça ve ezik toprak kalır
				var hm: int = absi((o.i * 73856093) ^ (o.j * 19349663))
				ellipse(p + Vector2(0, 0.6), 9.5, 3.8, Color(0.30, 0.25, 0.17, 0.30))
				for q in 5:
					spr("r_rock2" if (hm >> q) % 2 == 0 else "r_rock", p + MOLOZ[q] + Vector2(float((hm >> (q * 3)) % 5) - 2.0, float((hm >> (q * 2 + 4)) % 3) * 0.7 - 0.7), 0.065 + 0.016 * float((hm >> (q * 2)) % 4), (hm >> (q + 2)) % 2 == 1)
			else:
				var zz: float = z * (0.55 + 0.45 * o.amt / o.max)
				ellipse(p + Vector2(4, 2), 15 * zz, 5.5 * zz, SHADOW)
				var hr := "hl_rock%d" % ((o.i * 7 + o.j * 13) % 4)
				var kh: int = absi((o.i * 73856093) ^ (o.j * 19349663)) % 7
				if SP.has(hr) and g.T(o.i, o.j).get("hl", false):
					spr(hr, p, 0.8 * zz, o.v == 1)
				elif kh > 2 and float(o.amt) / o.max > 0.5:   # kaya öbekleri (tools/blender/cesit.py)
					spr(KAYA[kh - 3], p, 0.55 * zz, o.v == 1)
				else:
					spr("r_rock" if float(o.amt) / o.max > 0.5 else "r_rock2", p, 0.55 * zz, o.v == 1)
		"bush":
			if o.has("to"):   # yabani ekin öbeği (toplanınca ve kışın birkaç kuru tutam kalır)
				if s == 3 or o.amt <= 0:
					var hy: int = absi((o.i * 73856093) ^ (o.j * 19349663))
					for q in 5:
						var ty := Vector2(float((hy >> q) % 23) - 11.0, float(q) * 2.6 - 6.0 + float((hy >> (q + 5)) % 3))
						spr("ot%d_%d" % [(hy + q) % 4, 2 if s >= 2 or q % 2 == 0 else 0], p + ty, 0.85 + 0.12 * (q % 3), (hy >> q) % 2 == 0, Color(1.0, 0.98, 0.95))
					return
				ellipse(p + Vector2(2, 1), 15, 6, Color(SHADOW, 0.2))
				var yr: Array = EKS[o.to]
				var ys: int = yr[3] if s == 2 else yr[2]
				ekin_kare(p, ys, (o.i + o.j) % 4, Color.WHITE, 0.74)
				return
			ellipse(p + Vector2(3, 1), 11 * z, 4 * z, SHADOW)
			spr("r_bush1" if o.amt > 0 else "r_bush0", p, 0.42 * z, o.v == 1)


## ağacın resmi ve rengi yalnız türüne, karesine (4 hâl) ve güne bağlı: her karede bir kez hazırlanır
var tree_tab: Array = []

const KAYA := ["r_kaya0", "r_kaya1", "r_kaya2", "r_kaya3"]
const TUR_Y := ["hus", "ihl", "hus", "ihl"]   # yapraklıların ikinci yarısı: huş ve ıhlamur
const TUR_I := ["kok", "sca", "kok", "kok"]   # iğnelilerinki: köknar ve sarıçam

## ağacın tablodaki yeri: yapraklılar 0–7, iğneliler 8–15 (ilk dördü meşe/çam, sonraki dördü öbür türler).
## Türler tek tek değil öbek öbek değişir: korularda aynı tür bir arada durur, arada karışır.
func agac_no(o: Dictionary) -> int:
	var h: int = absi((o.i * 73856093) ^ (o.j * 19349663))
	var ob: int = absi(((o.i / 6) * 83492791) ^ ((o.j / 6) * 19349663)) % 4
	return (8 if o.v == 0 else 0) + (4 if (h >> 4) % 4 < [1, 3, 2, 1][ob] else 0) + (o.i * 7 + o.j * 13) % 4

func _tree_prep(s: int) -> void:
	tree_tab.clear()
	for q in 16:
		if q % 8 >= 4:
			var ig := q >= 12
			var ad := "r_%s_%s" % [TUR_I[q - 12] if ig else TUR_Y[q - 4], "kis" if s == 3 else ("guz" if s == 2 and not ig else "yaz")]
			var rk := Color.WHITE
			if s != 3 and ig:
				rk = [Color(1.06, 1.08, 0.96), Color.WHITE, Color(1.04, 0.98, 0.9)][s] * (0.94 if q % 2 == 0 else 1.0)
			elif s == 0:
				rk = Color(1.22, 1.16, 0.95)   # taze bahar yaprağı
			elif s == 2 and q % 4 >= 2:
				rk = Color(1.04, 0.90, 0.82)   # aynı türün ikinci ağacı biraz daha kızıl
			tree_tab.append([ad, rk])
			continue
		var o := {"v": 0 if q >= 8 else 1, "i": 0, "j": q % 4}   # (0*7 + j*13) % 4 == j
		var n := tree_spr(o, s)
		var c := tree_tint(o, s)
		if n == "r_oak0":
			c *= Color(0.70, 0.80, 0.62)   # bahar meşesi resmi çok açık sarı-yeşil: koyulaştır
		tree_tab.append([n, c])

func tree_spr(o: Dictionary, s: int) -> String:
	# mevsim resimleri: karlı/taze/kuru çam; kızıl, sarı, dökülen meşe; çiçekli ağaç
	var h: int = (o.i * 7 + o.j * 13) % 4
	if o.v == 0:
		if s == 3:
			return "r_pine_snow" if g.snow > 0.85 else "r_pine_snow1"
		if g.wk() == "drought" and h == 0:
			return "r_pine_dry"
		return "r_pine_spring" if s == 0 else "r_pine"
	if s == 2:
		if (g.season() == 3 or g.day % Game.SDAYS >= 3) and h != 0:
			return "r_oak_fall"   # sonbahar sonu: yapraklar dökülüyor
		return ["r_oak2", "r_oak_red", "r_oak_yellow", "r_oak_red"][h]
	if s == 0 and h == 1:
		return "r_oak_bloom"
	return "r_oak%d" % s

func tree_tint(o: Dictionary, s: int) -> Color:
	# mevsim renkleri: sonbaharda her meşe biraz farklı, ilkbaharda taze yeşil, kışın çam kar altında
	var h: int = (o.i * 7 + o.j * 13) % 4
	# resimler artık mevsimi taşıyor; yalnız hafif ton farkı kalsın
	if o.v == 0 or s == 3:
		return Color.WHITE
	return Color(0.94 + h * 0.02, 1.0, 0.95 + h * 0.01)

func smoke(p: Vector2, seed: float, k: float) -> void:
	# bacadan yükselen duman: yumuşak, dağılan topaklar; kışın ve gece daha yoğun
	var dens := smoke_d
	var s7 := int(seed * 7.0)
	for q in 5:
		var ph := fmod(rt * 0.2 + q * 0.2 + seed, 1.0)
		var c := p + Vector2(sin(ph * 5.0 + seed * 3.0) * 2.5 + ph * ph * 18.0, -ph * 48.0 * k)
		var r := (4.0 + ph * 12.0) * k
		var a := dens * pow(1.0 - ph, 1.3) * minf(1.0, ph * 7.0)
		puff((q + s7) % 3, c, r, Color(0.9, 0.89, 0.87, a))

var _puf: Array = []
var smoke_d := 0.62   # bu karenin duman yoğunluğu

func puff(v: int, c: Vector2, r: float, col: Color) -> void:
	if _puf.is_empty():
		for q in 3:
			var z: Array = SP["duman%d" % q]
			_puf.append(Rect2(z[0], z[1], z[2], z[3]))
	draw_texture_rect_region(Cizim.SAYFA.duman0, Rect2(c.x - r, c.y - r * 0.9, r * 2.0, r * 1.8), _puf[absi(v)], col)

func puddle(p: Vector2, h: int) -> void:
	# yağmur sonrası su birikintisi: kururken küçülüp solar, yağarken halkalanır
	var w := smoothstep(0.22, 0.75, float(g.wet))
	var k := (0.55 + 0.35 * w) * (0.75 + float(h % 5) * 0.09)
	var c := p + Vector2(float((h >> 3) % 15) - 7.0, float((h >> 7) % 7) - 3.0)
	spr("golcuk%d" % ((h >> 11) & 3), c, k, (h >> 5) & 1 == 1, Color(1, 1, 1, w))
	if g.wk() == "rain":
		for q in 2:
			var ph := fmod(rt * 1.1 + float(h % 97) * 0.17 + q * 0.5, 1.0)
			var rr := (0.8 + ph * 3.6) * k
			var m := c + Vector2(float((h >> (q + 2)) % 9) - 4.0, float((h >> (q + 6)) % 3) - 1.0) * k
			draw_set_transform(m, 0.0, Vector2(1.0, 0.45))
			draw_arc(Vector2.ZERO, rr, 0.0, TAU, 14, Color(0.86, 0.92, 0.95, 0.42 * (1.0 - ph) * w), 0.55, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)

# Çağa göre bina resmi: b_<tür>_a<çağ> varsa onu, yoksa bir önceki çağınkini, en sonda b_<tür>.
# Yükseltilmiş kulübe/depo için b_longhouse / b_granary (çağlı ya da çağsız) aranır.
const UPG_SP := {"hut": "b_longhouse", "store": "b_granary", "rack": "b_tutsu"}
var _bn_cache := {}
var _bn_age := -1

func age_sp(k: String) -> String:
	# çağa göre resim adı: b_<k>_a<çağ>, yoksa önceki çağınki, en sonda b_<k>
	for a in range(g.age, 0, -1):
		var n := "b_%s_a%d" % [k, a]
		if SP.has(n):
			return n
	return "b_" + k

func bname(b: Dictionary) -> String:
	if _bn_age != g.age:
		_bn_age = g.age
		_bn_cache.clear()
	var key: String = b.k + ("+" if b.lv >= 2 else "")
	if _bn_cache.has(key):
		return _bn_cache[key]
	var res: String = "b_" + b.k
	var found := false
	if b.lv >= 2 and UPG_SP.has(b.k):
		for a in range(g.age, -1, -1):
			var n: String = UPG_SP[b.k] + ("_a%d" % a if a > 0 else "")
			if SP.has(n):
				res = n
				found = true
				break
	if not found:
		for a in range(g.age, 0, -1):
			var n: String = "b_%s_a%d" % [b.k, a]
			if SP.has(n):
				res = n
				break
	_bn_cache[key] = res
	return res

func draw_bld(b: Dictionary, p: Vector2, s: int) -> void:
	var prog: float = 1.0 if b.done else b.prog / maxf(0.01, Game.BD[b.k].work)
	if b.k == "fire":
		var fn := age_sp("fire")
		if not lod and Game.Yem.kavruluyor(g):   # kenarda yassı taşta fındık kavrulur
			spr("fn_tas", p + Vector2(-25, 15), 0.95)
		if g.sonuk():   # yakacak bitti: ateş söndü
			if fn == "b_fire" and SP.has("fire_ring"):
				spr("fire_ring", p + Vector2(0, 2), 1.05, false, Color(0.62, 0.64, 0.7))
			else:
				spr(fn, p + Vector2(0, 4), 1.0, false, Color(0.5, 0.53, 0.6))
			return
		if fn != "b_fire":
			# çağın ocağı: resim + üstünde titrek küçük alev
			spr(fn, p + Vector2(0, 4))
			flame(p + Vector2(0, [0.0, -2.0, -8.0, -4.0, -6.0][mini(g.age, 4)]), 0.45, 0.0)
		else:
			if SP.has("fire_ring"):
				# taş halka sabit, yalnız alev kareleri değişir (yumuşak geçişle)
				var ft := rt * 7.0
				var fk := int(ft) % 4
				var fa := ft - floorf(ft)
				spr("fire_ring", p + Vector2(0, 2), 1.05)
				spr("fire_fl%d" % fk, p + Vector2(0, 2), 1.05)
				spr("fire_fl%d" % ((fk + 1) % 4), p + Vector2(0, 2), 1.05, false, Color(1, 1, 1, fa))
			else:
				spr("fire%d" % (int(rt * 7) % 4), p + Vector2(0, 2), 1.05)
		return
	if b.k == "road":
		# taş döşeli yol: yumuşak kenarlı resim komşu karelerle kaynaşır (yapılırken soluk)
		spr("yol%d%s" % [(b.i * 7 + b.j * 13) % 4, "_snow" if s == 3 else ""], p, 1.0, false, Color(1, 1, 1, 0.35 + 0.65 * prog))
		if not b.done and b.prog > 0.0:   # sırada bekleyen onlarca karenin üstü boş çubukla dolmasın
			bar(p + Vector2(0, -18), prog)
		return
	if Game.Sus.sus_mu(b.k):
		if b.k != "ciceklik":
			ellipse(p + Vector2(2, 1), 13 if b.k == "kutuk" else 7, 5 if b.k == "kutuk" else 3, Color(SHADOW, 0.3))
		spr("b_" + b.k, p, 1.0, false, Color(1, 1, 1, 0.35 + 0.65 * prog))
		if not b.done:
			bar(p + Vector2(0, -34 if b.k in ["ciceklik", "kutuk"] else -50), prog)
		elif b.k == "mesale" and (g.day_frac() > 0.74 or g.day_frac() < 0.24):
			flame(p + Vector2(0, -26), 0.34, b.i + b.j * 0.3)
		return
	if b.k == "kapi":
		var ky: String = "xy"[Game.Kapi.yon(g, b.i, b.j)]
		var ac: bool = b.done and Game.Kapi.acik(g, b)
		ellipse(p + Vector2(2, 1), 20, 6, Color(SHADOW, 0.25))
		spr("kapi_%s%d" % [ky, 1 if ac else 0], p, 1.0, false, Color(1, 1, 1, 0.35 + 0.65 * prog))
		if not b.done:
			bar(p + Vector2(0, -52), prog)
		return
	if b.k == "bahce":
		var br: String = Game.Bah.resim(g, b, s)
		ellipse(p + Vector2(3, 1), 10 if br == "bh_fidan" else 21, 4 if br == "bh_fidan" else 9, Color(SHADOW, 0.3))
		# kışın genç ağaç ve fidan da yapraksızdır: büyük ağacın kış resmi küçültülür
		var bk: float = [0.4, 0.68, 1.0][Game.Bah.evre(g, b) if b.done else 0] if s == 3 else 1.0
		spr("bh_kis" if s == 3 else ("bh_fidan" if not b.done else br), p, bk, false, Color(1, 1, 1, 0.35 + 0.65 * prog))
		if not b.done:
			bar(p + Vector2(0, -34), prog)
		return
	if b.k == "ari":
		spr("s_ari" if not b.done else "b_ari", p)
		if not b.done:
			bar(p + Vector2(0, -34), prog)
		else:
			_arilar(b, p, s)
		return
	if b.k == "oyun":
		draw_oyun(b, p, prog, s)
		return
	if b.k == "fence" or b.k == "wall" or b.k == "swall":
		draw_wall(b, p, prog, s)
		return
	if b.k == "tower":
		draw_tower(b, p, prog)
		return
	if b.k == "anit":
		draw_anit(b, p, prog, s)
		return
	if b.k == "well":
		draw_well(b, p, prog, s)
		return
	if b.k == "grave":
		draw_grave(b, p, prog, s)
		if not g.anma.c.is_empty() and not lod:
			_mezar_cicek(b, p)
		return
	if b.k == "forester":
		draw_forester(b, p, prog, s)
		return
	if b.k == "trap":
		draw_trap(b, p, prog, s)
		return
	if b.k == "shaman":
		draw_shaman(b, p, prog, s)
		return
	if b.k == "menhir":
		draw_menhir(b, p, prog, s)
		return
	if b.k == "market":
		draw_market(b, p, prog, s)
		return
	if b.k == "sepet":
		_sepet(b, p, prog)
		return
	if b.k == "odunluk":
		# istif stokla birlikte büyür ve erir (tools/blender/yapilar.py: odunluk)
		ellipse(p + Vector2(5, 4), 30, 12, SHADOW)
		if b.done:
			spr(ODL[Game.Odun.kat(g)], p + Vector2(0, 2))
		else:
			spr("s_odunluk", p + Vector2(0, 2))
			if prog > 0.55:
				spr("odl0", p + Vector2(0, 2), 1.0, false, Color(1, 1, 1, (prog - 0.55) / 0.45))
			bar(p + Vector2(0, -60), prog)
		return
	if VEC.has(b.k):
		_al = 0.35 + 0.65 * prog
		call("b_" + b.k, b, p, s)
		_al = 1.0
		if not b.done:
			bar(p + Vector2(0, -50), prog)
		return
	if b.get("burn", 0.0) > 0.0:
		_flames_after = true
	var bs: Array = SHB.get(b.k, [36, 14])
	if bs[0] > 0:
		ellipse(p + Vector2(bs[0] * 0.2, bs[1] * 0.5), bs[0], bs[1], SHADOW)
	if b.done:
		var bn := bname(b)
		if not _cesitler(bn).is_empty():
			_ev(b, bn, p)
		elif b.lv >= 2 and bn.begins_with("b_" + b.k):
			# uzun ev / ambar resmi yoksa: iki bina yan yana
			spr(bn, p + Vector2(-18, -4), 0.78)
			spr(bn, p + Vector2(4, 6), 1.08)
		else:
			spr(bn, p + Vector2(0, 4))
		if b.up:
			bar(p + Vector2(0, -60), b.uprog / Game.UPG[b.k].work)
	else:
		if not SP.has("s_" + b.k):   # iskele resmi olmayan (toprak set): kendisi belirerek yükselir
			spr("b_" + b.k, p + Vector2(0, 4), 1.0, false, Color(1, 1, 1, 0.35 + 0.65 * prog))
			bar(p + Vector2(0, -28), prog)
			return
		spr("s_" + b.k, p + Vector2(0, 4))
		if prog > 0.55:
			if not _cesitler(bname(b)).is_empty():
				_ev(b, bname(b), p, (prog - 0.55) / 0.45)
			else:
				spr(bname(b), p + Vector2(0, 4), 1.0, false, Color(1, 1, 1, (prog - 0.55) / 0.45))
		bar(p + Vector2(0, -60), prog)

const ODL := ["odl0", "odl1", "odl2", "odl3", "b_odunluk"]
const SOT := ["sot0", "sot1", "sot2"]
const ZIN_ES := {"ogut": "degirmen", "firin": "hamur", "derici": "gerpost"}   # zincir işçisinin önündeki eşya

func vil_sprite(v: Dictionary) -> Array:
	var j = v.job
	var walking: bool = not v.path.is_empty()
	if v.child:
		return ["v_child", walking or (j != null and (j.type == "hearth" or j.type == "dance") and j.ph != "go")]
	if v.carry != null:
		if v.carry.r == "wa" and SP.has("v_c_water"):
			# su: kimi omzunda testiyle, kimi başında kapla taşır
			return ["v_c_water2" if int(v.get("id", 0)) % 2 == 1 else "v_c_water", walking]
		return [CARRY_SPR.get(v.carry.k, CARRY_SPR.get(v.carry.r, "v_c_berry")), walking]
	if j != null and not walking:
		if j.type == "gather" and j.ph == "work":
			return ["v_chop" if j.node.k == "tree" else ("v_build" if j.node.k == "rock" else "v_grind"), false, true]
		if (j.type == "build" or j.type == "imece") and j.ph == "work":
			return ["v_build", false, true]
		if j.type == "farm" and j.ph == "work":
			return ["v_grind", false, true]
		if (j.type == "fish" or j.type == "water") and j.ph == "kir":
			return ["v_build", false, true]
		if j.type == "fish" and j.ph == "work":
			return ["v_fish1" if int(v.an / 1.6) % 3 == 2 else "v_fish0", false]
		if j.type == "dance" and j.ph == "work":
			return ["v_walk%d" % (int(v.an * 6) % 4), true]
		if (j.type == "hearth" and j.ph == "sit") or j.type == "rest" or (j.type == "bos" and j.k != "sohbet"):
			return ["v_craft", false]
		if (j.type == "shaman" or j.type == "bury") and j.ph != "go" and j.ph != "back":
			return ["v_craft" if j.type == "shaman" else "v_build", false, true]
		if j.type == "water" and j.ph == "draw":
			if SP.has("v_pull"):
				return ["v_pull" if j.b != null else "v_fill", false, true]
			return ["v_grind", false, true]
		if (j.type == "yar" or j.type == "kaz") and j.ph == "work":
			return ["v_chop", false, true]
		if (j.type == "ot" or j.type == "zin" or j.type == "dik" or j.type == "bakim") and j.ph == "work":
			return ["v_grind", false, true]
		if j.type == "clay":
			return ["v_craft" if j.ph == "shape" else "v_grind", false, true]
		if j.type == "fight":
			return ["v_hunter", false, true]
		if j.type == "craft" and j.ph == "work":
			return ["v_craft", false, true]
		if j.type == "watch":
			return ["v_hunter", false]
		if (j.type == "heal" or j.type == "tame") and j.ph == "work":
			return ["v_grind", false, true]
	if v.role == "hunt":
		return ["v_hunter", walking]
	if v.age >= 55:
		return ["v_elder", walking]
	if walking:
		return ["v_walk%d" % (int(v.an * 7) % 4), false]
	return ["v_walk0", false]

var rig_demo := false   # #demorig: herkes geçici parçalarla eklemli çizilir
const RIG_CARRY := {"findik": "c_grain", "mantar": "c_berry", "bal": "c_clay", "elma": "c_berry", "w": "b_wood", "s": "c_stone", "berry": "c_berry", "grain": "c_grain", "meat": "c_meat", "fish": "c_fish", "clay": "c_clay", "wa": "c_water", "body": "c_hide", "hide": "c_hide", "deri": "c_hide", "kemik": "c_stone", "cevher": "c_stone", "ok": "b_wood", "milk": "c_clay", "li": "c_lif", "lif": "c_lif", "ot": "c_ot"}

var _look_n := {}   # sınıf -> hazır ön ekler (her karede yazı biçimlememek için)
var _role_c := {}   # görev -> rozet rengi

func _rozet_rengi(r: String) -> Color:
	var c = _role_c.get(r)
	if c == null:
		c = Color(Game.ROLE_COL.get(r, "ffffff"))
		_role_c[r] = c
	return c

## görevin giysi rengi (rozetle aynı ton, bitki boyası gibi biraz sönük). İşsizin süslü renkli giysisi boyasız kumaşa döner:
## köyde renk hep bir iş demektir; sade giysiler olduğu gibi kalır (null).
const BOYASIZ := Color(0.80, 0.70, 0.55)
const RENKLI := {"pm05": 1, "pf03": 1, "pf05": 1, "pf07": 1}
var _kumas_c := {}

func _kumas_rengi(r: String, pre: String):
	if r == "":
		if not _kumas_c.has(pre):
			_kumas_c[pre] = BOYASIZ if RENKLI.has(pre) or pre.substr(2).to_int() >= 12 else null
		return _kumas_c[pre]
	var c = _kumas_c.get(r)
	if c == null:
		c = Color(Game.ROLE_COL.get(r, "ffffff"))
		c = Color.from_hsv(c.h, c.s * 0.78, clampf(c.v, 0.50, 0.86))
		_kumas_c[r] = c
	return c

func rig_prefix(v: Dictionary) -> String:
	var cls: String = "c" if v.child else str(v.get("sx", "m"))
	if rig_demo and rig_looks.get(cls, 0) == 0:
		return "px_" + cls
	var nl: int = rig_looks.get(cls, 0)
	if nl == 0:
		return ""
	var nm: Array = _look_n.get(cls, [])
	if nm.size() != nl:
		nm = range(nl).map(func(q): return "p%s%02d" % [cls, q])
		_look_n[cls] = nm
	return nm[int(v.get("lk", 0)) % nl]

var rig_looks := {}   # sınıf başına kaç görünüş parçası var (m, f, c)
func count_looks() -> void:
	for cls in ["m", "f", "c"]:
		var nl := 0
		while SP.has("p%s%02d_body" % [cls, nl]):
			nl += 1
		rig_looks[cls] = nl

const SALDIRI := {"": "mizrakla", "mizrak": "mizrakla", "yay": "okla", "topuz": "vur", "sapan": "savur"}

func rig_pose(v: Dictionary) -> Array:
	# [poz, eşya, hareket ediyor mu]
	var j = v.job
	var walking: bool = not v.path.is_empty()
	if j != null and j.type == "rest" and j.ph == "sit":
		return ["otur", "", false]
	if j != null and j.type == "bos" and j.ph == "work":
		return [Game.Bos.poz(j, rt), "sl_dal" if j.k == "yont" else "", true]
	if j != null and not walking:
		if j.type == "kayik" and j.ph == "work":
			return ["kurek" if j.a != "tut" else "sit", "", j.a != "tut"]
		if j.type == "devsir" and j.ph == "work":
			return ["bend" if j.b.k == "ari" else "uzan", "", true]
		if j.type == "dugun" and j.ph == "sit":
			return ["eltut", "", true]
		if j.type == "kis" and j.ph == "work":
			match j.k:
				"kar": return ["bend", "", true]
				"top": return ["at", "", true] if Game.Kis.es(g, v) != null else ["idle", "", false]
				_: return ["sit" if j.u < 1.0 else "walk", "", true]
		if j.type == "yardim" and j.ph == "work":
			return ["idle" if j.k == "cirak" else "bend", "", j.k != "cirak"]
	if j != null and j.type == "oyun" and j.ph == "work":
		return ["sit" if int(j.n) < 3 else ("dance" if int(j.n) == 3 else "walk"), "", true]
	if j != null and j.type == "hearth" and j.ph == "sit" and not walking:
		if v.child:
			return ["walk", "", true] if int(j.get("pk", 0)) == 0 else ["dance", "", true]   # kovalamaca / zıplama
		var ez := Game.Ezgi.rol(g, v)
		if ez != "":
			return ["kaval" if ez == "k" else "davul", "", true]
		return ["sit", "", false]
	if j != null and j.type == "dance" and j.ph == "work":
		return ["dance", "", true]
	if j != null and (j.type == "sleep" or j.type == "hide") and j.has("sx") and not walking:   # evi yok: ateşin başında
		return ["uyku" if j.type == "sleep" else "sit", "", false]
	if v.child and v.carry == null:
		return ["walk" if walking else "idle", "", walking]
	if v.carry != null:
		var it: String = RIG_CARRY.get(v.carry.get("k", ""), RIG_CARRY.get(v.carry.r, "c_berry"))
		return ["carryb" if it.begins_with("b_") else "carry", it, walking]
	if j != null and not walking:
		match j.type:
			"gather":
				if j.ph == "work":
					return ["chop", "axe", false] if j.node.k == "tree" else (["mine", "hammer", false] if j.node.k == "rock" else ["bend", "", false])
			"yar":
				if j.ph == "work":
					return ["chop", "axe", false]
			"zin":
				if j.ph == "work":
					return ["kneel", "", false]
			"anma":
				return ["bend" if j.ph == "birak" else "yas", "", false]
			"ot", "dik", "yemis", "sepet":
				if j.ph == "work":
					return ["bend", "", false]
			"tasi", "okt":
				if j.ph == "yuz":
					return ["kneel", "", false]
				if j.ph == "al":
					return ["bend", "", false]
			"kaz":
				if j.ph == "work":
					return ["mine", "hammer", false]
			"bakim":
				if j.ph == "work":
					return ["kneel", "", false]
			"build":
				if j.ph == "work":
					return ["chop", "hammer", false]
			"imece":
				if j.ph == "work":
					return [["mine", "hammer", false], ["chop", "hammer", false], ["bend", "", false]][int(j.pz)]
			"farm":
				if j.ph == "work":
					return ["bend", "", false]
			"fish":
				if j.ph == "kir":
					return ["mine", "hammer", false]
				if j.ph == "work":
					return ["buzbalik", "rodk", false] if j.has("buz") else ["fish", "rod", false]
			"dance":
				if j.ph == "work":
					return ["dance", "", true]
			"shaman":
				if j.ph != "go" and j.ph != "back":
					return ["kneel", "", false]
			"bury":
				if j.ph != "go" and j.ph != "back":
					return ["bend", "", false]
			"water":
				if j.ph == "kir":
					return ["mine", "hammer", false]
				if j.ph == "draw":
					return ["bend", "", false]
			"clay":
				return ["sit" if j.ph == "shape" else "bend", "", false]
			"fight":
				return [SALDIRI[v.wp], Game.Don.esya(v), false]
			"hunt":
				return [SALDIRI[v.wp], Game.Don.esya(v), false]
			"craft":
				if j.ph == "work":
					return ["sit", "", false]
			"watch":
				return ["durus", Game.Don.esya(v), false]
			"heal", "tame":
				if j.ph == "work":
					return ["kneel", "", false]
	if v.role == "hunt" or v.role == "guard":
		return ["spear" if walking else "durus", Game.Don.esya(v), walking]
	if v.age >= 55:
		return ["elder" if walking else "idle", "staff", walking]
	return ["walk" if walking else "idle", "", walking]

func draw_vil(v: Dictionary, p: Vector2) -> void:
	var pre := rig_prefix(v)   # uzaktan da giyinik: eski tek parça resimlerde herkes çıplak ve aynı kahverengiydi
	if pre != "":
		draw_vil_rig(v, p, pre)
		return
	if v.job != null and v.job.type == "sleep" and v.job.has("sx") and v.path.is_empty():
		_uyku(v, p)
		return
	var r := vil_sprite(v)
	var bob := 0.0
	if r[1]:
		bob = absf(sin(v.an * 12)) * 1.6
	elif r.size() > 2:
		bob = absf(sin(v.an * 7)) * 1.2
	if is_same(follow, v):
		ring(p, 13, 6.5)
	elif is_same(sel, v):
		ring(p, 10, 5)
	ellipse(p + Vector2(2, 1), 7, 3, Color(0.08, 0.12, 0.04, 0.28 * _al))
	spr(r[0], p - Vector2(0, bob), 1.0, v.face < 0, Color(1, 1, 1, _al))
	if _al < 0.6:   # kapıdan giriyor: başındaki işaretler görünmez
		return
	var mic := _mind_icon(v)
	if (int(v.id) == g.chief or mic != "") and not lod and SP.has(r[0]):
		var sdc: Array = SP[r[0]]
		var hq := Vector2(p.x, p.y - sdc[5] / sdc[6] - 3 - bob)
		if int(v.id) == g.chief:
			crowns.append(hq)
		if mic != "":
			minds.append([hq + Vector2(9, -7), mic])
	if v.role != "" and not lod and not v.child and SP.has(r[0]):
		# işaret, çizilen resmin başının sol yanına konur (resimlerin çizim noktası farklı olabiliyor)
		var sd: Array = SP[r[0]]
		var f: float = 1.0 / sd[6]
		var cx: float = (p.x + sd[4] * f - sd[2] * f * 0.5) if v.face < 0 else (p.x - sd[4] * f + sd[2] * f * 0.5)
		badges.append([Vector2(cx - 9, p.y - sd[5] * f + 8 - bob), _rozet_rengi(v.role)])
		if g.blocked(v) != "":
			warns.append(Vector2(cx, p.y - sd[5] * f - 6 - bob))
	if v.hp < 60:
		hap(Rect2(p.x - 7, p.y - 38, 14, 3), v.hp / 100.0, Color("e5481d"))
	if v.sick:
		states.append([p + Vector2(9, -38 + sin(rt * 2.0)), "im_hasta"])
	elif v.cold:
		states.append([p + Vector2(9, -38), "im_usume"])


func draw_vil_rig(v: Dictionary, p: Vector2, pre: String) -> void:
	var rp := rig_pose(v)
	var on := 0   # 1: araba ya da öküz köylünün önünde (sonra çizilir)
	var ek_d := Vector2.ZERO
	var ek_f := false
	var ek_n := ""
	if v.job != null and v.job.type == "fish" and v.job.ph == "work" and not v.job.has("isk") and g.tech.has("sal") and snowy == false:
		# sal: balıkçı kıyıdan açılmış, salın üstünde
		p = Game.iso(v.job.spot.i + 0.5 + v.job.spot.wa, v.job.spot.j + 0.5 + v.job.spot.wb) + Vector2(0, sin(rt * 1.3 + float(v.id)) * 0.8)
		spr("sl_sal", p + Vector2(0, 6), 0.8, v.face < 0)
	elif v.carry != null and rp[2] and g.tech.has("tekerlek") and int(v.carry.n) >= 3 and ARABA.has(v.carry.r) and not v.path.is_empty():
		ek_n = ARABA[v.carry.r]   # iki tekerli araba, köylünün arkasında
		ek_d = _araba_yon(v, p)
		on = 1 if ek_d.y < -0.1 else 0
		rp = ["cek", "", true]
	elif v.carry != null and v.carry.r == "body":   # cenaze: ölü sedyede, iki kolu taşıyanın elinde; mezarın başında yere konur
		ek_n = "olu"
		rp = ["bend", "", false]
		if not v.path.is_empty():
			ek_d = _araba_yon(v, p)
			on = 1 if ek_d.y < -0.1 else 0
			rp = ["cek", "", true]
	elif v.job != null and v.job.type == "farm" and v.job.ph == "work" and v.job.get("what", "") == "plant" and g.tech.has("saban"):
		# saban: öküz varsa çiftin önünde, yoksa çiftçi kendi iter
		_cift += 1
		ek_f = v.face < 0
		ek_n = "sb_saban"
		rp = ["sabanla", "", true]
	var kr := Color(1, 1, 1, _al)
	if ek_n == "sb_saban":
		var cift: bool = _cift <= Game.Agil.okuz(g)
		if cift and ek_f:   # öküz sol-yukarıda: en arkada
			_cift_okuz(v, p + Vector2(-40, -18), true, p + Vector2(-27, -25))
		_vil_rig(v, p, pre, rp)
		# sabanın sapı çiftçinin elinde, demiri toprakta, oku öküzün ardında: çizim bu üç yere oturacak biçimde yatırılır
		if ek_f:
			draw_set_transform_matrix(Transform2D(Vector2(-0.518, -0.237), Vector2(0.184, 0.917), p + Vector2(-14.5, -6.5)))
		else:
			draw_set_transform_matrix(Transform2D(Vector2(0.578, 0.453), Vector2(-0.143, 1.17), p + Vector2(16, 7.5)))
		spr("sb_saban", Vector2(-3.9, -1.25), 1.0, false, kr)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if cift and not ek_f:   # öküz sağ-aşağıda: en önde
			_cift_okuz(v, p + Vector2(40, 20), false, p + Vector2(29, -2))
		return
	if on == 0 and ek_n != "":
		_arkada(ek_n, v, p, ek_d, kr)
	_vil_rig(v, p, pre, rp)
	if on == 1:
		_arkada(ek_n, v, p, ek_d, kr)

func _arkada(ad: String, v: Dictionary, p: Vector2, yon: Vector2, kr: Color) -> void:
	if ad == "olu":
		_sedye(v, p, yon, kr)
	else:
		_araba(ad, v, p, yon, kr)

## ölünün sedyesi: önü taşıyanın elinde, arkası yerde sürünür (yon sıfırsa mezarın başında yere konmuş)
func _sedye(v: Dictionary, p: Vector2, yon: Vector2, kr: Color) -> void:
	if yon == Vector2.ZERO:
		var o := p + Vector2(-19.0 if v.face < 0 else 19.0, 3.0)
		ellipse(o + Vector2(1, 0), 15, 4.5, Color(0.05, 0.08, 0.03, 0.30 * kr.a))
		spr("olu", o, 1.0, v.face < 0, kr)
		return
	var yr := Vector2(yon.x, yon.y * 0.5)   # yer düzlemindeki yönün ekrandaki hâli
	var art := p - yr * 36.0 + Vector2(0, 0.5)
	var on := p - yr * 5.0 + Vector2(0, -13.0)
	var ek := on - art
	if ek.length() < 13.0:   # tam üstümüze gelirken kısalır ama yok olmaz
		ek = Vector2(1.0 if yon.x >= 0.0 else -1.0, -0.6).normalized() * 13.0
	var en := ek.normalized().rotated(PI / 2)
	if en.y < 0.0:
		en = -en
	ellipse(p - yr * 22.0 + Vector2(1, 1), 8.0 + 7.0 * absf(yon.x), 4.5, Color(0.05, 0.08, 0.03, 0.30 * kr.a))
	draw_set_transform_matrix(Transform2D(ek / 29.6, en, art + ek * 0.5))
	spr("olu", Vector2(-0.6, 3.9), 1.0, false, kr)
	draw_set_transform_matrix(Transform2D.IDENTITY)

const ARABA := {"w": "ar_kasa0", "s": "ar_kasa1", "ta": "ar_kasa1", "f": "ar_kasa1", "et": "ar_kasa1"}
const ARB_L := 28.0   # çekenle teker arası (yer düzleminde: ekranın y'si iki katı sayılır)
const TEKER := 6.34   # tekerin yarıçapı
var _arb := {}        # köylü id -> [tekerin yerdeki yeri, an]

## arabanın yer düzlemindeki yönü: römork gibi çekenin ardından gelir, köşeleri yumuşak döner
func _araba_yon(v: Dictionary, p: Vector2) -> Vector2:
	var yer := Vector2(p.x, p.y * 2.0)
	var q = _arb.get(v.id)
	var yon: Vector2
	if q == null or rt - float(q[1]) > 0.5 or yer.distance_to(q[0]) > ARB_L * 3.0:
		var h: Vector2 = Game.iso_v(v.path[0]) - p
		yon = Vector2(h.x, h.y * 2.0).normalized()
	else:
		yon = (yer - q[0]).normalized()
	if yon == Vector2.ZERO:
		yon = Vector2(-1.0 if v.face < 0 else 1.0, 0.0)
	_arb[v.id] = [yer - yon * ARB_L, rt]
	return yon

## iki tekerli el arabası: çizim gidiş yönüne yatırılır, tekerler alınan yol kadar döner, kolları çekenin elinde
func _araba(ad: String, v: Dictionary, p: Vector2, yon: Vector2, kr: Color) -> void:
	var sx := signf(yon.x) if absf(yon.x) > 0.05 else (-1.0 if v.face < 0 else 1.0)
	var ux := Vector2(clampf(absf(yon.x) * 1.244, 0.68, 1.0) * sx, yon.y * 0.622)
	var w := p - ux * 22.5 + Vector2(0, 0.6)
	var aci := yol_say(-5000 - int(v.id), p, TAU * TEKER) / TEKER
	var uz := Vector2(ux.x, -ux.y) * (8.5 if ux.y > 0.0 else -8.5)   # öteki teker kasanın arkasında
	ellipse(w + uz * 0.5 + Vector2(1, 0.5), 12, 4.6, Color(0.05, 0.08, 0.03, 0.34 * kr.a))
	var M := Transform2D(ux, Vector2(0, 1), w)
	draw_set_transform_matrix(M.translated(uz) * Transform2D(aci, Vector2(0, -TEKER)))
	spr("ar_teker", Vector2.ZERO, 1.0, false, Color(0.58, 0.56, 0.54, kr.a))
	draw_set_transform_matrix(M.translated(Vector2(0, 0.25 * sin(aci * 2.0))))
	spr(ad, Vector2.ZERO, 1.0, false, kr)
	draw_set_transform_matrix(M * Transform2D(aci, Vector2(0, -TEKER)))
	spr("ar_teker", Vector2.ZERO, 1.0, false, kr)
	draw_set_transform_matrix(Transform2D.IDENTITY)

## uc: sabanın ok ucu; omuzdaki kayıştan ona ip gider
func _cift_okuz(v: Dictionary, p: Vector2, ters: bool, uc: Vector2) -> void:
	ellipse(p + Vector2(0, 0.5), 20, 6, Color(0.05, 0.08, 0.03, 0.38))
	spr(Cizim.kare("bison_walk", yol_say(-1000 - int(v.id), p, 33.3 * 0.8) / 0.8), p, 0.8, ters, OKUZ)
	var f := -1.0 if ters else 1.0
	var omuz := p + Vector2(7.2 * f, -16.0)
	var ip := PackedVector2Array()
	for q in 9:
		var u := q / 8.0
		ip.append(omuz.lerp(uc, u) + Vector2(0, 1.6 * 4.0 * u * (1.0 - u)))
	var kayis := PackedVector2Array([p + Vector2(4.4 * f, -29.6), p + Vector2(7.0 * f, -26.0), p + Vector2(8.0 * f, -21.0), omuz, p + Vector2(5.6 * f, -11.4)])
	draw_polyline(ip, Color(0.62, 0.48, 0.3, _al), 0.3, true)
	draw_polyline(kayis, Color(0.2, 0.13, 0.08, _al), 1.0, true)
	draw_polyline(kayis, Color(0.58, 0.41, 0.24, _al), 0.35, true)

## ekranda gerçekten alınan yol (piksel): yolu olmayan şeylerin (sabandaki öküz, kafilenin atı) bacak karesi buna göre seçilir.
## l: bir yürüme döngüsünün yolu; hızlı akışta bacaklar çırpınmasın diye saniyede üç döngüyü geçmez
var _yol_sy := {}   # kimlik -> [son yer, alınan yol, an]
func yol_say(k: int, p: Vector2, l: float) -> float:
	var q = _yol_sy.get(k)
	if q == null:
		_yol_sy[k] = [p, 0.0, rt]
		return 0.0
	var m: float = p.distance_to(q[0])
	if m < 40.0:
		q[1] = fmod(float(q[1]) + minf(m, l * 3.0 * maxf(0.001, rt - float(q[2]))), l * 64.0)
	q[0] = p
	q[2] = rt
	return q[1]

var _yonler := {}   # köylü id -> son görünüş (yürürken yol köşesinde titremesin)

## köylü önden mi (1), arkadan mı (-1), yandan mı (0) görünür: yürürken yoluna, ateş başında ateşe göre;
## boş dururken arada bir çevresine bakınır. İş yaparken yandan kalır (alet duruşları öyle çizildi).
func yon_of(v: Dictionary, p: Vector2, kind: String) -> int:
	var id: int = v.get("id", 0)
	if v.job != null and v.job.type == "bos" and v.job.ph == "work":
		return Game.Bos.yon(v.job)
	if not YONLU.has(kind):
		return 0
	var d := Vector2.ZERO
	if not v.path.is_empty():
		d = Game.iso_v(v.path[0]) - p
		if d.length_squared() < 9.0:
			return _yonler.get(id, 0)
	elif v.job != null and (v.job.type == "hearth" or v.job.type == "dance" or v.job.type == "sleep" or v.job.type == "hide"):
		var f: Dictionary = g.fire()
		d = Game.iso(f.i + 0.5, f.j + 0.5) - p
	elif kind == "idle" or kind == "durus":
		return [1, 0, 1, -1][(id * 7 + int(rt / 11.0 + id * 0.37)) % 4]
	else:
		return _yonler.get(id, 0)
	var y := yon_bul(d)
	_yonler[id] = y
	return y

## ekrandaki gidiş yönü -> 1 önden, -1 arkadan, 0 yandan
static func yon_bul(d: Vector2) -> int:
	return 0 if absf(d.y) <= absf(d.x) * 0.25 else (1 if d.y > 0.0 else -1)

const YONLU := {"walk": true, "elder": true, "cek": true, "carry": true, "carryb": true, "spear": true, "idle": true, "durus": true, "sit": true, "otur": true, "dance": true}

## evi olmayan, ateşin başında post altında uyur (kulübe eksik olduğunu da gösterir)
func _uyku(v: Dictionary, p: Vector2) -> void:
	var n: int = 2 if not v.child and v.age > Game.Kisi.AGARMA else int(v.id) & 1
	var k: float = 0.60 + 0.28 * float(v.grow) if v.child else 1.0
	if is_same(sel, v):
		ring(p, 17, 8)
	ellipse(p + Vector2(1, 1), 19.0 * k, 6.5 * k, Color(0.08, 0.12, 0.04, 0.30 * _al))
	draw_set_transform(p, 0.0, Vector2(1.0, 1.0 + 0.018 * sin(rt * 1.7 + float(v.id))))   # soluk alıp verir
	spr("uyku%d" % n, Vector2(0, 3), k, v.face < 0, Color(1, 1, 1, _al))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if v.sick:
		states.append([p + Vector2(11.0 * (1 if v.face < 0 else -1), -14 + sin(rt * 2.0)), "im_hasta"])

var _pozlar := {}   # köylü id -> [duruş, son açılar, değiştiği an, önceki açılar]

## duruş değişince (yürürken işe başlamak, oturmak, kalkmak) açılar kısa sürede akar, sıçramaz
func _gecis(id: int, ad: String, P: Dictionary) -> void:
	var q = _pozlar.get(id)
	if q == null:
		_pozlar[id] = [ad, P, -9.0, null]
		return
	if q[0] != ad:
		q[3] = q[1]
		q[0] = ad
		q[2] = rt
	if q[3] != null:
		var u := (rt - float(q[2])) / 0.16
		if u >= 1.0 or u < 0.0:
			q[3] = null
		else:
			Rig.karistir(q[3], P, u * u * (3.0 - 2.0 * u))
	q[1] = P

const TABURE := {"hearth": 1, "craft": 1, "clay": 1, "sleep": 1, "hide": 1}   # bu işlerde oturan taburede oturur (havada değil)

func _vil_rig(v: Dictionary, p: Vector2, pre: String, rp: Array) -> void:
	var kind: String = rp[0]
	if kind == "uyku":
		_uyku(v, p)
		return
	var t: float = v.an if (rp[2] or kind != "idle") else rt + float(v.get("id", 0)) * 0.37
	if kind == "at":
		t = fmod(rt / Game.Kis.TOP_T + int(v.job.n) * 0.5, 1.0)
	var kisi: bool = v.job != null and v.job.type == "kis" and v.job.ph == "work"
	if kisi and v.job.k == "kiz":
		_kizak(v, p)
		if v.job.u < 1.0:
			p.y -= 3.0
	var kyk: bool = v.has("kyk")
	if kyk:
		p.y += 2.0 + 0.7 * sin(rt * 1.8 + float(v.id))
		_kayik_iz(p, v)
		_kayik(p, int(v.job.yn), false)
		p.y += 1.0
	var yol: bool = rp[2] and not v.path.is_empty()
	var faz: float = float(v.get("af", 0.0)) if yol else -1.0
	if kind == "sabanla":   # tarlada adım adım: bacaklar gerçekten alınan yola göre
		faz = fposmod(yol_say(-7000 - int(v.id), p, 29.5) / 29.5 * TAU, TAU)
	var P := Rig.pose(kind, t, faz, float(v.get("ks", 0.0)) if yol else 0.0)
	if not rp[2] and kind in ["carry", "carryb", "spear", "elder"]:
		# durarken yük taşıyan: bacaklar dik
		P.thn = 0.04
		P.thf = -0.04
		P.knn = 0.06
		P.knf = 0.06
	if kind == "idle" and rp[1] == "spear":
		P.uan = 0.3
		P.eln = 1.2
		P.tool = PI - 0.1 - P.uan - P.eln   # mızrak dik, ucu yukarıda
	if rp[1] == "sl_sapan" and kind != "savur":
		P.tool = 0.12 * sin(t * 5.0) - P.uan - P.eln   # elinden sarkar
	elif kind == "yont":
		P.tool = 1.95 - P.uan - P.eln   # dal elinde, ucu öne ve biraz yukarı
	elif kind == "spear" and rp[1].begins_with("sl_"):
		P.tool = PI - 0.1 - P.uan - P.eln
	var ek := {}
	if v.ar and not v.child:
		ek.zir = "sl_zirh1" if g.tech.has("bakir_zirh") else "sl_zirh0"
		ek.en = 1.0 if v.sx == "m" else 0.88
	elif v.kg:   # kışlık (giysi.gd): yalnız kışın giyilir
		ek.zir = "sl_kurk"
		ek.kurk = true
		ek.en = 1.0 if v.sx == "m" or v.child else 0.9
	if not v.child:
		var kr = _kumas_rengi(v.role, pre)
		if kr != null:
			ek.kum = kr
		if v.age > Game.Kisi.AGARMA:   # saçı yavaş yavaş ağarır
			ek.ak = Game.Kisi.ak(v)
	if v.sh:
		ek.kal = 2 if kind == "mizrakla" or kind == "vur" else 1
	if v.wp == "yay":
		ek.ok = "sl_ok%d" % v.wl
	if kind == "elder" or (kind == "idle" and rp[1] == "staff"):
		P.tool = 3.14
		if kind == "idle":
			P.merge(Rig.DAYAN, true)
	if not lod:
		_gecis(int(v.id), kind if yol or not rp[2] else kind + "*", P)
	var k := 0.54 + 0.32 * float(v.grow) if v.child else 1.0   # çocuk büyüdükçe boyu uzar
	if is_same(follow, v):
		ring(p, 13, 6.5)
	elif is_same(sel, v):
		ring(p, 10, 5)
	if not kyk:
		ellipse(p + Vector2(2, 1), 7, 3, Color(0.08, 0.12, 0.04, 0.28 * _al))
		ek.yon = yon_of(v, p, kind)
	var bos: bool = v.job != null and v.job.type == "bos" and v.job.ph == "work"
	if ((kind == "sit" or kind == "kaval" or kind == "davul") and v.job != null and TABURE.has(v.job.type)) or (bos and v.job.k != "sohbet") or (kind == "otur" and not bos and not v.job.has("b")) or kind == "buzbalik":
		if ek.get("yon", 0) < 0:
			ek.tabure = draw_stool.bind(p, 0.0, k)   # arkadan: tabure bacakların önünde kalır, Rig sırasında çizer
		else:
			draw_stool(p, -1.0 if v.face < 0 else 1.0, k)
	var top := Rig.draw(self, atlas2, SP, pre, P, p, -1.0 if v.face < 0 else 1.0, k, Color(1, 1, 1, _al), rp[1], float(P.tool), ek)
	if kyk:
		_kayik(p - Vector2(0, 1), int(v.job.yn), true)
		_kurek(p, v)
	if kisi and v.job.k == "top":
		_kartopu(v, p)
	if bos and not lod:
		_bos_ek(v, p, top)
	if kind == "buzbalik":
		_buz_ip(v)
	elif v.job != null and v.job.get("ph", "") == "kir" and not lod:
		Game.Buz.kirinti(self, Game.iso(v.job.spot.i + 0.5 + v.job.spot.wa, v.job.spot.j + 0.5 + v.job.spot.wb), v.an)
	if kind == "eltut":
		_tac(top, v)
	if kind == "kaval" or kind == "davul":
		_calgi(kind, p, top, -1.0 if v.face < 0 else 1.0, k)
	if v.job != null and v.job.get("ph", "") == "work":
		var fd := -1.0 if v.face < 0 else 1.0
		if v.job.type == "yar":   # önünde kütük: balta inince tomruk ikiye ayrılır
			var u := fmod(t / 0.95, 1.0)
			spr("kutuk1" if u >= 0.62 and u < 0.95 else "kutuk0", p + Vector2(13.5 * fd, 1.5), 1.0, v.face < 0)
		elif v.job.type == "zin":
			if ZIN_ES.has(v.job.k):   # kurutucu, dökümcü ve dokumacı binanın kendisinde çalışır, önünde ayrıca eşya yok
				spr(ZIN_ES[v.job.k], p + Vector2(14.0 * fd, 2.0), 1.0, v.face < 0)
		elif v.job.type == "heal" and v.job.get("ot", false):
			spr("havan", p + Vector2(13.0 * fd, 1.5))
	if _al < 0.6:   # kapıdan giriyor: başındaki işaretler görünmez
		return
	if int(v.id) == g.chief:
		crowns.append(top + Vector2(0, -4))
	var mic2 := _mind_icon(v)
	if mic2 != "" and not lod:
		minds.append([top + Vector2(10, -17 if v.sick or v.cold else -10), mic2])
	if v.role != "" and not v.child and not lod:   # uzakta giysinin rengi yeter, yüz nokta köyü boğar
		# eğilen ve diz çökenin başı öndedir: nokta yüzüne ya da sırtına değil, başının üstüne konur
		var egri: bool = kind == "bend" or kind == "kneel"
		badges.append([top + (Vector2(-9 if int(v.id) == g.chief else 0, -5) if egri else Vector2(-9 * (1 if v.face >= 0 else -1) - 2, 4)), _rozet_rengi(v.role)])
		if g.blocked(v) != "":
			warns.append(top + Vector2(0, -9))
	if v.hp < 60:
		hap(Rect2(p.x - 7, top.y - 6, 14, 3), v.hp / 100.0, Color("e5481d"))
	if v.sick:
		states.append([top + Vector2(9, -2 + sin(rt * 2.0)), "im_hasta"])
	elif v.cold:
		states.append([top + Vector2(9, -2), "im_usume"])

## buz oltasının ipi: değneğin ucundan deliğe; balık gelince ipin ucunda yukarı çıkar
func _buz_ip(v: Dictionary) -> void:
	var u: Vector2 = Props.olta_uc
	var d := Game.iso(v.job.spot.i + 0.5 + v.job.spot.wa, v.job.spot.j + 0.5 + v.job.spot.wb) + Vector2(0, 1)
	var c := clampf(1.0 - float(v.timer) / 0.9, 0.0, 1.0)   # son 0,9 saniye: çekiyor
	var uc := d.lerp(Vector2(u.x, u.y + 5.0), c * c * (3.0 - 2.0 * c))
	draw_line(u, uc, Color(0.93, 0.94, 0.90, 0.8), 0.3, true)
	if c > 0.05:
		Props.draw(self, atlas2, SP, "c_fish", Vector2.ZERO, 0.0, uc + Vector2(0, 2.0), -1.0 if v.face < 0 else 1.0, 0.85)
		draw_set_transform_matrix(Transform2D.IDENTITY)

## balık sepeti: yarısı suyun içinde, kazıklarına bağlı; buzda donmuş kalır
func _sepet(b: Dictionary, p: Vector2, prog: float) -> void:
	var buz: bool = Game.Buz.dondu(g)
	var n := "bs_kis" if buz else ("bs_dolu" if float(b.get("bk", 0.0)) >= 2.0 and b.done else "b_sepet")
	var sol: bool = int(b.get("wa", 0)) - int(b.get("wb", 0)) < 0
	var q := p + Vector2(0, 4)
	if not buz:
		_oval(q + Vector2(0, -2), 21, 7.5, Color(0.06, 0.17, 0.22, 0.28))
	spr(n, q, 0.9, sol, Color(1, 1, 1, _ins(prog)) if not b.done else Color.WHITE)
	if lod:
		return
	if buz:
		_oval(q + Vector2(0, -0.5), 20, 5.0, Color(0.93, 0.97, 1.0, 0.85))
		return
	_oval(q + Vector2(0, 0.5), 21, 5.2, Color(0.20, 0.42, 0.50, 0.62))   # suyun altında kalan yarısı
	for k in 2:
		var u := fmod(rt * 0.4 + k * 0.5 + p.x * 0.017, 1.0)
		draw_set_transform(q + Vector2(0, -0.5), 0.0, Vector2(1.0, 0.30))
		draw_arc(Vector2.ZERO, 15.0 + 9.0 * u, 0.0, TAU, 22, Color(0.82, 0.94, 0.96, 0.34 * (1.0 - u)), 0.8, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if not b.done:
		bar(p + Vector2(0, -34), prog)

## mezara bırakılan çiçekler; kışın çam dalı
const CICEK := [Vector2(-9, 5), Vector2(-3, 8), Vector2(5, 7), Vector2(-14, 1)]
const CICEK_R := [Color(1.0, 0.95, 0.85), Color(1.0, 0.75, 0.35), Color(0.85, 0.7, 1.0), Color(1.0, 0.65, 0.6)]
func _mezar_cicek(b: Dictionary, p: Vector2) -> void:
	for q in g.anma.c:
		if int(q[0]) == int(b.i) and int(q[1]) == int(b.j):
			for n in int(q[3]):
				var c: Vector2 = p + CICEK[n]
				if int(q[4]) == 1:
					_cam_dali(c, n % 2 == 0)
				else:
					draw_line(c + Vector2(-3.4, 1.8), c, Color(0.24, 0.38, 0.13), 0.7)
					draw_line(c + Vector2(-3.0, 0.2), c + Vector2(0.8, -1.2), Color(0.30, 0.44, 0.16), 0.6)
					spr("cic", c + Vector2(0, 1.6), 0.55, false, CICEK_R[n])
					spr("cic", c + Vector2(1.8, 0.2), 0.45, false, CICEK_R[(n + 1) % 4])

func _cam_dali(c: Vector2, sol: bool) -> void:
	var f := -1.0 if sol else 1.0
	draw_line(c + Vector2(-4.5 * f, 1.6), c + Vector2(4.5 * f, -1.4), Color(0.30, 0.20, 0.12), 0.9)
	for k in 7:
		var o := c + Vector2((-3.4 + k * 1.25) * f, 1.2 - k * 0.42)
		draw_line(o, o + Vector2(1.9 * f, -1.9), Color(0.13, 0.27, 0.15), 0.7)
		draw_line(o, o + Vector2(2.1 * f, 1.2), Color(0.17, 0.33, 0.18), 0.7)

## köprünün bu karesi ne kadar kuruldu (0–1): döşeme bir uçtan ötekine ilerler
func kopru_var(b: Dictionary, i: int, j: int) -> float:
	if b.done:
		return 1.0
	var kq: int = i - b.i + j - b.j
	if int(b.get("ky", -1)) == 1:
		kq = maxi(b.w, b.h) - 1 - kq   # iskele kıyıdan başlar
	return clampf(float(b.prog) / g.work_of(b) * maxi(b.w, b.h) - kq, 0.0, 1.0)

func draw_kopru(b: Dictionary, p: Vector2, c: Vector2i, s: int, col := Color.WHITE) -> void:
	var y: String = "xy"[int(b.yon)]
	var sn := "_snow" if s == 3 else ""
	var q := c.x - int(b.i) + c.y - int(b.j)
	var son := maxi(b.w, b.h) - 1
	var var_ := kopru_var(b, c.x, c.y)
	if var_ > 0.0:
		var yan := Vector2(-10.9, 5.4) if b.yon == 0 else Vector2(10.9, 5.4)   # öndeki direğin dibi: suda halka
		ellipse(p + Vector2(0, 7), 30, 11, Color(0.02, 0.07, 0.10, 0.34))
		draw_arc(p + yan + Vector2(0, 6), 4.0 + 0.8 * sin(rt * 2.0 + q), 0.2, PI - 0.2, 8, Color(0.85, 0.95, 1.0, 0.25), 1.0)
		spr("kp_%s%d%s" % [y, (c.x + c.y) % 2, sn], p, 1.0, false, Color(col, col.a * var_))
	var ky := int(b.get("ky", -1))   # iskele: yalnız kıyı ucu
	if q == 0 and ky != 1:
		spr("kp_%sa%s" % [y, sn], p, 1.0, false, col)
	if q == son and ky != 0:
		spr("kp_%sb%s" % [y, sn], p, 1.0, false, col)
	if not b.done:
		if q == son / 2:
			bar(p + Vector2(0, -22), float(b.prog) / g.work_of(b))
	if is_same(b, sel):
		dia(p, Color(1, 0.85, 0.4, 0.28))
	if b.get("pri", false) and q == 0:
		flag(p)

const OY_SAL := Vector2(-9.0, -38.5)     # salıncağın üst kütüğünün ortası
const OY_TAH := Vector2(17.6, -3.0)      # tahterevallinin dayanağı
## oyun yeri: çatkı resimden, sallanan halat, oturak ve tahta kodla; binen çocuklar burada çizilir
func draw_oyun(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	ellipse(p + Vector2(2, 2), 34, 15, Color(SHADOW, 0.3))
	if not b.done:
		spr("s_oyun", p)
		bar(p + Vector2(0, -48), prog)
		return
	spr("b_oyun" + ("_snow" if s == 3 else ""), p)
	var bin := [null, null, null]
	for v in g.vil:
		if Game.Oyn.binik(v) and is_same(v.job.b, b):
			bin[int(v.job.n)] = v
	# tahterevalli
	var a := 0.24
	if bin[1] != null and bin[2] != null:
		a = 0.24 * sin(rt * 2.3)
	elif bin[1] != null:
		a = 0.24 + 0.03 * sin(rt * 5.0)
	elif bin[2] != null:
		a = -0.24 - 0.03 * sin(rt * 5.0)
	var o := p + OY_TAH
	for e in [[2, -16.0], [1, 16.0]]:
		if bin[e[0]] != null:
			draw_vil(bin[e[0]], o + Vector2(e[1], 0).rotated(a) + Vector2(0, 4.0))
	draw_set_transform(o, a, Vector2.ONE)
	spr("oy_tahta", Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# salıncak: köylü ekranda sağa yukarı – sola aşağı sallanır
	var th: float = (0.75 * sin(rt * 2.4)) if bin[0] != null else 0.05 * sin(rt * 1.3)
	var ot := p + OY_SAL + Vector2(16.0 * sin(th), -8.0 * sin(th) + 20.0 * cos(th))
	var hl := Color("a8854f")
	draw_line(p + OY_SAL + Vector2(-3.5, -1.8), ot + Vector2(-3.5, -1.8), Color(hl.darkened(0.2), 0.95), 0.7, true)
	draw_line(ot + Vector2(-4.5, -2.2), ot + Vector2(4.5, 2.2), Color("6b4526"), 2.6, true)
	if bin[0] != null:
		draw_vil(bin[0], ot + Vector2(0, 6.6))
	draw_line(p + OY_SAL + Vector2(3.5, 1.8), ot + Vector2(3.5, 1.8), hl, 0.7, true)

## ocak başı çalgıları: kaval ağızda, davul dizlerin önünde; üstünde küçük notalar yükselir
## boştakilerin eşyası: aşık kemikleri, yontulan dal, konuşma balonu
func _bos_ek(v: Dictionary, p: Vector2, top: Vector2) -> void:
	var j: Dictionary = v.job
	var f := -1.0 if v.face < 0 else 1.0
	if Game.Bos.konusan(j, rt):
		sozler.append(top + Vector2(-1.5 * f, -10.0))
	if j.k == "asik" and int(j.n) == 0:
		var c := Game.iso(int(j.i) + 0.5, int(j.j) + 0.5) + Vector2(0, 2.0)
		_oval(c, 6.5, 3.0, Color(0.30, 0.21, 0.13, 0.30 * _al))
		Props.draw(self, null, {}, "sl_kemik", Vector2.ZERO, 0.0, c, -1.0 if int(float(v.an) / 3.2) % 2 == 0 else 1.0, 1.0, Color(1, 1, 1, _al))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	elif j.k == "yont":
		var h := top + Vector2(6.0 * f, 15.0)
		for q in 3:
			var u := fmod(float(v.an) * 0.9 + q * 0.33, 1.0)
			draw_circle(h + Vector2((2.0 + 3.0 * u + q) * f, 7.0 * u * u), 0.55, Color(0.86, 0.70, 0.46, (1.0 - u) * _al))

# ---------------- köylünün isteği: başında, istediği şeyin resmiyle balon (istek.gd) ----------------
var _ist_p := PackedVector2Array()    # balonun dış çizgisi (birim ölçek)
var _ist_i := PackedVector2Array()

## balon ekranda hep aynı boydadır: uzaktan da görünür, yakında köylüyü örtmez
func istek_olcek() -> float:
	return clampf(1.0 / maxf(last_zoom, 0.1), 0.42, 1.9)

func istek_yeri(v: Dictionary) -> Vector2:
	return Game.iso(v.x, v.y) - Vector2(0, 40.0 + 21.0 * istek_olcek())

static func _balon(w: float, h: float, r: float, kuy: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for e in [[Vector2(-w + r, -h + r), PI], [Vector2(w - r, -h + r), 1.5 * PI], [Vector2(w - r, h - r), 0.0], [Vector2(-w + r, h - r), 0.5 * PI]]:
		for q in 6:
			o.append(e[0] + Vector2.from_angle(e[1] + q * PI / 10.0) * r)
		if e[1] == 0.0:   # kuyruk
			o.append(Vector2(kuy, h))
			o.append(Vector2(0, h + kuy * 1.25))
			o.append(Vector2(-kuy, h))
	return o

func _istekler() -> void:
	if g.istek.l.is_empty():
		return
	if _ist_p.is_empty():
		_ist_p = _balon(17.0, 15.0, 7.0, 6.0)
		_ist_i = _balon(15.0, 13.0, 5.5, 4.6)
	var k := istek_olcek()
	for q in g.istek.l:
		var v = g.vil_by_id(int(q.v))
		if v == null:
			continue
		var var_: bool = Game.Ist.yeter(g, q)
		var c := istek_yeri(v)
		if var_:   # elde var: balon hafifçe zıplar
			c.y -= absf(sin(rt * 3.0)) * 3.5 * k
		draw_set_transform(c, 0.0, Vector2(k, k))
		draw_colored_polygon(_ist_p, Color("5f9a35") if var_ else Color("6b4a2c"))
		draw_colored_polygon(_ist_i, Color("fff6df") if var_ else Color("eadfc8"))
		var ad: String = Stil.KAYNAK.get(q.r, "ik_kp") if q.b == "" else age_sp(q.b)
		Stil.ciz(self, self, ad, Rect2(-11, -11, 22, 22), Color(1, 1, 1, 1.0 if var_ else 0.85), false)
	draw_set_transform(Vector2.ZERO)

var sozler: Array = []   # bu karede konuşanların balonu
const SOZ_K := Color(0.29, 0.18, 0.10)
const SOZ_Z := Color(0.98, 0.94, 0.84)

func _soz_balonu(c: Vector2, k: float) -> void:
	for e in [[1.0, SOZ_K], [0.0, SOZ_Z]]:
		var b: float = e[0]
		draw_circle(c + Vector2(-2.6, 0) * k, (3.4 + b) * k, e[1], true, -1.0, true)
		draw_circle(c + Vector2(2.6, 0) * k, (3.4 + b) * k, e[1], true, -1.0, true)
		draw_circle(c + Vector2(-3.6, 4.4) * k, (0.9 + b * 0.8) * k, e[1], true, -1.0, true)
		draw_rect(Rect2(c + Vector2(-2.6, -3.4 - b) * k, Vector2(5.2, 6.8 + 2.0 * b) * k), e[1])
	for q in 3:
		draw_circle(c + Vector2(-2.7 + 2.7 * q, -0.9 * maxf(0.0, sin(rt * 5.0 - q * 0.9))) * k, 0.8 * k, SOZ_K, true, -1.0, true)

func _calgi(kind: String, p: Vector2, top: Vector2, f: float, k: float) -> void:
	if kind == "davul":
		spr("davul", p + Vector2(8.5 * f, 0.5), 0.95)
	else:
		kaval_ciz(self, top, f, k, Color.WHITE)
	if lod:
		return
	for q in 2:
		var u := fmod(rt * 0.45 + q * 0.5 + (0.25 if kind == "davul" else 0.0), 1.0)
		var n := top + Vector2((6.0 + 4.0 * sin(u * 5.0 + q)) * f, -4.0 - 16.0 * u)
		var c := Color(1.0, 0.86, 0.5, 0.9 * sin(PI * u))
		draw_circle(n, 1.5, c, true, -1.0, true)
		draw_line(n + Vector2(1.3, 0), n + Vector2(1.3, -5.5), c, 0.8, true)
		draw_line(n + Vector2(1.3, -5.5), n + Vector2(3.6, -4.2), c, 1.0, true)

## kovanın çevresinde uçuşan arılar (kışın ve gece yok)
func _arilar(b: Dictionary, p: Vector2, s: int) -> void:
	if lod or s > 1 or g.is_night() or g.wk() == "rain":
		return
	for q in 9:
		var f := rt * (0.9 + 0.13 * q) + q * 2.4
		var r := 9.0 + 7.0 * sin(f * 0.61 + q)
		var c := p + Vector2(-10.0 + 24.0 * (q % 3) * 0.5 + r * cos(f), -16.0 + 0.6 * r * sin(f * 1.7))
		draw_circle(c, 0.95, Color("2a1c0a"))
		draw_circle(c + Vector2(0.5, -0.2), 0.7, Color("f2b01e"))

## iskeleye bağlı ya da açılmış kayık. f: köylünün önünde kalan yan
func _kayik(p: Vector2, yn: int, on: bool, k := 1.0) -> void:
	var y: String = "xy"[yn]
	if on:
		spr("kayik_%sf" % y, p, k)
		return
	ellipse(p + Vector2(0, 4), 24, 8, Color(0.02, 0.07, 0.10, 0.3))
	spr("kayik_" + y, p, k)

func _kayik_iz(p: Vector2, v: Dictionary) -> void:
	var f := 1.0 if v.face >= 0 else -1.0
	var d := Vector2(f, 0.5 * f if int(v.job.yn) == 0 else -0.5 * f)
	if v.job.a != "tut":
		for q in 4:   # arkada açılan iz
			var u := fmod(rt * 0.8 + q * 0.25, 1.0)
			var c := p - d * (14.0 + 20.0 * u) + Vector2(0, 5)
			draw_arc(c, 3.0 + 7.0 * u, 0.1, PI - 0.1, 8, Color(0.88, 0.96, 1.0, 0.35 * (1.0 - u)), 1.0)
	else:
		draw_arc(p + Vector2(0, 6), 20.0 + 2.0 * sin(rt * 2.0), 0.3, PI - 0.3, 14, Color(0.88, 0.96, 1.0, 0.22), 1.0)

## kürek: ellerden suya; olta: tutarken
func _kurek(p: Vector2, v: Dictionary) -> void:
	var f := 1.0 if v.face >= 0 else -1.0
	if v.job.a == "tut":
		var u := p + Vector2(20.0 * f, -20.0)
		var e := p + Vector2(26.0 * f, 7.0 + 0.8 * sin(rt * 2.2))
		draw_line(p + Vector2(4.0 * f, -9.0), u, Color("8a6238"), 1.1, true)
		draw_line(u, e, Color(0.95, 0.95, 0.9, 0.7), 0.5, true)
		draw_arc(e, 2.2 + 1.2 * sin(rt * 2.2), 0.0, TAU, 10, Color(0.9, 0.97, 1.0, 0.5), 0.7)
		return
	var a: float = v.an * 4.0
	var h := p + Vector2((5.0 + 3.0 * cos(a)) * f, -11.0 + 1.5 * sin(a))
	var s := p + Vector2((2.0 + 9.0 * cos(a)) * f, 9.0 + 2.5 * minf(0.0, sin(a)))
	draw_line(h, s, Color("7a5430"), 1.3, true)
	draw_colored_polygon(PackedVector2Array([s + Vector2(-1.5, -4), s + Vector2(1.5, -4), s + Vector2(1.9, 1), s + Vector2(-1.9, 1)]), Color("93683c"))
	if sin(a) > 0.3:
		draw_arc(s + Vector2(0, 1), 3.4, 0.2, PI - 0.2, 7, Color(0.9, 0.97, 1.0, 0.5), 0.8)

## çocuk kızağı: binince altında, çekerken arkasında (ipiyle)
func _kizak(v: Dictionary, p: Vector2) -> void:
	var f := -1.0 if v.face < 0 else 1.0
	if v.job.u < 1.0:
		spr("kizak", p + Vector2(2.0 * f, 1.0), 1.0, v.face < 0)
		for q in 3:   # arkasından savrulan kar
			var u := fmod(rt * 3.0 + q * 0.33, 1.0)
			draw_circle(p + Vector2((-9.0 - 9.0 * u) * f, -1.0 - 5.0 * u), 1.4 * (1.0 - u) + 0.4, Color(1, 1, 1, 0.7 * (1.0 - u)))
	else:
		var a := p + Vector2(-17.0 * f, 0.5)
		draw_line(a + Vector2(9.0 * f, -4.0), p + Vector2(-2.0 * f, -7.0), Color("8a6a40"), 0.8, true)
		spr("kizak", a, 1.0, v.face < 0)

func _kartopu(v: Dictionary, p: Vector2) -> void:
	var e = Game.Kis.es(g, v)
	if e == null or e.job.ph != "work":
		return
	var u := fmod(rt / Game.Kis.TOP_T + int(v.job.n) * 0.5 + 0.15, 1.0)   # el öne gelince çıkar
	var q := Game.iso(e.x, e.y) + Vector2(0, -9)
	var a := p + Vector2(0, -13)
	if u < 0.32:
		var w := u / 0.32
		draw_circle(a.lerp(q, w) + Vector2(0, -11.0 * sin(PI * w)), 1.9, Color(0.97, 0.99, 1.0))
	elif u < 0.5:   # dağılır
		var w := (u - 0.32) / 0.18
		for k in 5:
			draw_circle(q + Vector2.from_angle(k * 1.3 + 0.4) * 7.0 * w + Vector2(0, 5.0 * w * w), 1.2 * (1.0 - w), Color(1, 1, 1, 1.0 - w))

## kardan adam: önce tek top, sonra iki, sonra başı ve şapkası
func draw_kardan(o: Dictionary, p: Vector2) -> void:
	var k := mini(2, floori(o.p))
	var u: float = 1.0 if o.p >= 3.0 else 0.6 + 0.4 * (o.p - k)
	ellipse(p + Vector2(2, 1), 9, 4, Color(SHADOW, 0.22))
	if k > 0 and o.p < 3.0:
		spr("kardan%d" % (k - 1), p)
	spr("kardan%d" % k, p, u if k == 0 else 1.0, false, Color(1, 1, 1, clampf(g.snow * 2.0, 0.0, 1.0) * (1.0 if k == 0 else clampf((o.p - k) * 2.0, 0.0, 1.0) if o.p < 3.0 else 1.0)))

const TACR := [Color("f4efe0"), Color("f0b429"), Color("d9483b"), Color("8f5bc4")]
## küçük çiçek (beyaz taç yaprağı renklenir)
func _cicek(c: Vector2, r: float, renk: Color) -> void:
	spr("cic", c, r, false, renk)

## gelin ve damadın başında çiçek tacı
func _tac(top: Vector2, v: Dictionary) -> void:
	spr("tac%d" % (int(v.job.n) % 3), top + Vector2(0, 2.6), 0.92, v.face < 0)

## düğün yeri: yerde çiçek halkası, havada süzülen yapraklar
func _dugun_yer() -> void:
	var c := Game.iso_v(Game.Dug.orta(g))
	for q in 40:
		var a := TAU * q / 40.0
		var r := 1.0 + 0.08 * sin(q * 2.7)
		var n := c + Vector2(cos(a) * 27.0 * r, sin(a) * 13.0 * r)
		if q % 2 == 0:
			_cicek(n, 1.0 + 0.25 * sin(q * 1.9), TACR[(q / 2) % 4])
		else:
			draw_line(n - Vector2(1.6, 0.3), n + Vector2(1.6, -0.5), Color("5d8a35"), 1.0)

func _dugun_hava() -> void:
	var c := Game.iso_v(Game.Dug.orta(g))
	for q in 16:
		var u := fmod(rt * 0.16 + q / 16.0, 1.0)
		var x := sin(q * 12.9) * 34.0 + 5.0 * sin(rt * 1.4 + q)
		var n := c + Vector2(x, -62.0 + 64.0 * u + 9.0 * sin(q * 3.1))
		draw_set_transform(n, rt * 1.3 + q, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 1.3, Color(TACR[q % 4], 0.9 * sin(PI * u)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## ateş başında oturana kütük tabure: üstü oturan köylünün kalçası hizasında (sit duruşunda kalça ~9.8 px)
func draw_stool(p: Vector2, f: float, k: float) -> void:
	spr("tabure", Vector2(p.x - f * 0.6 * k, p.y), k, false, Color(1, 1, 1, _al))

func _oval(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := []
	for q in 12:
		var a := TAU * q / 12.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	poly(pts, col)

# ---------------- vektör çizim yardımcıları ----------------
func C(h: String, a := 1.0) -> Color:
	var c := Color(h)
	c.a *= a * _al
	return c

func poly(pts: Array, col: Color) -> void:
	if _area(pts) < 0.05:
		return   # noktaya/çizgiye dönmüş şekil üçgenlenemez (tarayıcı konsolunda hata veriyordu)
	draw_colored_polygon(PackedVector2Array(pts), col)

static func _area(pts) -> float:
	var a := 0.0
	var n: int = pts.size()
	for k in n:
		var p: Vector2 = pts[k]
		var q: Vector2 = pts[(k + 1) % n]
		a += p.x * q.y - q.x * p.y
	return absf(a) * 0.5

func lines(pts: Array, col: Color, w: float) -> void:
	draw_polyline(PackedVector2Array(pts), col, w, true)

func qcurve(a: Vector2, c: Vector2, b: Vector2, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	draw_polyline(pts, col, w, true)

func hpbar(p: Vector2, wd: float, v: float) -> void:
	hap(Rect2(p.x - wd / 2, p.y, wd, 3), v, Color("e5481d"))


# ---------------- yeni binalar ----------------
func b_workshop(b: Dictionary, p: Vector2, s: int) -> void:
	spr("b_lodge" if b.done else "s_lodge", p + Vector2(-4, 4), 0.92, false, Color(0.85, 0.85, 0.82, _al))
	if b.done:
		var x := p.x
		var y := p.y
		ellipse(Vector2(x + 22, y + 5), 8, 4, C("7c776d"))
		ellipse(Vector2(x + 22, y + 3), 7, 3, C("9a958a"))
		draw_line(Vector2(x + 17, y + 1), Vector2(x + 25, y - 3), C("efe6cf"), 2.2)
		draw_line(Vector2(x + 19, y - 4), Vector2(x + 27, y + 1), C("efe6cf"), 2.0)
		poly([Vector2(x + 28, y - 1), Vector2(x + 32, y - 6), Vector2(x + 34, y)], C("5d5a55"))

func b_tailor(b: Dictionary, p: Vector2, s: int) -> void:
	spr("b_wattle", p + Vector2(-4, 4), 0.9, false, Color(1, 1, 1, _al))
	var x := p.x
	var y := p.y
	draw_line(Vector2(x + 16, y + 6), Vector2(x + 16, y - 18), C("5a3d22"), 2)
	draw_line(Vector2(x + 30, y), Vector2(x + 30, y - 24), C("5a3d22"), 2)
	draw_line(Vector2(x + 15, y - 17), Vector2(x + 31, y - 23), C("5a3d22"), 1.6)
	if b.done:
		poly([Vector2(x + 18, y - 15), Vector2(x + 28, y - 19), Vector2(x + 28, y - 4), Vector2(x + 18, y - 1)], C("c99a66"))
		poly([Vector2(x + 20, y - 13), Vector2(x + 26, y - 15), Vector2(x + 26, y - 6), Vector2(x + 20, y - 4)], C("b5824f"))

func b_rack(b: Dictionary, p: Vector2, s: int) -> void:
	var x := p.x
	var y := p.y
	for d in [Vector2(-16, 0), Vector2(16, 0), Vector2(0, -8), Vector2(0, 8)]:
		draw_line(p + d, p + d + Vector2(0, -24), C("5e4228"), 2.4)
	lines([Vector2(x - 16, y - 22), Vector2(x, y - 30), Vector2(x + 16, y - 22)], C("6d4c2e"), 2)
	lines([Vector2(x - 16, y - 22), Vector2(x, y - 14), Vector2(x + 16, y - 22)], C("6d4c2e"), 2)
	if b.done:
		var col := ["a8442e", "b8573a", "8f3a26"]
		for k in 5:
			var t := k / 4.0
			var px := x - 12 + t * 24
			var py := y - 22 - absf(t - 0.5) * 16 + 8
			poly([Vector2(px - 2, py), Vector2(px + 2, py), Vector2(px + 1.5, py + 9), Vector2(px - 1.5, py + 8)], C(col[k % 3]))
	if s == 3:
		lines([Vector2(x - 16, y - 23), Vector2(x, y - 31), Vector2(x + 16, y - 23)], C("ffffff", 0.7), 2)

func b_healer(b: Dictionary, p: Vector2, s: int) -> void:
	spr("b_hut" if b.done else "s_hut", p + Vector2(0, 4), 1.0, false, Color(0.72, 0.95, 0.75, _al))
	if b.done:
		for k in 3:
			var px := p.x + 16 + k * 5
			draw_line(Vector2(px, p.y - 14), Vector2(px, p.y - 8), C("6d4c2e"), 1)
			ellipse(Vector2(px, p.y - 6), 2.4, 3.4, C("6f9a4a" if k % 2 else "8fb85a"))

func b_totem(b: Dictionary, p: Vector2, s: int) -> void:
	var x := p.x
	var y := p.y
	ellipse(Vector2(x + 2, y + 1), 9, 3.5, C("141e0a", 0.3))
	draw_rect(Rect2(x - 5, y - 46, 10, 46), C("6b4a2b"))
	for e in [["a8442e", y - 46], ["c9a24a", y - 34], ["3f6e7a", y - 22]]:
		var yy: float = e[1]
		draw_rect(Rect2(x - 5, yy + 2, 10, 9), C(e[0]))
		draw_rect(Rect2(x - 3, yy + 4, 2, 2), C("2a1a0a"))
		draw_rect(Rect2(x + 1, yy + 4, 2, 2), C("2a1a0a"))
		draw_rect(Rect2(x - 2, yy + 8, 4, 1.5), C("2a1a0a"))
	poly([Vector2(x - 5, y - 44), Vector2(x - 17, y - 50), Vector2(x - 14, y - 42), Vector2(x - 5, y - 40)], C("8a5a2e"))
	poly([Vector2(x + 5, y - 44), Vector2(x + 17, y - 50), Vector2(x + 14, y - 42), Vector2(x + 5, y - 40)], C("8a5a2e"))
	poly([Vector2(x - 6, y - 46), Vector2(x, y - 54), Vector2(x + 6, y - 46)], C("c9a24a"))
	if b.done and g.is_night():
		ellipse(Vector2(x, y - 50), 3 + sin(rt * 3), 2, Color(1, 0.78, 0.35, 0.6))

## ağıl resminin ön yarısı (sol çit, kapı, sağ direk; resmin en ve boyuna oranla): hayvanlardan sonra bir daha
## çizilir ki sırtları çitin üstünden görünsün, ayakları çitin arkasında kalsın
const AGIL_ON := [0, 228, 52, 232, 64, 240, 176, 306, 176, 290, 218, 288, 220, 320, 336, 376, 336, 333, 390, 333, 392, 352, 543, 314, 543, 275, 592, 275, 600, 298, 646, 236, 704, 228, 704, 592, 0, 592]
var _agil := {}   # resim adı -> [noktalar, resimdeki yerleri, üçgenler, renkler, sayfa]
func _agil_on(p: Vector2) -> void:
	var n: String = SNOWN["b_pen"] if snowy and SNOWN.has("b_pen") else "b_pen"
	if not _agil.has(n):
		var q: Array = _spc(n)
		var kay: Rect2 = q[1]
		var tb: Vector2 = q[0].get_size()
		var P := PackedVector2Array()
		var U := PackedVector2Array()
		var R := PackedColorArray()
		for k in AGIL_ON.size() / 2:
			var o := Vector2(AGIL_ON[k * 2] / 704.0, AGIL_ON[k * 2 + 1] / 592.0)
			P.append(o * Vector2(q[4], q[5]) - Vector2(q[2], q[3]))
			U.append((kay.position + o * kay.size) / tb)
			R.append(Color.WHITE)
		_agil[n] = [P, U, Geometry2D.triangulate_polygon(P), R, q[0].get_rid()]
	var e: Array = _agil[n]
	draw_set_transform(p)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), e[2], e[0], e[3], e[1], PackedInt32Array(), PackedFloat32Array(), e[4])
	draw_set_transform_matrix(Transform2D.IDENTITY)

func b_pen(b: Dictionary, p: Vector2, s: int) -> void:
	var cs := []
	for c in [Vector2(0, -16), Vector2(32, 0), Vector2(0, 16), Vector2(-32, 0)]:
		cs.append(p + c * 0.85)
	for k in 4:
		if k == 2 and b.done:
			continue
		var a: Vector2 = cs[k]
		var d: Vector2 = cs[(k + 1) % 4]
		draw_line(a + Vector2(0, -5), d + Vector2(0, -5), C("7a5530"), 2)
		draw_line(a + Vector2(0, -10), d + Vector2(0, -10), C("7a5530"), 2)
	for a in cs:
		draw_rect(Rect2(a.x - 1.6, a.y - 14, 3.2, 14), C("5a3d22"))
	if b.done:
		ellipse(p + Vector2(14, -1), 5, 2.5, C("c9b37a"))


# ---------------- hayvanlar ve düşmanlar ----------------
const WCOL := {"goat": ["d9d2c4", "a08a6a"], "sheep": ["ece6d8", "3b332c"], "boar": ["4a3a2c", "2e241b"]}

const WSH := {"ox": [20, 6], "mammoth": [26, 7], "rhino": [18, 5], "boar": [10, 3], "goat": [9, 3], "sheep": [9, 3],
	"horse": [18, 5.5], "bison": [22, 6.5], "rein": [16, 4.5], "mega": [20, 5.5], "hare": [9, 2.6], "fox": [11, 3], "ibex": [13, 3.8], "beaver": [10, 3]}
const WPRE := {"ox": "bison", "mammoth": "mam", "rhino": "rhino", "boar": "boar", "goat": "goat", "sheep": "sheep",
	"horse": "horse", "bison": "bison", "rein": "rein", "mega": "mega", "hare": "hare", "fox": "fox", "ibex": "ibex", "beaver": "beaver"}
const WK := {"ox": 0.8, "boar": 1.25, "fox": 0.88, "hare": 0.76, "beaver": 0.72}   # çizim ölçüsü: kunduz öküz, tavşan domuz kadar durmasın
const WTOP := {"mammoth": 66.0, "rhino": 42.0, "boar": 31.0, "horse": 40.0, "rein": 38.0, "mega": 50.0, "bison": 46.0, "ibex": 34.0, "hare": 20.0, "fox": 21.0, "beaver": 21.0}   # can çubuğunun yüksekliği

## bir yürüme döngüsünde (4 kare) alınan yol, kare biriminde: bacaklar yere basar, kaymaz
## (ekran pikseli; 4 karelik bir yürüme döngüsünde gövdenin ilerlediği yol)
## 12 kareli yeni döngüler (geyik, keçi, koyun, kurt, köpek) Cizim.kare ile seçilir: yolu cizim.json'da
const STRIDE := {"ox": 42.0, "mammoth": 62.0, "rhino": 44.0, "boar": 24.0,
	"horse": 50.0, "bison": 48.0, "rein": 42.0, "mega": 54.0, "hare": 30.0, "fox": 30.0, "ibex": 32.0, "beaver": 14.0}

func gait(a: Dictionary, kind: String, k := 1.0) -> int:
	return int(float(a.get("ad", a.an * 30.0)) / k / STRIDE.get(kind, 32.0) * 4.0) % 4

const OKUZ := Color(1.12, 1.03, 0.93)   # evcil öküz bizondan küçük ve açık renk

func draw_wild(a: Dictionary, p: Vector2) -> void:
	var mv: bool = a.tx != null or a.follow != null
	var pre: String = WPRE[a.t]
	# kışın tilki kutup tilkisi görünüşüne geçer (resmi varsa)
	if a.t == "fox" and g.vis_season() == 3 and SP.has("afox_walk0"):
		pre = "afox"
	var bk: float = WK.get(a.t, float(a.get("pk", 1.0)))   # ağıla giren koyun ve keçi biraz küçülür
	var sh: Vector2 = Vector2(WSH[a.t][0], WSH[a.t][1]) * (1.0 if a.t == "ox" else bk)
	ellipse(p + Vector2(0, 0.5), sh.x, sh.y, Color(0.05, 0.08, 0.03, 0.38))
	var n: String
	var big: bool = a.t == "mammoth" or a.t == "rhino"
	var yeni := Cizim.YUR.has(pre + "_walk")   # 12 kareli döngü ve duruş karesi (tavşan ve kunduz dışında hepsi)
	var avda: bool = not mv and g.t - float(a.get("av", -9.0)) < 1.6
	if avda:   # mızrak yiyince irkilir, karşılık verirken ileri atılır
		var ir: float = g.t - float(a.get("vt", -9.0))
		p.x -= a.face * 2.4 * exp(-ir * 6.0) * float(ir >= 0.0)
		if not big and a.hit > 1.35:
			p.x += a.face * 5.0 * sin(clampf((1.8 - a.hit) / 0.45, 0.0, 1.0) * PI)
	if big and a.hit > (1.9 if a.t == "mammoth" else 1.2):
		n = "%s_atk%d" % [pre, int(a.hit * 4) % 2]
	elif mv:
		n = Cizim.kare(pre + "_walk", float(a.get("ad", 0.0)) / bk) if yeni else "%s_walk%d" % [pre, gait(a, a.t, bk)]
	elif avda and yeni:
		n = pre + "_walk_dur"
	elif a.t == "mammoth":
		n = "mam_graze%d" % (int(rt * 0.7 + a.x) % 2)
	elif a.t == "rhino":
		n = "rhino_walk_dur"
	else:
		var ot := int(rt * 0.25 + a.x * 3 + a.y * 7) % 3   # üç vaktin ikisinde otlar; ağılda çoğu zaman başı yukarıda durur
		n = pre + ("_graze" if (ot == 0 if a.pen != null else ot != 0) else ("_walk_dur" if yeni else "_walk0"))
	if a.t == "ox":
		spr(n, p, bk, a.face < 0, OKUZ)
		return
	spr(n, p, bk, a.face < 0)
	if a.t != "goat" and a.t != "sheep" and a.hp < Game.WILDP[a.t].hp:
		var top: float = WTOP.get(a.t, 26.0)
		hpbar(Vector2(p.x, p.y - top), 20.0 if a.t == "mammoth" else 14.0, a.hp / float(Game.WILDP[a.t].hp))

func draw_bear(w: Dictionary, p: Vector2) -> void:
	ellipse(p + Vector2(3, 1), 17, 5, Color(0.06, 0.09, 0.03, 0.3))
	var n: String
	var yakin: bool = w.get("du", false) and w.tgt != null
	if w.bite > 1.55:   # pençe indi
		n = "bear_atk1"
	elif w.bite > 1.25 or (yakin and w.bite < 0.45):   # şaha kalkmış, vurmak üzere
		n = "bear_atk0"
	elif w.path.is_empty() or yakin:
		n = "bear_walk_dur"
	else:
		n = Cizim.kare("bear_walk", float(w.get("ad", 0.0)))
	spr(n, p, 1.0, w.face < 0)
	if g.is_night():
		if n.begins_with("bear_walk"):
			oval(p + Vector2(27.3 * w.face, -14.6), 0.9, 0.7, Color("ffd34a"), 6)
	if w.hp < 6:
		hpbar(Vector2(p.x, p.y - (58 if n.begins_with("bear_atk") else 46)), 16, w.hp / 6.0)

## akıncı: köylülerle aynı eklemli çizim, kendi kılığı (pr00–pr02) ve silahı; reis pr03 (tools/akinci.py)
func draw_raider(w: Dictionary, p: Vector2) -> void:
	if not w.has("no"):
		w.no = 0
		for q in (g.campers if w.kind == "camper" else g.raiders):
			if is_same(q, w):
				break
			w.no += 1
	var no: int = w.no
	var reis: bool = w.get("chief", false)
	var id := -100 - no - (300 if w.kind == "camper" else 0)
	var miz := no % 2 == 0
	var sv := clampi(g.age - 1, 0, 2)
	var esya: String = "reis_balta" if reis else (("sl_miz%d" if miz else "sl_topuz%d") % sv)
	var tg = w.tgt
	var yol: bool = not w.path.is_empty()
	var kind := "idle"
	var t: float = w.an
	var d := Vector2.ZERO   # baktığı yer (ekranda)
	if w.fz != null:
		kind = "mizrakla" if miz and not reis else "vur"
		d = Game.iso(w.fz.i + 0.5, w.fz.j + 0.5) - p
		yol = false
	elif tg != null and not tg.hidden and Game.d2(tg.x, tg.y, w.x, w.y) < 0.75:
		# vuruş anı ısırma sayacının sıfırlandığı an: dürtme ve indirme tam o anda biter
		kind = "mizrakla" if miz and not reis else "vur"
		t = (0.60 + clampf((1.3 - w.bite) / 1.3, 0.0, 0.88)) * 0.8
		d = Game.iso(tg.x, tg.y) - p
		yol = false
	elif yol:
		kind = "walk"
		d = Game.iso_v(w.path[0]) - p
		if w.loot != null:
			kind = "carryb"
			esya = "b_ganimet"
		elif miz and not reis:
			kind = "spear"
	else:
		t = rt + no * 0.37
	var P := Rig.pose(kind, t, float(w.get("af", 0.0)) if yol else -1.0, float(w.get("ks", 0.0)) if yol else 0.0)
	if reis:
		if kind == "vur":
			esya = "reis_baltav"
		elif esya == "reis_balta":   # baltası omzunda
			P.uan = 0.25 - 0.10 * sin(float(w.get("af", 0.0))) * float(yol)
			P.eln = 1.45
			P.tool = PI + 0.45 - P.uan - P.eln
	elif kind == "spear" or kind == "idle":
		if kind == "idle":
			P.uan = 0.3
			P.eln = 1.2
		P.tool = PI - 0.1 - P.uan - P.eln
	elif kind == "walk":
		P.tool = 2.25 - P.uan - P.eln   # topuz elinde, başı öne ve yukarı
	if not lod:
		_gecis(id, kind, P)
	var yon := 0
	if reis or (kind != "mizrakla" and kind != "vur"):
		yon = _yonler.get(id, 0)
		if d.length_squared() >= 9.0 or yon == 0 and reis:
			yon = yon_bul(d)
			if reis and yon == 0:
				yon = 1 if d.y >= -1.0 else -1
			_yonler[id] = yon
	var k := (1.2 if reis else 1.03 + 0.03 * (no * 5 % 3))
	ellipse(p + Vector2(2, 1), 7.0 * k * k, 3.0 * k * k, Color(0.08, 0.12, 0.04, 0.28))
	_dusman_izi(p, 10.5 if reis else 7.5)
	var f1 := -1.0 if w.face < 0 else 1.0
	var egik := f1 * (-0.10 + 0.03 * sin(float(w.get("af", 0.0))))
	if reis and yon != -1:
		_sancak(p + Vector2(-5.5 * f1, -31.0), 0.55, egik)
	var top := Rig.draw(self, atlas2, SP, "pr%02d" % (3 if reis else no % 3), P, p, -1.0 if w.face < 0 else 1.0, k, Color.WHITE, esya, float(P.tool), {"yon": yon})
	if reis and yon == -1:   # sırtı bize dönük: sancak pelerinin üstünde
		_sancak(p + Vector2(2.5 * f1, -29.0), 0.55, egik)
	var tam: float = w.get("hpm", 4.0)
	if w.hp < tam:
		hpbar(Vector2(p.x, top.y - (17 if reis else 7)), 18 if reis else 12, w.hp / tam)

## akıncı reisinin sırtındaki sancak: kafatası direğinin üst kısmı (taşlı dibi çizilmez); p: direğin sırta girdiği yer
func _sancak(p: Vector2, k: float, egik: float) -> void:
	var s = SPC.get("b_kafatasi")
	if s == null:
		s = _spc("b_kafatasi")
	var r: Rect2 = s[1]
	draw_set_transform(p, egik, Vector2(k, k))
	draw_texture_rect_region(s[0], Rect2(-s[4] * 0.5, -s[5] * 0.74, s[4], s[5] * 0.74), Rect2(r.position, r.size * Vector2(1.0, 0.74)))
	draw_set_transform_matrix(Transform2D.IDENTITY)

## akıncının ayağının dibindeki ince kızıl halka: kalabalıkta köylüyle karışmasın
func _dusman_izi(c: Vector2, rx: float) -> void:
	draw_set_transform(c, 0, Vector2(1, 0.5))
	draw_arc(Vector2.ZERO, rx, 0, TAU, 28, Color(0.86, 0.2, 0.12, 0.55), 1.1, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func flag(p: Vector2) -> void:
	banner(p, 17.0, 11.0, 6.5, Color("f0a63a"))

## dalgalanan kumaş sancak: ışık/gölge kıvrımlı, ucu çatallı
func banner(p: Vector2, h: float, w: float, th: float, col: Color, dir := 1.0) -> void:
	draw_line(p, p - Vector2(0, h + 1.5), Color(0.16, 0.1, 0.05), 1.7, true)
	draw_line(p, p - Vector2(0, h + 1.5), Color(0.5, 0.35, 0.2), 0.8, true)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var top := p - Vector2(0, h)
	for k in 7:
		var u := k / 6.0
		var ph := rt * 4.5 - u * 5.0 + p.x * 0.05
		var y := sin(ph) * 1.5 * u * th / 7.0
		var x := top.x + dir * u * w
		var c := col.lightened(0.2 * maxf(0.0, cos(ph)) * u).darkened(0.28 * maxf(0.0, -cos(ph)) * u + 0.05)
		c.a = col.a
		pts.append_array([Vector2(x, top.y + y + u * th * 0.12), Vector2(x, top.y + y + th * (1.0 - u * 0.22))])
		cols.append_array([c, c.darkened(0.12)])
		if k > 0:
			var n := k * 2
			idx.append_array([n - 2, n - 1, n, n - 1, n + 1, n])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)
	var ust := PackedVector2Array()      # kenar yumuşatma: üçgenler basamaklı görünüyordu
	var alt := PackedVector2Array()
	for k in 7:
		ust.append(pts[k * 2])
		alt.append(pts[k * 2 + 1])
	alt.reverse()
	ust.append_array(alt)
	draw_polyline(ust, col.darkened(0.18), 0.7, true)


func draw_arrows() -> void:
	for a in g.arrows:
		var p0: Vector2 = Game.iso(a.a.x, a.a.y) - Vector2(0, a.get("h", 46.0))
		var p1: Vector2 = Game.iso(a.b.x, a.b.y) - Vector2(0, 10)
		var k: float = clampf(1.0 - a.t / 0.35, 0.0, 1.0)
		var hd := p0.lerp(p1, k)
		hd.y -= sin(k * PI) * 5.0   # hafif kavis
		if a.get("k", "") == "tas":
			draw_circle(hd, 1.5, Color(0.42, 0.4, 0.37))
		else:
			Props.draw(self, null, {}, a.get("k", "sl_ok0"), Vector2.ZERO, (p1 - p0).angle() - PI * 0.5, hd, 1.0, 1.0)
			draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_wall(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	if SP.has("wl_%s_seg" % b.k):
		_wall_spr(b, p, prog, s)
		return
	var a := 0.35 + 0.65 * prog
	var stone: bool = b.k == "swall"
	var h := 13.0 if stone else 17.0
	var c1 := Color(0.58, 0.56, 0.52, a) if stone else Color(0.45, 0.31, 0.18, a)
	var c2 := Color(0.72, 0.7, 0.66, a) if stone else Color(0.6, 0.43, 0.26, a)
	if s == 3:
		c2 = c2.lerp(Color(0.95, 0.96, 0.97, a), 0.5)
	var any := false
	for dv in [Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 1)]:
		var nb = g.bld_at[(b.j + dv.y) * Game.N + b.i + dv.x] if g.inb(b.i + dv.x, b.j + dv.y) else null
		if nb == null or nb.k != b.k:
			continue
		any = true
		if dv.x < 0 or dv.y > 0:
			continue   # komşu kendi tarafını çizer
		var q := p + Vector2((dv.x - dv.y) * 32, (dv.x + dv.y) * 16)
		var m := p.lerp(q, 0.5)
		draw_colored_polygon(PackedVector2Array([p, m, m - Vector2(0, h), p - Vector2(0, h)]), c1)
		draw_line(p - Vector2(0, h), m - Vector2(0, h), c2, 3.0)
		var q2 := q
		draw_colored_polygon(PackedVector2Array([m, q2, q2 - Vector2(0, h), m - Vector2(0, h)]), c1)
		draw_line(m - Vector2(0, h), q2 - Vector2(0, h), c2, 3.0)
		if not stone:
			for t in [0.25, 0.5, 0.75]:
				var x := p.lerp(q, t)
				draw_line(x, x - Vector2(0, h + 3), Color(0.33, 0.22, 0.12, a), 1.2)
	if not any or true:
		draw_rect(Rect2(p.x - 3, p.y - h - 4, 6, h + 4), c1)
		draw_rect(Rect2(p.x - 3, p.y - h - 4, 6, 3), c2)
	if not b.done:
		bar(p + Vector2(0, -h - 12), prog)

## duvar parçasının kapıya kadar olan yarısı
func _yarim(n: String, p: Vector2, dv: Vector2i, col: Color) -> void:
	if snowy and SNOWN.has(n):
		n = SNOWN[n]
	if not SP.has(n):
		return
	var s = SPC.get(n)
	if s == null:
		s = _spc(n)
	var fl: bool = dv.x == 0
	var o := p
	if dv == Vector2i(-1, 0):
		o = p - Vector2(32, 16)
	elif dv == Vector2i(0, -1):
		o = p + Vector2(32, -16)
	var x0: float = o.x + s[2] - s[4] if fl else o.x - s[2]
	var x1: float = x0 + s[4]
	var sol: bool = dv.x == 1 or dv.y == -1   # sol yarısı kalır
	var a0 := x0 if sol else maxf(x0, p.x - 17.0)
	var a1 := minf(x1, p.x + 17.0) if sol else x1
	var src: Rect2 = s[1]
	var k: float = src.size.x / s[4]
	var u0: float = (x1 - a1) * k if fl else (a0 - x0) * k
	var en := a1 - a0
	draw_texture_rect_region(s[0], Rect2(a0, o.y - s[3], -en if fl else en, s[5]), Rect2(src.position.x + u0, src.position.y, en * k, src.size.y), col)

## duvar resimleri: komşu duvara doğru parça (sağ-aşağı olduğu gibi, sağ-yukarı aynalanmış), ortada direk
func _wall_spr(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	var col := Color(0.93, 0.95, 1.0) if s == 3 else Color.WHITE
	if not b.done:
		col.a = _ins(prog)
	for dv in [Vector2i(0, -1), Vector2i(1, 0)]:
		var nb = g.bld_at[(b.j + dv.y) * Game.N + b.i + dv.x] if g.inb(b.i + dv.x, b.j + dv.y) else null
		if nb == null or nb.k != b.k:
			continue
		var n := "wl_%s_%s" % [b.k, "seg" if b.done and nb.done else "s"]
		if dv.x == 1:
			spr(n, p, 1.0, false, col)
		else:
			spr(n, p + Vector2(32, -16), 1.0, true, col)
	for dv in Game.DIRS4:   # kapıya bakan yan: duvarın yarım parçası kapının direğine dayanır
		var kn = g.bld_at[(b.j + dv.y) * Game.N + b.i + dv.x] if g.inb(b.i + dv.x, b.j + dv.y) else null
		if kn != null and kn.k == "kapi":
			_yarim("wl_%s_%s" % [b.k, "seg" if b.done else "s"], p, dv, col)
	spr("wl_%s_post" % b.k, p, 1.0, false, col)
	if not b.done and prog > 0.0:   # çizilen uzun duvarın her parçasında boş çubuk olmasın
		bar(p + Vector2(0, -36), prog)

func oval(c: Vector2, rx: float, ry: float, col: Color, n := 16) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in n:
		var a := TAU * k / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)
	return pts

func draw_well(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	if SP.has("b_well"):
		# ChatGPT resmi: inşaat, bitmiş; kışın karlı, kuraklıkta ya da su bitince kuru hali
		ellipse(p + Vector2(5, 3), 21, 8, SHADOW)
		if not b.done:
			spr("s_well", p, 1.0, false, Color(1, 1, 1, _ins(prog)))
			bar(p + Vector2(0, -40), prog)
		elif s == 3:
			spr("b_well_snow", p, 1.0, false, Color(1, 1, 1, _al))
		elif g.wk() == "drought" or int(b.get("wy", 30)) <= 0:
			spr("b_well_dry", p, 1.0, false, Color(1, 1, 1, _al))
		else:
			spr("b_well", p, 1.0, false, Color(1, 1, 1, _al))
		return
	# resim yoksa: taş bilezikli kuyu, iki direk, makara, ip ve kova
	var a := 0.35 + 0.65 * prog
	ellipse(p + Vector2(5, 3), 22, 9, SHADOW)
	var H := 9.0 * (0.4 + 0.6 * prog)
	var side := Color(0.5, 0.48, 0.44, a)
	var top := Color(0.68, 0.66, 0.61, a)
	if s == 3:
		top = top.lerp(Color(0.95, 0.96, 0.97, a), 0.55)
	oval(p, 17, 8.5, side.darkened(0.15))
	draw_colored_polygon(PackedVector2Array([p + Vector2(-17, 0), p + Vector2(17, 0), p + Vector2(17, -H), p + Vector2(-17, -H)]), side)
	oval(p - Vector2(0, H), 17, 8.5, top)
	oval(p - Vector2(0, H), 11, 5.2, Color(0.12, 0.2, 0.27, a) if b.done else Color(0.25, 0.2, 0.15, a))
	if b.done:
		oval(p - Vector2(0, H - 0.6), 8, 3.4, Color(0.25, 0.45, 0.6, 0.9))
		for q in 5:   # taş dokusu
			var x := -14.0 + q * 7.0
			draw_line(p + Vector2(x, -2), p + Vector2(x + 3, -H + 2), Color(0.38, 0.36, 0.33, a), 1.0)
		var wood := Color(0.42, 0.29, 0.17, a)
		draw_line(p + Vector2(-15, -H), p + Vector2(-13, -H - 26), wood, 3.0)
		draw_line(p + Vector2(15, -H), p + Vector2(13, -H - 26), wood, 3.0)
		draw_line(p + Vector2(-15, -H - 24), p + Vector2(15, -H - 24), Color(0.55, 0.39, 0.22, a), 3.0)
		draw_rect(Rect2(p.x - 3, p.y - H - 27, 6, 6), Color(0.33, 0.22, 0.12, a))
		draw_line(p + Vector2(0, -H - 22), p + Vector2(0, -H - 9), Color(0.82, 0.74, 0.55, a), 1.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-3.5, -H - 10), p + Vector2(3.5, -H - 10), p + Vector2(2.6, -H - 4), p + Vector2(-2.6, -H - 4)]), Color(0.5, 0.33, 0.18, a))
	else:
		bar(p + Vector2(0, -H - 16), prog)

var _flames_after := false

func flame(p: Vector2, sc: float, seed: float) -> void:
	# titrek alev: boyalı alev kareleri yumuşak geçişle, iki dil üst üste
	for k in 2:
		var ft := rt * (7.0 + k * 1.6) + seed * 1.7 + k * 2.3
		var fk := int(ft) % 4
		var fa := ft - floorf(ft)
		var q := p + Vector2((k * 2 - 1) * 3.0 * sc, 2.0 - k * 2.0)
		var z := sc * (1.15 - k * 0.25)
		spr("alev%d" % fk, q, z, k == 1, Color(1, 1, 1, 1.0 - fa * 0.6))
		spr("alev%d" % ((fk + 1) % 4), q, z, k == 1, Color(1, 1, 1, fa))

func draw_forester(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	if sprite_bld(b, p, prog, s, "forester", 56):
		return
	var a := 0.35 + 0.65 * prog
	ellipse(p + Vector2(6, 3), 26, 10, SHADOW)
	if b.done:
		spr("b_hut", p + Vector2(-6, 2), 0.7)
	else:
		spr("s_hut", p + Vector2(-6, 2), 0.7)
		bar(p + Vector2(0, -44), prog)
	var g1 := Color(0.3, 0.5, 0.22, a) if s != 3 else Color(0.5, 0.58, 0.5, a)
	for q in [Vector2(16, 4), Vector2(22, -2), Vector2(10, 10)]:
		draw_line(p + q, p + q - Vector2(0, 6), Color(0.4, 0.28, 0.16, a), 1.2)
		poly([p + q - Vector2(0, 16), p + q + Vector2(4, -5), p + q + Vector2(-4, -5)], g1)

func draw_trap(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	if SP.has("b_trap"):
		var tc := Color(0.93, 0.95, 1.0) if s == 3 else Color.WHITE
		spr("b_trap" if b.done else "s_trap", p, 1.0, false, tc)
		if not b.done and not b.get("sprung", false):
			bar(p + Vector2(0, -18), prog)
		return
	# kurt çukuru: kuruluyken dalla örtülü, tetiklenince açık çukur ve kazıklar
	if b.done:
		poly([p + Vector2(0, -8), p + Vector2(16, 0), p + Vector2(0, 8), p + Vector2(-16, 0)], Color(0.45, 0.36, 0.22, 0.85) if s != 3 else Color(0.85, 0.86, 0.86, 0.85))
		for q in 4:
			var x := -10.0 + q * 6.5
			draw_line(p + Vector2(x, -4), p + Vector2(x + 6, 4), Color(0.36, 0.25, 0.14), 1.3)
		poly([p + Vector2(-5, -2), p + Vector2(0, -6), p + Vector2(4, -1)], Color(0.35, 0.5, 0.22, 0.8))
	else:
		poly([p + Vector2(0, -8), p + Vector2(16, 0), p + Vector2(0, 8), p + Vector2(-16, 0)], Color(0.15, 0.1, 0.06, 0.9))
		for q in 5:
			var x := -9.0 + q * 4.5
			draw_line(p + Vector2(x, 2), p + Vector2(x + 1, -6), Color(0.62, 0.48, 0.3), 1.5)
		bar(p + Vector2(0, -16), prog)

const TRIBE_HUTS := [Vector2(-1.6, -1.4), Vector2(1.4, -1.8), Vector2(-2.2, 0.6), Vector2(2.0, 0.2), Vector2(-0.6, 1.9), Vector2(1.2, 2.0), Vector2(-3.0, -1.1), Vector2(-1.0, -2.9)]

func draw_tribe(tb: Dictionary, p: Vector2) -> void:
	# komşu köy: çember şeklinde kulübeler, ortada ocak, kabile renginde sancak
	var n := clampi(2 + int(tb.pop) / 6, 3, TRIBE_HUTS.size())
	var items := []
	for k in n:
		var o: Vector2 = TRIBE_HUTS[k]
		items.append([o.x + o.y, Game.iso(o.x, o.y) - Game.iso(0, 0)])
	items.sort_custom(func(a, b): return a[0] < b[0])
	var col := Color(str(tb.col))
	var back := true
	for it in items:
		if back and it[0] > 0:
			back = false
			_tribe_mid(tb, p, col)
		spr("b_hut", p + it[1] + Vector2(0, 4), 0.85)
	if back:
		_tribe_mid(tb, p, col)
	if sel == tb:
		ring(p + Vector2(0, 2), 70, 34)

func _tribe_mid(tb: Dictionary, p: Vector2, col: Color) -> void:
	spr("b_fire", p + Vector2(0, 4), 0.9)
	flame(p + Vector2(0, 0), 0.5, float(tb.id) * 1.7)
	ocak_halki(p + Vector2(0, 4), 1 if g.is_night() else 3, int(tb.i) + int(tb.id))
	var q := p + Vector2(16, -2)
	if tb.att == "savas" and SP.has("camp_pole"):
		spr("camp_pole", q + Vector2(14, -4), 0.9)
	banner(q, 52.0, 19.0, 11.0, col)

const HK_MAVI := Color(0.84, 0.97, 1.16)
const HK_YESIL := Color(0.86, 1.02, 0.90)
const IZ_T := preload("res://assets/manzara/izler.png")   # pençe, el izi, filiz (tools/izler.py)

func _iz_resim(r: Rect2, orta: Vector2, en: float) -> void:
	var b := Vector2(en, en * r.size.y / r.size.x)
	draw_texture_rect_region(IZ_T, Rect2(orta - b * 0.5, b), r)

## imece: ata tapınağı, yavru köyler ve seçilen yerin işareti (imece.gd)
func _imece_ciz(m: Dictionary, p: Vector2) -> void:
	if is_same(m, g.imece.aday):
		var a := 0.5 + 0.5 * sin(rt * 2.6)
		var K := [p + Vector2(0, -80), p + Vector2(160, 0), p + Vector2(0, 80), p + Vector2(-160, 0)]      # 5×5 kare
		draw_colored_polygon(PackedVector2Array(K), Color(1.0, 0.75, 0.35, 0.10 + 0.08 * a))
		draw_polyline(PackedVector2Array(K + [K[0]]), Color(1.0, 0.82, 0.45, 0.9), 2.0, true)
		if m.tip == "tapinak":
			spr("tp0", p, 1.0, false, Color(1, 1, 1, 0.75))
		else:
			spr(age_sp("hut"), p + Vector2(-26, 0), 0.85, false, Color(1, 1, 1, 0.75))
			spr("b_fire", p + Vector2(22, 10), 0.8, false, Color(1, 1, 1, 0.75))
		return
	if m.hk == "yavru":
		_yavru_ciz(m, p)
		return
	var ev := int(m.ev)
	spr("tp%d" % ev, p)
	if ev >= 4:
		flame(p + Vector2(0, -8), 0.42, 1.3)
	var gt: float = g.t - float(m.get("bit", -99.0))
	if gt < 2.4 and gt >= 0.0:      # aşama bitti: toz kalkar
		for q in 14:
			var u := Vector2.from_angle(q * TAU / 14.0)
			puff(q % 3, p + Vector2(u.x * (50 + gt * 22), u.y * (25 + gt * 10) - gt * 8), 7.0 + gt * 6.0, Color(0.86, 0.80, 0.68, 0.55 * (1.0 - gt / 2.4)))
	if sel == m:
		ring(p + Vector2(0, 2), 78, 39)
	if m.on:
		bar(p + Vector2(0, -106 if ev < 3 else -114), Game.Ime.yuzde(g) / 100.0)

const YAVRU_EV := [Vector2(-1.5, -1.3), Vector2(1.5, -1.5), Vector2(-2.1, 0.9), Vector2(2.1, 0.6), Vector2(-0.3, 2.2), Vector2(0.1, -2.5)]
func _yavru_ciz(m: Dictionary, p: Vector2) -> void:
	if sel == m:
		ring(p + Vector2(0, 2), 100, 50)
	var kar: bool = g.vis_season() == 3
	draw_set_transform(p + Vector2(0, 2), 0.0, Vector2(1.0, 0.5))
	for q in 9:      # çiğnenmiş toprak: ortada koyu, kenarda çimene karışır
		draw_circle(Vector2.ZERO, 108.0 - q * 8.0, Color(0.62, 0.68, 0.76, 0.035) if kar else Color(0.44, 0.33, 0.19, 0.07))
	draw_set_transform(Vector2.ZERO)
	var L := []      # [derinlik, tür, yer, sıra]
	var hn := age_sp("hut")
	for q in clampi(1 + int(m.n) / 7, 3, 6):
		var o: Vector2 = YAVRU_EV[q]
		L.append([o.x + o.y, 0, Game.iso(o.x, o.y) - Game.iso(0, 0), q])
	if int(m.sv) >= 2:
		L.append([0.6, 1, Game.iso(1.7, 2.2) - Game.iso(0, 0), 0])
	if int(m.sv) >= 3:
		L.append([-1.2, 4, Game.iso(-2.6, 1.4) - Game.iso(0, 0), 0])
	L.append([0.05, 2, Vector2(0, 3), 0])
	L.append([0.06, 3, Vector2.ZERO, 0])
	L.sort_custom(func(a, b): return a[0] < b[0])
	for e in L:
		var r: Vector2 = p + e[2]
		match e[1]:
			0:
				var v := "%s_v%d" % [hn, (e[3] + int(m.i)) % 4]
				spr(v if SP.has(v) else hn, r + Vector2(0, 4), 0.82)
				if not lod and not m.kopuk and e[3] % 2 == 0:
					smoke(r + Vector2(5, -30), m.i * 0.37 + e[3] * 1.3, 0.8)
			1:
				spr(age_sp("store"), r + Vector2(0, 4), 0.8)
			2:
				spr("b_fire", r, 0.9)
				if not m.kopuk:
					flame(r + Vector2(0, -3), 0.5, float(m.i))
				banner(r + Vector2(17, -4), 52.0, 19.0, 11.0, Color("e8a33c") if not m.kopuk else Color("8a7f72"))
			3:
				ocak_halki(p + Vector2(0, 3), 1 if g.is_night() else 2 + int(m.sv), int(m.i) + int(m.j))
			4:
				spr(age_sp("rack"), r + Vector2(0, 4), 0.78)

## uzak köylerin ocağı başındakiler: iki yanda duranlar, önde oturanlar (arkadaki kulübenin kapısı açık kalır)
const HALK_YER := [[-31, 4, "idle"], [30, 7, "idle"], [-19, 19, "sit"], [17, 21, "sit"], [-46, 14, "idle"]]
func ocak_halki(p: Vector2, n: int, tohum: int) -> void:
	if lod:
		return
	for q in mini(n, HALK_YER.size()):
		var y: Array = HALK_YER[(q + (2 if n == 1 else 0)) % HALK_YER.size()]
		var r := p + Vector2(y[0], y[1])
		var kim := tohum * 7 + q * 3
		ellipse(r + Vector2(0, 1), 7, 3, SHADOW)
		if y[2] == "sit":
			spr("tabure", r + Vector2(0.6, 0))
		Rig.draw(self, atlas2, SP, _look("f" if (kim + q) % 2 == 1 else "m", kim), Rig.pose(y[2], rt * 0.8 + q * 1.7), r, 1.0 if y[0] < 0 else -1.0, 1.0, Color.WHITE, "", 1.4)

## hikâyelerin haritadaki yerleri
func draw_mark(m: Dictionary, p: Vector2) -> void:
	if m.hk == "tapinak" or m.hk == "yavru":
		_imece_ciz(m, p)
		return
	match str(m.hk):
		"halka":
			spr("hk_halka_a", p, 1.0, false, HK_MAVI if g.saga.perk.has("halkam") else Color.WHITE)
		"kazik", "buz", "sal":
			spr("hk_" + str(m.hk), p)
		"ocakizi":
			ellipse(p, 26, 12, Color(0.16, 0.12, 0.09, 0.35))
			spr("fire_ring", p + Vector2(0, 2), 0.95, false, Color(0.72, 0.72, 0.76))
			spr("camp_ruin", p + Vector2(-26, -6), 0.55, false, Color(0.9, 0.9, 0.92))
			spr("dc_stone0", p + Vector2(20, 6), 0.9)
		"kamp":
			spr("b_hut", p + Vector2(-34, -12), 0.85)
			spr("camp_tent", p + Vector2(32, -14), 0.95, true)
			spr("b_flama", p + Vector2(1, -20), 0.85, false, Color(0.92, 0.86, 1.08))
			spr("b_fire", p + Vector2(0, 6), 0.8)
			flame(p + Vector2(0, 2), 0.45, 2.3)
		"iz":
			for q in 5:      # dev ayının izleri: bir sol, bir sağ
				_iz_resim(Rect2(((q % 2) + (2 if snowy else 0)) * 128, 0, 128, 96), p + Vector2(-40 + q * 17, 16 - q * 8 + (5 if q % 2 == 0 else -5)), 21.0)
			spr("r_rock2", p + Vector2(44, 10), 0.65)
		"in":
			spr("sp_cave", p, 1.0, false, Color(0.8, 0.8, 0.86))
			if fmod(rt + 1.3, 5.0) > 0.22:
				for x in [-3.2, 3.2]:
					oval(p + Vector2(x * 0.8, -9), 2.3, 1.9, Color(0.75, 0.9, 0.3, 0.16), 12)
					oval(p + Vector2(x * 0.8, -9), 1.0, 0.75, Color(0.88, 0.95, 0.42), 10)
		"elmagara":
			spr("sp_cave", p, 1.0, false, Color(1.0, 0.95, 0.9))
			for q in 9:      # oyuğun çevresinde kırmızı el izleri
				var u := Vector2.from_angle(PI * 1.06 + q * PI * 0.88 / 8.0)
				_iz_resim(Rect2((q * 2 % 3) * 64, 96, 64, 64), p + Vector2(0, -7) + Vector2(u.x * (19.0 + (q % 2) * 5.0), u.y * (15.0 + (q % 2) * 6.0)), 12.0)
		"filiz":
			spr("r_rock", p, 1.15)
			_iz_resim(Rect2(192, 96, 64, 96), p + Vector2(-2, -14), 11.0)
			spr("bh_kis" if snowy else "bh_fidan", p + Vector2(27, 9), 0.32 if snowy else 0.9)
		"agilyeri":
			for e in [[-36, 4, 0.9], [-4, -15, 1.0], [30, -4, 0.8]]:
				spr("wl_fence_seg", p + Vector2(e[0], e[1]), e[2], e[0] > 0, Color(0.72, 0.68, 0.66))
			spr("camp_ruin", p + Vector2(4, 8), 0.7)
			spr("dc_stone0", p + Vector2(-20, 14), 1.0)
		"araba":
			ellipse(p + Vector2(2, 2), 26, 9, SHADOW)
			spr("ar_cuval", p, 1.15)
			if g.marks.has(m):      # hikâyenin sonunda dikilen direk
				spr("b_flama", p + Vector2(-34, 4), 0.95)
				var gt := p + Vector2(-34, -41)      # direğin ucunda kehribar güneş taşı
				draw_circle(gt, 5.0, Color(1.0, 0.7, 0.2, 0.14 + 0.05 * sin(rt * 2.0)), true, -1.0, true)
				oval(gt, 2.1, 2.6, Color("8a4a12"), 14)
				oval(gt + Vector2(0, -0.15), 1.6, 2.1, Color("d9861f"), 14)
				oval(gt + Vector2(-0.5, -0.8), 0.6, 0.8, Color("ffd98a"), 8)
		"haydut":
			spr("camp_tent2", p + Vector2(-24, -8), 0.95)
			spr("camp_tent", p + Vector2(24, -6), 0.95, true)
			spr("fire_ring", p + Vector2(0, 8), 0.9)
			flame(p + Vector2(0, 6), 0.4, 1.7)
		"dag":
			spr("hl_rock0", p + Vector2(-14, -8), 1.0, false, Color(0.62, 0.55, 0.55))
			spr("hl_rock2", p + Vector2(20, -3), 0.85, false, Color(0.62, 0.55, 0.55))
			for q in 3:
				var o3 := fposmod(rt * 0.22 + q / 3.0, 1.0)
				draw_circle(p + Vector2(4 + sin(rt + q * 2.0) * 3.0, -30 - o3 * 38), 5.0 + o3 * 9.0, Color(0.5, 0.47, 0.46, 0.34 * (1.0 - o3)), true, -1.0, true)
			if not g.marks.has(m):
				draw_line(p + Vector2(-4, -10), p + Vector2(4, -22), Color(1.0, 0.45, 0.15, 0.8), 1.8, true)
		"tasocak", "damar":
			var c2 := HK_MAVI if m.hk == "tasocak" else HK_YESIL
			spr("hl_rock0", p + Vector2(-14, -8), 0.95, false, c2)
			spr("hl_rock2", p + Vector2(18, -4), 0.8, false, c2)
			spr("r_rock2", p + Vector2(2, 8), 0.7, false, c2)
	if sel == m:
		ring(p + Vector2(0, 2), 74 if m.hk == "halka" else 44, 34 if m.hk == "halka" else 20)
	if is_same(m, g.saga.site) and g.saga.ph == "is" and g.saga.tk.get("t", "") == "yer":
		var a := 0.5 + 0.5 * sin(rt * 2.6)
		draw_set_transform(p + Vector2(0, 2), 0, Vector2(1, 0.48))
		draw_arc(Vector2.ZERO, 40 + 7 * a, 0, TAU, 40, Color(0.78, 0.6, 1.0, 0.85 - 0.5 * a), 2.6, true)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		var y: float = {"buz": -96.0, "sal": -78.0, "kamp": -72.0}.get(str(m.hk), -58.0) - 4.0 * a
		draw_circle(p + Vector2(0, y), 13.5, Color(0.16, 0.1, 0.2, 0.92), true, -1.0, true)
		draw_arc(p + Vector2(0, y), 13.5, 0, TAU, 32, Color("c79bff"), 1.8, true)
		spr("ik_hikaye", p + Vector2(0, y), 0.85)

func draw_camp(c: Dictionary, p: Vector2) -> void:
	if SP.has("camp_tent"):
		spr("camp_tent2", p + Vector2(-16, -6), 1.0)
		spr("camp_pole", p + Vector2(4, -14), 1.0)
		spr("camp_tent", p + Vector2(18, 4), 1.0, true)
		spr("camp_fire", p + Vector2(-2, 12), 1.0)
		flame(p + Vector2(-2, 10), 0.45, 3.0)
		return
	# akıncı kampı: iki koyu çadır, ocak, kafatası direği
	for e in [[Vector2(-18, -4), 1.0], [Vector2(16, 2), 0.85]]:
		var q: Vector2 = p + e[0]
		var k: float = e[1]
		ellipse(q + Vector2(5, 2), 20 * k, 7 * k, SHADOW)
		poly([q + Vector2(0, -34 * k), q + Vector2(17 * k, 2), q + Vector2(0, 7 * k), q + Vector2(-17 * k, 2)], Color(0.32, 0.22, 0.16))
		poly([q + Vector2(0, -34 * k), q + Vector2(0, 7 * k), q + Vector2(-17 * k, 2)], Color(0.24, 0.16, 0.11))
		poly([q + Vector2(-3, 5 * k), q + Vector2(0, -8 * k), q + Vector2(3, 5 * k)], Color(0.08, 0.05, 0.03))
	flame(p + Vector2(0, 10), 0.6, 3.0)
	draw_line(p + Vector2(-2, 12), p + Vector2(-2, -46), Color(0.3, 0.2, 0.12), 2.0)
	poly([p + Vector2(-2, -46), p + Vector2(14, -42), p + Vector2(-2, -36)], Color(0.65, 0.12, 0.08))
	poly([p + Vector2(-5, -32), p + Vector2(1, -32), p + Vector2(1, -27), p + Vector2(-5, -27)], Color(0.9, 0.88, 0.8))

func draw_spec(sp: Dictionary, p: Vector2, s: int) -> void:
	# özel yerler: resim varsa resim, yoksa kodla çizim
	var snow := s == 3
	if SP.has("sp_cave"):
		var n: String = "sp_" + str(sp.spk)
		if sp.spk == "cave" and sp.done:
			n = "sp_cave_done"
		elif sp.spk == "copper" and g.want.get("stone", 0) > 0:
			n = "sp_copper_done"
		spr(n, p, 1.0, false, Color(0.93, 0.95, 1.0) if snow else Color.WHITE)
		return
	match sp.spk:
		"cave":
			ellipse(p + Vector2(6, 4), 30, 11, SHADOW)
			var rk := Color(0.5, 0.47, 0.43) if not snow else Color(0.8, 0.82, 0.84)
			poly([p + Vector2(-28, 6), p + Vector2(-22, -18), p + Vector2(-6, -32), p + Vector2(12, -28), p + Vector2(26, -12), p + Vector2(28, 6), p + Vector2(0, 12)], rk.darkened(0.15))
			poly([p + Vector2(-22, -18), p + Vector2(-6, -32), p + Vector2(12, -28), p + Vector2(4, -14), p + Vector2(-12, -10)], rk)
			poly([p + Vector2(-10, 8), p + Vector2(-9, -6), p + Vector2(0, -14), p + Vector2(9, -6), p + Vector2(10, 8)], Color(0.07, 0.05, 0.04))
			if sp.done:
				for q in [Vector2(-18, -6), Vector2(16, -8), Vector2(20, -2)]:
					poly([p + q + Vector2(-3, 0), p + q + Vector2(0, -3), p + q + Vector2(4, 0), p + q + Vector2(0, 2)], Color(0.72, 0.25, 0.12))
		"ruin":
			ellipse(p + Vector2(5, 3), 26, 9, SHADOW)
			var st := Color(0.6, 0.57, 0.5)
			for e in [[Vector2(-16, 2), 18.0], [Vector2(-4, -6), 26.0], [Vector2(12, 0), 12.0], [Vector2(18, 6), 6.0]]:
				var q: Vector2 = p + e[0]
				var h: float = e[1]
				poly([q + Vector2(-4, 2), q + Vector2(4, 2), q + Vector2(4, -h), q + Vector2(-4, -h)], st.darkened(0.12))
				poly([q + Vector2(-4, -h), q + Vector2(4, -h), q + Vector2(6, -h - 2), q + Vector2(-2, -h - 2)], st.lightened(0.1))
			poly([p + Vector2(-8, -30), p + Vector2(18, -26), p + Vector2(18, -22), p + Vector2(-8, -26)], st)
		"ochre":
			poly([p + Vector2(0, -12), p + Vector2(22, 0), p + Vector2(0, 12), p + Vector2(-22, 0)], Color(0.68, 0.28, 0.14, 0.85))
			poly([p + Vector2(-4, -5), p + Vector2(8, -1), p + Vector2(2, 5), p + Vector2(-10, 1)], Color(0.82, 0.4, 0.18))
		"salt":
			poly([p + Vector2(0, -12), p + Vector2(22, 0), p + Vector2(0, 12), p + Vector2(-22, 0)], Color(0.9, 0.9, 0.86, 0.85))
			oval(p + Vector2(2, 0), 8, 3.5, Color(0.45, 0.62, 0.7, 0.9), 10)
			for q in [Vector2(-12, -2), Vector2(12, 3), Vector2(-4, 6)]:
				poly([p + q + Vector2(-3, 0), p + q + Vector2(0, -6), p + q + Vector2(3, 0)], Color(0.97, 0.97, 0.95))
		"obsidian", "copper":
			var base := Color(0.16, 0.15, 0.18) if sp.spk == "obsidian" else Color(0.45, 0.4, 0.34)
			var vein := Color(0.42, 0.42, 0.55) if sp.spk == "obsidian" else Color(0.25, 0.7, 0.55)
			ellipse(p + Vector2(5, 3), 22, 8, SHADOW)
			for e in [[Vector2(-10, 2), 12.0], [Vector2(6, -2), 16.0], [Vector2(14, 5), 8.0]]:
				var q: Vector2 = p + e[0]
				var h: float = e[1]
				poly([q + Vector2(-9, 2), q + Vector2(-6, -h), q + Vector2(4, -h - 3), q + Vector2(9, 2)], base)
				draw_line(q + Vector2(-4, -2), q + Vector2(2, -h + 2), vein, 2.0)

func _carried(bd: Dictionary) -> bool:
	for v in g.vil:
		if v.job != null and v.job.type == "bury" and v.job.body == bd and v.carry != null:
			return true
	return false

func draw_body(p: Vector2) -> void:
	# deriye sarılı ölü
	ellipse(p + Vector2(2, 2), 13, 4, SHADOW)
	spr("olu", p + Vector2(0, 1))

## inşaat resminin dolgunluğu: işe başlanmadan yarı saydam (planlandı), ilk emekle birlikte hemen dolar
func _ins(prog: float) -> float:
	return minf(1.0, 0.55 + prog * 4.0)

const DIN := {"forester": Color(0.84, 0.95, 1.18), "shaman": Color(0.92, 1.0, 1.16), "grave": Color(0.92, 0.97, 1.08), "trap": Color(0.94, 0.98, 1.1), "menhir": Color(0.94, 0.98, 1.06)}
func sprite_bld(b: Dictionary, p: Vector2, prog: float, s: int, k: String, h: float) -> bool:
	# ChatGPT resmi varsa onu kullan (bitmiş: b_, inşaat: s_); yoksa kodla çizim sürer
	if not SP.has("b_" + k):
		return false
	var col := Color(1, 1, 1, _al)
	if s == 3:
		col = Color(0.93, 0.95, 1.0, _al)
	elif not b.done or age_sp(k) == "b_" + k:   # bu altı yapının ilk çizimleri ötekilerden turuncuydu
		col = Color(DIN.get(k, Color.WHITE), _al)
	if b.done:
		var n := age_sp(k)
		if s == 3 and SP.has(n + "_snow"):
			spr(n + "_snow", p, 1.0, false, Color(1, 1, 1, _al))
		else:
			spr(n, p, 1.0, false, col)
	else:
		spr("s_" + k, p, 1.0, false, Color(col, _ins(prog)))
		bar(p + Vector2(0, -h - 8), prog)
	return true

var _cs := {}   # resim adı -> çeşitlerinin adları (karede ad birleştirilmesin)
func _cesitler(bn: String) -> Array:
	var c = _cs.get(bn)
	if c == null:
		c = range(4).map(func(q): return "%s_v%d" % [bn, q]).filter(func(n): return SP.has(n))
		_cs[bn] = c
	return c

## kulübe, uzun ev, depo ve ambar: yerine göre çatı rengi ve yönü değişir, aralarında toprak görünsün diye biraz küçük
func _ev(b: Dictionary, bn: String, p: Vector2, al := 1.0) -> void:
	var ad := _cesitler(bn)
	var v := Avlu.cesit(b.i, b.j) % ad.size()
	var c := Color(1, 1, 1, al)
	if b.lv >= 2 and bn.begins_with("b_" + b.k):   # uzun ev resmi olmayan çağ: iki kulübe yan yana
		spr(ad[v ^ 1], p + Vector2(-16, -4), 0.72, false, c)
		spr(ad[v], p + Vector2(4, 6), 0.96, false, c)
		return
	spr(ad[v], p + Vector2(0, 3), Avlu.OLCEK_UZUN if b.lv >= 2 else Avlu.OLCEK, false, c)

func draw_grave(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	if sprite_bld(b, p, prog, s, "grave", 30):
		return
	var a := 0.35 + 0.65 * prog
	poly([p + Vector2(0, -15), p + Vector2(30, 0), p + Vector2(0, 15), p + Vector2(-30, 0)], Color(0.42, 0.33, 0.22, 0.55 * a))
	# köşelerde küçük sınır taşları
	for q in [Vector2(0, -13), Vector2(27, 0), Vector2(0, 13), Vector2(-27, 0)]:
		poly([p + q + Vector2(-2.5, 0), p + q + Vector2(0, -5), p + q + Vector2(2.5, 0)], Color(0.62, 0.6, 0.56, a))
	var n := mini(6, int(b.get("gn", 0)))
	var spots := [Vector2(-12, -2), Vector2(4, -6), Vector2(14, 2), Vector2(-3, 5), Vector2(-16, 6), Vector2(8, 8)]
	var earth := Color(0.36, 0.26, 0.16, a) if s != 3 else Color(0.88, 0.89, 0.9, a)
	for k in n:
		var c: Vector2 = p + spots[k]
		poly([c + Vector2(-7, 0), c + Vector2(-3, -3.5), c + Vector2(4, -3.5), c + Vector2(7, 0), c + Vector2(3, 2.5), c + Vector2(-4, 2.5)], earth)
		poly([c + Vector2(-1.8, -2), c + Vector2(-1.4, -10), c + Vector2(1.6, -11), c + Vector2(2, -2)], Color(0.6, 0.58, 0.53, a))
	if not b.done:
		bar(p + Vector2(0, -24), prog)

func draw_shaman(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	if sprite_bld(b, p, prog, s, "shaman", 56):
		return
	# deri gergili konik çadır, üstünde boya işaretleri, tepesinde sırıklar
	var a := 0.35 + 0.65 * prog
	ellipse(p + Vector2(6, 3), 26, 10, SHADOW)
	var H := 46.0 * (0.4 + 0.6 * prog)
	var top := p - Vector2(0, H)
	var hide := Color(0.72, 0.58, 0.4, a)
	var dark := Color(0.55, 0.42, 0.28, a)
	if s == 3:
		hide = hide.lerp(Color(0.92, 0.92, 0.9, a), 0.25)
	poly([top, p + Vector2(20, 2), p + Vector2(0, 9), p + Vector2(-20, 2)], hide)
	poly([top, p + Vector2(0, 9), p + Vector2(-20, 2)], dark)
	for q in [Vector2(-5, -3), Vector2(5, -3), Vector2(0, -6)]:
		draw_line(top, top + q * 1.6 + Vector2(0, -6), Color(0.35, 0.24, 0.14, a), 1.5)
	if b.done:
		poly([p + Vector2(-4, 6), p + Vector2(0, -12), p + Vector2(4, 6)], Color(0.18, 0.12, 0.08, a))
		var c1 := Color(0.75, 0.25, 0.15, a)
		draw_line(p + Vector2(8, -14), p + Vector2(14, -8), c1, 2.0)
		draw_line(p + Vector2(14, -14), p + Vector2(8, -8), c1, 2.0)
		draw_line(p + Vector2(-8, -20), p + Vector2(-13, -14), Color(0.95, 0.9, 0.8, a), 2.0)
		draw_line(p + Vector2(-13, -20), p + Vector2(-8, -14), Color(0.95, 0.9, 0.8, a), 2.0)
		draw_line(p + Vector2(-6, -28), p + Vector2(6, -28), c1, 1.5)
	else:
		bar(p + Vector2(0, -H - 10), prog)

func draw_menhir(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	if sprite_bld(b, p, prog, s, "menhir", 58):
		return
	var a := 0.35 + 0.65 * prog
	ellipse(p + Vector2(8, 2), 18, 6, SHADOW)
	var H := 50.0 * (0.25 + 0.75 * prog)
	var lit := Color(0.66, 0.65, 0.62, a)
	var sh := Color(0.48, 0.47, 0.45, a)
	poly([p + Vector2(-9, 2), p + Vector2(-8, -H * 0.7), p + Vector2(-3, -H), p + Vector2(4, -H * 0.95), p + Vector2(8, -H * 0.5), p + Vector2(9, 2)], lit)
	poly([p + Vector2(1, 3), p + Vector2(3, -H * 0.97), p + Vector2(8, -H * 0.5), p + Vector2(9, 2)], sh)
	if s == 3:
		poly([p + Vector2(-8, -H * 0.7), p + Vector2(-3, -H - 1), p + Vector2(4, -H * 0.96), p + Vector2(0, -H * 0.85)], Color(0.95, 0.96, 0.97, a))
	if b.done:
		var cv := Color(0.38, 0.37, 0.35, a)
		draw_arc(p + Vector2(-2, -H * 0.55), 4.0, 0, TAU * 0.85, 12, cv, 1.2)
		draw_arc(p + Vector2(-2, -H * 0.55), 7.0, 0.5, TAU * 0.8, 14, cv, 1.0)
		draw_line(p + Vector2(-5, -H * 0.3), p + Vector2(2, -H * 0.33), cv, 1.2)
		for q in [Vector2(-14, 3), Vector2(13, 4)]:
			poly([p + q + Vector2(-4, 0), p + q + Vector2(-2, -4), p + q + Vector2(3, -3), p + q + Vector2(4, 1)], sh)
	else:
		bar(p + Vector2(0, -H - 10), prog)

func draw_tower(b: Dictionary, p: Vector2, prog: float) -> void:
	ellipse(p + Vector2(6, 2), 24, 9, SHADOW)
	if not b.done:
		# önce iskelet, sona doğru tabliye ve çatı belirir
		spr("s_tower", p, 1.0, false, Color(1, 1, 1, _ins(prog)))
		if prog > 0.5:
			var fa := Color(1, 1, 1, (prog - 0.5) * 2.0)
			spr("b_tower", p, 1.0, false, fa)
			spr("b_tower_f", p, 1.0, false, fa)
		bar(p + Vector2(0, -92), prog)
		return
	spr("b_tower", p)
	for v in g.vil:
		if v.job != null and v.job.type == "watch" and v.job.b == b and v.job.ph == "work":
			spr("v_hunter", p + Vector2(0, -40), 0.7)
			break
	if int(b.ok) <= 0:
		kule_bos.append(p + Vector2(0, -92))
	spr("b_tower_f", p)   # ön korkuluk ve çatı nöbetçinin önünde

func draw_anit(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	ellipse(p + Vector2(6, 3), 40, 16, SHADOW)
	if b.done:
		spr("b_anit", p)
		return
	# üç aşama: seyrek halka, büyük dikmeler, bitmiş anıt
	var a := Color(1, 1, 1, _ins(prog))
	spr("b_anit_p1" if prog < 0.55 else "b_anit_p2", p, 1.0, false, a)
	bar(p + Vector2(0, -60), prog)

## pazar yeri: resim (b_market) yoksa iki tezgâh, çizgili tente, sepetler
func draw_market(b: Dictionary, p: Vector2, prog: float, s: int) -> void:
	sprite_bld(b, p, prog, s, "market", 44)

## kervan: iki yolcu, yük ve kabile renginde bayrak; resim (cv_walk0..3) varsa o
var _kerv_no := 0
## yoldaki kervan: önde asalı kılavuz, ortada yük atı (semerinde köyün flaması), arkada sırtı yüklü yardımcı;
## yolun yönünde dizilirler, köşede savrulmadan dönerler
func draw_caravan(c: Dictionary, p: Vector2) -> void:
	var go: bool = not c.path.is_empty()
	if not c.has("no"):
		_kerv_no += 1
		c.no = _kerv_no
	var v := Vector2(float(c.get("yx", 0.0)), float(c.get("yy", 0.0)))
	if go:
		var h: Vector2 = (Game.iso_v(c.path[0]) - p).normalized()
		v = h if v.length() < 0.1 else v.lerp(h, 0.06)
		c.yx = v.x
		c.yy = v.y
	if v.length() < 0.1:
		v = Vector2(1, 0)
	var dx := -1 if v.x < 0.0 else 1
	var u := Vector2(maxf(absf(v.x), 0.55) * dx, v.y * 0.8)      # dik yolda da üst üste binmesinler
	var on := p + u * 30.0
	var arka := p - u * 37.0
	var sira := [[on.y, 0], [p.y, 1], [arka.y, 2]]
	sira.sort_custom(func(a, b): return a[0] < b[0])
	for e in sira:
		if e[1] == 1:
			draw_pack(p, dx, go, _al, -4000 - int(c.no))
			banner(p + Vector2(3 * dx, -35), 10.0, 9.0, 5.0, Color(String(c.col)), -dx)
			var b := p + Vector2(23.2 * dx, -17.7)      # yular
			var el := on + Vector2(-2 * dx, -13)
			var ip := PackedVector2Array()
			for q in 9:
				var k := q / 8.0
				ip.append(b.lerp(el, k) + Vector2(0, 7.2 * k * (1.0 - k)))
			draw_polyline(ip, Color(0.42, 0.31, 0.18, _al), 0.45, true)
			continue
		var n: int = e[1]
		var r: Vector2 = on if n == 0 else arka
		ellipse(r + Vector2(1, 1), 8, 3, SHADOW)
		var P := Rig.pose(("elder" if n == 0 else "carryb") if go else "idle", rt + n * 0.4, fposmod(float(c.get("af", 0.0)) + n * 1.9, TAU) if go else -1.0, float(c.get("ks", 0.0)))
		if n == 0 and not go:
			P.merge(Rig.DAYAN, true)
		Rig.draw(self, atlas2, SP, _look("m" if n == 0 else "f", 4 + n + int(c.no) % 3), P, r, float(dx), 1.0, Color(1, 1, 1, _al), "staff" if n == 0 else "b_wood", float(P.tool), {"yon": yon_bul(v) if go else 0})

func _look(cl: String, n: int) -> String:
	var k: int = rig_looks.get(cl, 0)
	return ("p%s%02d" % [cl, n % k]) if k > 0 else "px_" + cl

## gezgin tüccarın tezgâhı: tente, sergi, tüccar, taburede yardımcısı, otlayan yük atı (a: kurulma/toplanma saydamlığı)
func draw_trader(p: Vector2, a := 1.0) -> void:
	var c := Color(1, 1, 1, a)
	ellipse(p + Vector2(3, 0), 30, 11, Color(SHADOW.r, SHADOW.g, SHADOW.b, SHADOW.a * a))
	draw_pack(p + Vector2(-24, -11), -1, false, a)
	spr("tc_tente", p, 1.0, false, c)
	# tüccar: arada bir elini kaldırıp malını gösterir
	var P := Rig.pose("idle", rt)
	var h := smoothstep(0.55, 0.8, sin(rt * 0.9))
	P.uan = lerpf(float(P.uan), 1.25 + 0.12 * sin(rt * 5.0), h)
	P.eln = lerpf(float(P.eln), 0.5, h)
	P.hd = lerpf(float(P.hd), 0.1, h)
	Rig.draw(self, atlas2, SP, _look("m", 7), P, p + Vector2(3, -1), -1.0, 1.0, c, "", 1.4)
	spr("tc_sergi", p + Vector2(-10, 6), 1.0, false, c)
	var q := p + Vector2(29, 9)
	var S := Rig.pose("sit", rt * 0.45)
	spr("tabure", q + Vector2(0.6, 0), 1.0, false, c)
	Rig.draw(self, atlas2, SP, _look("f", 5), S, q, -1.0, 1.0, c, "", 1.4)
	if a > 0.6:
		banner(p + Vector2(-14.6, -44), 11.0, 12.0, 7.0, Color("e0b23a"), -1.0)

## heybeli yük atı
func draw_pack(p: Vector2, dx: int, go: bool, a := 1.0, kim := -3000) -> void:
	var c := Color(1, 1, 1, a)
	ellipse(p + Vector2(0, 1), 20, 5.5, Color(SHADOW.r, SHADOW.g, SHADOW.b, SHADOW.a * a))
	if go:   # sırt yürürken hafifçe inip kalkar, semer onunla gider
		var ad := yol_say(kim, p, 32.8 * 0.9) / 0.9
		spr(Cizim.kare("horse_walk", ad), p, 0.9, dx < 0, c)
		spr("tc_semer", p + Vector2(0.2 * dx, -28.2 + 0.32 * cos(2.0 * TAU * (ad / 32.8 - 0.06))), 0.9, dx < 0, c)
	else:
		spr("horse_graze", p, 0.9, dx < 0, c)
		spr("tc_semer", p + Vector2(-0.9 * dx, -27.0), 0.9, dx < 0, c)

## yoldaki kafile: 0 öncü (asalı), 1 yük atı, 2 sırtı yüklü yardımcı; öncünün izinden yürürler
const TRW_BACK := [0.0, 1.05, 2.0]
func draw_trw(n: int, p: Vector2) -> void:
	var w: Dictionary = g.trw
	var go: bool = not w.path.is_empty()
	var a := clampf(w.d - TRW_BACK[n] + 0.4, 0.0, 1.0)
	if w.out:
		a = minf(a, clampf(w.path.size() / 2.0 - 0.2, 0.0, 1.0)) * (1.0 - clampf(w.k, 0.0, 1.0))
	elif not go:
		a = 1.0 - clampf(w.k, 0.0, 1.0)
	if a <= 0.01:
		return
	var dx := -1 if w.face < 0 else 1
	var v: Vector2 = Game.iso_v(g.trw_at(TRW_BACK[n] - 0.5)) - Game.iso_v(g.trw_at(TRW_BACK[n] + 0.1))
	if n > 0 and absf(v.x) > 0.5:
		dx = -1 if v.x < 0 else 1
	if n == 1:
		draw_pack(p, dx, go, a)
		var h: Vector2 = Game.iso_v(g.trw_at(0.0)) + Vector2(-2 * dx, -13)
		var b := p + Vector2(23.2 * dx, -17.7)
		var pts := PackedVector2Array()
		for q in 9:
			var u := q / 8.0
			pts.append(b.lerp(h, u) + Vector2(0, 4.0 * 1.8 * u * (1.0 - u)))
		draw_polyline(pts, Color(0.42, 0.31, 0.18, a), 0.45, true)
		return
	ellipse(p + Vector2(1, 1), 8, 3, Color(SHADOW.r, SHADOW.g, SHADOW.b, SHADOW.a * a))
	var P := Rig.pose(("elder" if n == 0 else "carryb") if go else "idle", rt + n * 0.4, fposmod(float(w.get("af", 0.0)) + n * 1.9, TAU) if go else -1.0, float(w.get("ks", 0.0)))
	if n == 0 and not go:
		P.merge(Rig.DAYAN, true)
	Rig.draw(self, atlas2, SP, _look("m" if n == 0 else "f", 7 if n == 0 else 5), P, p, float(dx), 1.0, Color(1, 1, 1, a), "staff" if n == 0 else "b_wood", float(P.tool), {"yon": yon_bul(v) if go else 0})


# ---------------- kıyı süsleri, sıçrayan balık, kuşlar, kıvılcım ----------------
# deco: kare başına 1 bayt; alt 2 bit tür (1 kamış, 2 kıyı taşı, 3 nilüfer), sonraki 2 bit suya/karaya yön
var deco := PackedByteArray()
var deco_key := ""
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

func _deco_check() -> void:
	var key := "%d/%d/%d/%s" % [g.seed, Game.N, g.gv, g.mtype]
	if key == deco_key and deco.size() == Game.N * Game.N:
		return
	deco_key = key
	var N := Game.N
	deco = PackedByteArray()
	deco.resize(N * N)
	for j in range(1, N - 1):
		for i in range(1, N - 1):
			var t: Dictionary = g.T(i, j)
			var h: int = absi((i * 92837111) ^ (j * 689287499) ^ 0x2f6b)
			var water: bool = t.t == "w"
			var dir := -1
			var nb := 0
			for d in 4:
				var o: Dictionary = g.T(i + DIRS4[d].x, j + DIRS4[d].y)
				if (o.t == "w") != water:
					nb += 1
					if dir < 0 or h % (nb + 1) == 0:
						dir = d
			if dir < 0:
				# açık suyun ortasında yer yer ördek/kaz sürüsü
				if water and h % 11 == 0:
					deco[j * N + i] = 16
				continue
			if water:
				# nilüfer: durgun suda (göl/gölet), kıyıya yakın
				if not t.get("rv", false) and h % 4 == 0:
					deco[j * N + i] = 3 | (dir << 2)
			elif not t.get("hl", false) and not t.get("fd", false):
				if h % 7 < 4:
					deco[j * N + i] = 1 | (dir << 2)
				elif h % 7 == 5:
					deco[j * N + i] = 2 | (dir << 2)

func _toward(d: int, k: float) -> Vector2:
	var v: Vector2i = DIRS4[d]
	return Vector2((v.x - v.y) * 32, (v.x + v.y) * 16) * k

const REED_C := [Color(0.33, 0.50, 0.18), Color(0.30, 0.47, 0.15), Color(0.62, 0.52, 0.24), Color(0.72, 0.64, 0.46)]
const REED_C2 := [Color(0.48, 0.64, 0.26), Color(0.46, 0.62, 0.22), Color(0.74, 0.62, 0.30), Color(0.84, 0.78, 0.62)]

func _oval_tris(pts: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, c: Vector2, rx: float, ry: float, col: Color, n := 8) -> void:
	var b := pts.size()
	pts.append(c)
	cols.append(col)
	for k in n:
		var a := TAU * k / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		cols.append(col)
	for k in n:
		idx.append_array([b, b + 1 + k, b + 1 + (k + 1) % n])

## suda yüzen ördek ve kaz sürüleri (kışın göçerler); resim yoksa kodla, tek üçgen dizisiyle
func draw_fowl(fq: Array) -> void:
	if fq.is_empty():
		return
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var ip := PackedVector2Array()   # su izleri: uçları sönen ince mercekler
	var ic := PackedColorArray()
	var ii := PackedInt32Array()
	for e in fq:
		var sd: int = e[1]
		var goose: bool = sd % 3 == 0
		var n := 3 + sd % 3
		var c: Vector2 = e[0] + Vector2(sin(rt * 0.05 + sd) * 10.0, cos(rt * 0.04 + sd * 0.7) * 5.0)
		var name := "goose_swim" if goose else "duck_swim"
		var su := []   # arkadaki önce çizilsin
		for k in n:
			var ph := rt * 0.09 + sd * 0.37 + k * 1.9
			su.append([c + Vector2(cos(k * 2.4 + sd) * 15.5 + sin(ph) * 3.0, sin(k * 2.4 + sd) * 7.5 + cos(ph * 0.8) * 1.5), k, sin(ph * 0.5 + k) < 0.0])
		su.sort_custom(func(q, w): return q[0].y < w[0].y)
		for q in su:
			var b: Vector2 = q[0]
			var k: int = q[1]
			var fl: bool = q[2]
			b.y += sin(rt * 1.7 + k) * 0.4
			var ds := 1.0 if fl else -1.0   # kuyruk tarafı: iz arkada uzar
			for z in [[1.0 * ds, 1.3, 6.4, 0.75, 0.42], [2.6 * ds, 3.0, 4.6, 0.55, 0.24]]:
				var o := ip.size()
				var m := b + Vector2(z[0], z[1])
				ip.append_array([m - Vector2(z[2], 0), m - Vector2(0, z[3]), m + Vector2(z[2], 0), m + Vector2(0, z[3])])
				var ak := Color(0.88, 0.95, 1.0, z[4])
				ic.append_array([Color(ak, 0.0), ak, Color(ak, 0.0), ak])
				ii.append_array([o, o + 1, o + 3, o + 1, o + 2, o + 3])
			if SP.has(name + "0"):
				spr(name + str(int(rt * 0.8 + k) % 2), b, 1.0, fl)
				continue
			var dx := -1.0 if fl else 1.0
			var body := Color(0.93, 0.92, 0.88) if goose else (Color(0.45, 0.36, 0.26) if k % 2 == 0 else Color(0.55, 0.47, 0.36))
			var head := Color(0.18, 0.17, 0.16) if goose else (Color(0.16, 0.38, 0.22) if k % 2 == 0 else Color(0.5, 0.42, 0.32))
			var sz := 1.25 if goose else 1.0
			_oval_tris(pts, cols, idx, b + Vector2(0, -1.2) * sz, 4.2 * sz, 2.0 * sz, body, 7)
			_oval_tris(pts, cols, idx, b + Vector2(dx * 3.4, -3.6) * sz, 1.4 * sz, 1.3 * sz, head, 6)
			_oval_tris(pts, cols, idx, b + Vector2(dx * 4.8, -3.4) * sz, 0.9 * sz, 0.5 * sz, Color(0.9, 0.6, 0.15), 4)
	if not ii.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ii, ip, ic)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)

func draw_deco(dq: Array, s: int) -> void:
	if dq.is_empty():
		return
	var spr_ok := SP.has("dc_reed0")
	var stem := PackedVector2Array()
	var stem2 := PackedVector2Array()
	var heads := PackedVector2Array()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for e in dq:
		var kind: int = e[0] & 3
		var d: int = (e[0] >> 2) & 3
		var h: int = e[2]
		var p: Vector2 = e[1]
		match kind:
			1:
				var b := p + _toward(d, 0.4) + Vector2(float(h % 9) - 4.0, 0)
				if spr_ok:
					spr(("dc_kamis%d" if s == 3 else "dc_reed%d") % (h % 3), b, 1.0, h % 2 == 0)
					continue
				var sw := sin(rt * 1.6 + h * 0.37) * 1.6
				for k in 9 + h % 4:
					var x := float((h * (k + 3)) % 19) - 9.0
					var ht := 12.0 + float((h + k * 7) % 12)
					var tip := b + Vector2(x * 1.25 + sw * (ht / 20.0), -ht)
					var base := b + Vector2(x, float(k % 3))
					(stem if k % 2 == 0 else stem2).append_array([base, tip])
					if k % 3 == 1 and s < 3:
						heads.append_array([tip + Vector2(0, 7), tip + Vector2(0, 2)])
			2:
				var b := p + _toward(d, 0.28) + Vector2(float(h % 11) - 5.0, float(h % 5) - 2.0)
				if SP.has("dc_stone0"):
					spr("dc_stone%d" % (h % 2), b, 1.0, h % 2 == 0, Color(0.92, 0.95, 1.0) if s == 3 else Color.WHITE)
					continue
				var big := 3.5 + float(h % 4)
				_oval_tris(pts, cols, idx, b + Vector2(1.5, 1.2), big + 1.0, big * 0.5 + 0.5, Color(0.1, 0.12, 0.08, 0.3))
				_oval_tris(pts, cols, idx, b, big, big * 0.62, Color(0.52, 0.51, 0.47) if s < 3 else Color(0.8, 0.82, 0.85))
				_oval_tris(pts, cols, idx, b + Vector2(-big * 0.3, -big * 0.25), big * 0.5, big * 0.28, Color(0.68, 0.67, 0.62) if s < 3 else Color(0.95, 0.96, 0.98))
				if h % 3 == 0:
					var b2 := b + Vector2(big + 2.5, 1.5)
					_oval_tris(pts, cols, idx, b2, big * 0.55, big * 0.35, Color(0.47, 0.46, 0.43) if s < 3 else Color(0.82, 0.84, 0.87))
			3:
				if s == 3:
					continue
				var b := p + _toward(d, 0.18) + Vector2(float(h % 13) - 6.0, float(h % 7) - 3.0)
				if SP.has("dc_lily0"):
					spr("dc_lily%d" % (h % 2), b, 1.0, h % 2 == 0, Color(0.9, 0.75, 0.5) if s == 2 else Color.WHITE)
					continue
				var bob := sin(rt * 0.9 + h) * 0.6
				var gc: Color = [Color(0.27, 0.52, 0.22), Color(0.25, 0.50, 0.20), Color(0.52, 0.48, 0.22)][s]
				for k in 2 + h % 2:
					var q := b + Vector2(float((h * (k + 2)) % 15) - 7.0, float((h + k * 5) % 7) - 3.0 + bob)
					var r := 3.2 + float((h + k) % 3)
					_oval_tris(pts, cols, idx, q, r, r * 0.5, gc.darkened(0.25))
					_oval_tris(pts, cols, idx, q + Vector2(-0.4, -0.5), r * 0.86, r * 0.42, gc)
					if k == 0 and s < 2 and h % 3 == 0:
						_oval_tris(pts, cols, idx, q + Vector2(0.5, -1.6), 1.7, 1.2, Color(0.98, 0.78, 0.86) if h % 2 == 0 else Color(0.98, 0.97, 0.92), 6)
	if not stem.is_empty():
		draw_multiline(stem, REED_C[s], 1.8)
	if not stem2.is_empty():
		draw_multiline(stem2, REED_C2[s], 1.5)
	if not heads.is_empty():
		draw_multiline(heads, Color(0.40, 0.26, 0.14), 3.2)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols)

## su yüzünde yayılan ince halka
func _halka(p: Vector2, r: float, a: float) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0, 0.45))
	draw_arc(Vector2.ZERO, r, 0.0, TAU, 26, Color(0.88, 0.96, 1.0, a), 1.0, true)
	draw_set_transform_matrix(Transform2D.IDENTITY)

# uçan kaz, sıçrayan balık, kaval (tools/blender/kus.py): ad -> [x, y, en, boy, tutma x, tutma y, piksel/birim]
const KUS_T := preload("res://assets/kus.png")
static var KUS: Dictionary = {}
func _kus(ad: String, p: Vector2, r: float, k: float, f: float, col: Color) -> void:
	kus_ciz(self, ad, p, r, k, f, col)

static func kus_ciz(ci: CanvasItem, ad: String, p: Vector2, r: float, k: float, f: float, col: Color) -> void:
	if KUS.is_empty():
		KUS = JSON.parse_string(FileAccess.get_file_as_string("res://assets/kus.json"))
	var q: Array = KUS[ad]
	var o: float = k / float(q[6])
	ci.draw_set_transform(p, r, Vector2(o * f, o))
	ci.draw_texture_rect_region(KUS_T, Rect2(-q[4], -q[5], q[2], q[3]), Rect2(q[0], q[1], q[2], q[3]), col)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)

## ağızdaki kaval: top = Rig.draw'ın döndürdüğü tepe (köyde ve hikâye resimlerinde aynı yer)
static func kaval_ciz(ci: CanvasItem, top: Vector2, f: float, k: float, col: Color) -> void:
	kus_ciz(ci, "kaval", top + Vector2(1.7 * f, 5.9) * k, atan2(5.0, 7.6) * f, 0.86 * k, f, col)

## sıçrayan balıklar: ara sıra görünen su karesinden balık sıçrar, halka yayılır
var fishfx: Array = []
var _fx_last := 0.0

func _fish_fx(i0: int, i1: int, j0: int, j1: int, s: int) -> void:
	var dt := rt - _fx_last
	_fx_last = rt
	if s != 3 and fishfx.size() < 3 and randf() < dt * 0.35:
		for tr in 8:
			var i := randi_range(i0, i1)
			var j := randi_range(j0, j1)
			if g.inb(i, j) and g.T(i, j).t == "w" and g.wd[j * Game.N + i] >= 2:
				fishfx.append({"p": Game.iso(i + randf(), j + randf()), "t0": rt, "dx": 10.0 if randf() < 0.5 else -10.0})
				break
	var keep: Array = []
	for f in fishfx:
		var u: float = (rt - f.t0) / 0.8
		var p: Vector2 = f.p
		if u < 1.0:
			var x: float = f.dx * u
			var y := -sin(PI * u) * 11.0
			var yon := signf(f.dx)
			_kus("balik", p + Vector2(x, y), atan2(-cos(PI * u) * 11.0 * PI, absf(f.dx)) * yon, 0.8, yon, Color.WHITE)
		# halkalar: sıçrayışta ve düşüşte
		for e in [[0.0, Vector2.ZERO], [1.0, Vector2(f.dx, 0)]]:
			var v: float = (rt - f.t0 - e[0] * 0.8) / 1.2
			if v > 0.0 and v < 1.0:
				_halka(p + e[1], 3.0 + v * 10.0, 0.5 * (1.0 - v))
				if v > 0.22:
					_halka(p + e[1], 1.0 + v * 6.0, 0.32 * (1.0 - v))
		if rt - f.t0 < 2.1:
			keep.append(f)
	fishfx = keep

## kuş sürüleri: gündüz ara sıra ekranın bir ucundan öbürüne V düzeninde geçer
var birds = null
var bird_next := 6.0

# ---------------- canlılık: kelebek, yaprak, geri bildirim ----------------
var amb := []
var amb_kind := ""
var amb_rt := 0.0
const BF_COL := [Color(0.98, 0.96, 0.9), Color(1.0, 0.85, 0.3), Color(0.95, 0.55, 0.2), Color(0.7, 0.8, 1.0)]

func _tile_of(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x / 32.0 + p.y / 16.0) * 0.5), floori((p.y / 16.0 - p.x / 32.0) * 0.5))

## mevsimlik canlılar: baharda/yazın gündüz kelebek, sonbaharda ağaçlardan düşen yaprak (yalnız görsel)
func draw_ambient(vr: Rect2) -> void:
	var dt := clampf(rt - amb_rt, 0.0, 0.1)
	amb_rt = rt
	var s: int = g.vis_season()
	var kind := ""
	if not lod and g.wk() != "rain" and g.wk() != "harsh" and not g.is_night():
		kind = "bf" if s <= 1 else ("leaf" if s == 2 else "")
	if kind != amb_kind:
		amb_kind = kind
		amb.clear()
	if kind == "":
		return
	var want := 9 if kind == "bf" else 14
	var tries := 4
	while amb.size() < want and tries > 0:
		tries -= 1
		var p := Vector2(randf_range(vr.position.x, vr.end.x), randf_range(vr.position.y, vr.end.y))
		var t := _tile_of(p)
		if not g.inb(t.x, t.y) or g.T(t.x, t.y).t == "w":
			continue
		if kind == "bf":
			amb.append({"p": p, "a": randf() * TAU, "life": randf_range(6.0, 12.0), "c": BF_COL[randi() % BF_COL.size()], "ph": randf() * 10.0, "z": randf_range(10.0, 22.0)})
		else:
			var o = g.res_at[t.y * Game.N + t.x]
			if o == null or o.k != "tree" or o.amt <= 0:
				continue
			var tp := Game.iso(t.x + 0.5, t.y + 0.5) + Vector2(randf_range(-12, 12), -randf_range(34, 52))
			amb.append({"p": tp, "y0": tp.y, "life": randf_range(2.5, 4.0), "ph": randf() * 10.0, "c": [Color(0.9, 0.55, 0.15), Color(0.8, 0.3, 0.12), Color(0.95, 0.75, 0.25)][randi() % 3]})
	for e in amb.duplicate():
		e.life -= dt
		if e.life <= 0 or not vr.grow(60).has_point(e.p):
			amb.erase(e)
			continue
		var fade := clampf(e.life, 0.0, 1.0)
		if kind == "bf":
			e.a += sin(rt * 1.3 + e.ph) * dt * 2.2
			e.p += Vector2(cos(e.a), sin(e.a) * 0.5) * 24.0 * dt
			var b: Vector2 = e.p + Vector2(0, -e.z - sin(rt * 3.0 + e.ph) * 3.0)
			ellipse(e.p, 3.0, 1.2, Color(0.04, 0.07, 0.02, 0.18 * fade))
			var fl := absf(sin(rt * 14.0 + e.ph))
			var c: Color = e.c
			c.a = fade
			var yo := Vector2(cos(e.a), sin(e.a) * 0.5)   # uçtuğu yöne eğik, kanat çırptıkça daralır
			draw_set_transform(b, clampf(yo.x, -0.8, 0.8) * 0.7, Vector2(0.34 + 0.66 * fl, 0.86) * 0.50)
			spr("kelebek_b", Vector2.ZERO, 1.0, false, c)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			e.p += Vector2(sin(rt * 2.2 + e.ph) * 14.0, 16.0) * dt
			var r: float = rt * 3.0 + e.ph
			var c2: Color = e.c
			c2.a = fade
			var lz: Array = SP["yaprak"]
			draw_set_transform(e.p, r, Vector2(1.0, 0.35 + 0.65 * absf(sin(r * 1.7))))
			draw_texture_rect_region(Cizim.SAYFA.yaprak, Rect2(-3.2, -1.8, 6.4, 3.6), Rect2(lz[0], lz[1], lz[2], lz[3]), c2)
			draw_set_transform_matrix(Transform2D.IDENTITY)

const POPI := {"fi": "ik_fi", "et": "ik_et", "ke": "ik_ke", "hd": "ik_hd", "b": "ik_b", "fl": "ik_fl", "cu": "ik_cu", "tz": "ik_tz", "km": "ik_km", "bk": "ik_bk", "tn": "ik_tn", "ok": "ik_okd", "sm": "ik_sm", "w": "ic_wood", "s": "ic_stone", "f": "ic_berry", "h": "ik_h", "li": "ik_lif", "yk": "ik_yak", "ot": "ik_ot", "ta": "ik_ta", "un": "ik_un", "ek": "ik_ekmek"}

## yeni "+N" yanındaki başka bir "+N"nin üstüne binmesin: boş yer bulana kadar yukarı kayar
func _pop_yer(e: Dictionary) -> float:
	var p := Game.iso(e.x, e.y)
	var yk := 0.0
	for tur in 5:
		var dolu := false
		for o in g.fx:
			if o.k != "pop" or not o.has("yk") or is_same(o, e):
				continue
			var q := Game.iso(o.x, o.y)
			var fark: float = (p.y - yk) - (q.y - float(o.yk) - (rt - float(o.t)) * 20.0)
			if absf(p.x - q.x) < 38.0 and absf(fark) < 15.0:
				yk += fark + 15.5
				dolu = true
		if not dolu:
			break
	return yk

## geri bildirim: depoya bırakılan malın üstünde "+N", biten binada toz halkası ve parıltı
func draw_fx() -> void:
	if g.fx.is_empty() or temiz:
		return
	var font := ThemeDB.fallback_font
	for e in g.fx.duplicate():
		if e.t < 0.0:
			e.t = rt
		var age: float = rt - e.t
		if e.k == "pop":
			if age > 1.3:
				g.fx.erase(e)
				continue
			if not e.has("yk"):
				e.yk = _pop_yer(e)
			if lod:
				continue
			var a := clampf(1.3 - age, 0.0, 1.0) * clampf(age * 6.0, 0.0, 1.0)
			var p := Game.iso(e.x, e.y) + Vector2(0, -36.0 - e.yk - age * 20.0)
			var txt := "+%d" % e.n
			var col := Color(0.55, 0.8, 1.0, a) if e.r == "wa" else Color(1.0, 0.93, 0.75, a)
			var ic: String = POPI.get(e.r, "")
			var x0 := p.x - 8.0
			if ic != "" and SP.has(ic):
				spr(ic, Vector2(p.x - 12.0, p.y + 7.0), 0.75, false, Color(1, 1, 1, a))
				x0 = p.x - 2.0
			draw_string_outline(font, Vector2(x0, p.y + 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 3, Color(0.1, 0.06, 0.02, 0.7 * a))
			draw_string(font, Vector2(x0, p.y + 4.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		elif e.k == "sevinc":
			if age > 1.6:
				g.fx.erase(e)
				continue
			var su := age / 1.6
			var sm := Game.iso(e.x, e.y) - Vector2(0, 44.0 + 22.0 * su)
			spr("ic_happy", sm + Vector2(0, 8), 0.95 + 0.25 * sin(PI * minf(1.0, su * 2.0)), false, Color(1, 1, 1, clampf((1.0 - su) * 2.0, 0.0, 1.0)))
		elif e.k == "built":
			if age > 1.2:
				g.fx.erase(e)
				continue
			var c := Game.iso(e.x, e.y)
			var k := age / 1.2
			var r: float = 18.0 + k * 46.0
			var pts := PackedVector2Array()
			for q in 25:
				var an := TAU * q / 24.0
				pts.append(c + Vector2(cos(an) * r, sin(an) * r * 0.5))
			draw_polyline(pts, Color(0.88, 0.78, 0.6, 0.55 * (1.0 - k)), 3.0 * (1.0 - k) + 1.0)
			for q in 8:   # sivri uçlu küçük parıltılar
				var an2 := TAU * q / 8.0 + 0.4
				var sp := c + Vector2(cos(an2) * r * 0.6, sin(an2) * r * 0.3 - 20.0 - k * 30.0 - (q % 3) * 8.0)
				var sz := (4.0 + q % 3) * sin(PI * clampf(k * 1.15 + 0.12, 0.0, 1.0))
				if sz < 0.6:
					continue
				var y4 := PackedVector2Array()
				for z in 8:
					y4.append(sp + Vector2.from_angle(z * PI / 4.0) * (sz if z % 2 == 0 else sz * 0.24))
				draw_circle(sp, sz * 0.8, Color(1.0, 0.75, 0.3, 0.16 * (1.0 - k)), true, -1.0, true)
				draw_colored_polygon(y4, Color(1.0, 0.93, 0.68, 1.0 - k * 0.8))

## göçen yaban kazları: sekiz yönden birine, V düzeninde. Batı yönleri doğunun aynası.
const KUS_YON := [[0, 1], [1, 1], [2, 1], [1, -1], [0, -1], [3, -1], [4, 1], [3, 1]]   # 45°lik adım -> [resim, ayna]
func draw_birds(vr: Rect2) -> void:
	if birds == null:
		if rt > bird_next and not g.is_night():
			var yon := randi() % 8
			var ang := yon * PI / 4.0
			var dir := Vector2(cos(ang), -sin(ang) * 0.5)   # yerdeki yön, eğik bakışta
			var rad := vr.size.length() * 0.55
			birds = {"p": vr.get_center() - dir.normalized() * rad + Vector2(-dir.y, dir.x).normalized() * randf_range(-0.3, 0.3) * rad, "v": dir * randf_range(62.0, 78.0), "y": yon, "a": ang, "n": randi_range(3, 7), "t": 0.0}
			birds.life = rad * 2.0 / birds.v.length()
		return
	var dt: float = rt - birds.get("rt", rt)
	birds.rt = rt
	birds.p += birds.v * dt
	birds.t += dt
	if birds.t > birds.life + 4.0:
		birds = null
		bird_next = rt + randf_range(25.0, 50.0)
		return
	var ry: Array = KUS_YON[birds.y]
	for gol in [true, false]:   # önce yerdeki gölgeler, sonra kuşlar
		for k in birds.n:
			var row: int = (k + 1) / 2
			var yan: float = row * 15.0 * (1.0 if k % 2 == 1 else -1.0) + sin(rt * 0.7 + k * 2.1) * 1.2
			var geri: float = row * 13.0 + sin(rt * 0.5 + k * 1.7) * 1.5
			var off := Vector2(-cos(birds.a) * geri - sin(birds.a) * yan, (sin(birds.a) * geri - cos(birds.a) * yan) * 0.5)
			var vur: float = rt * 2.3 + k * 0.31
			if fposmod(rt * 0.21 + k * 0.17, 1.0) > 0.8:
				vur = 0.27   # arada kanadını açıp süzülür
			var ad := "kz_%d_%d" % [ry[0], int(fposmod(vur, 1.0) * 8.0)]
			if gol:
				_kus(ad, birds.p + off + Vector2(18, 70), 0.0, 0.72, ry[1], Color(0.05, 0.08, 0.03, 0.16))
			else:
				_kus(ad, birds.p + off + Vector2(0, sin(rt * 1.3 + k) * 1.2), 0.0, 0.72, ry[1], Color.WHITE)

## ocaktan yükselen kıvılcımlar
func sparks(p: Vector2, seed: float) -> void:
	for k in 8:
		var ph := rt * 0.6 + k * 0.125 + seed * 0.1
		var u := ph - floorf(ph)
		var n := floorf(ph) * 3.7 + k * 12.9 + seed
		var x := sin(n) * (3.0 + 11.0 * u) + sin(rt * 3.0 + k) * 3.0 * u
		var q := p + Vector2(x, -12.0 - u * 44.0)
		var r := 0.75 - 0.3 * u
		oval(q, r * 1.7, r * 2.0, Color(1.0, 0.5 - u * 0.2, 0.12, (1.0 - u) * 0.3), 8)   # parıltısı
		oval(q, r * 0.7, r, Color(1.0, 0.86 - u * 0.4, 0.45 - u * 0.25, (1.0 - u) * 0.95), 6)
