extends Node2D
## Zemin: yumuşak kenarlı karolar, 16×16 karelik parçalar hâlinde.
## Godot ekran dışındaki parçaları çizmez; parçalar yalnızca mevsim değişince yeniden çizilir.
## Her katman (çimen, toprak, kum, su...) ayrı z sırasında, böylece parça sınırlarında dikiş olmaz.

const C := 16
const PASSES := 4  # 0 çimen, 1 toprak, 2 kum, 3 su alanı (gölgelendiriciyle tek katmanda çizilir)

var g: Game
var season := -1
var wday := -1
var tex := {}
var blob: Texture2D
var field: Texture2D
var chunks: Array = []
var wgroup: CanvasGroup
var wmat: ShaderMaterial

class Chunk extends Node2D:
	var gr  # sahip zemin düğümü
	var ci := 0
	var cj := 0
	var pass_i := 0
	func _draw() -> void:
		gr.draw_chunk(self, ci, cj, pass_i)

func _ready() -> void:
	Cizim.yukle()
	for k in ["g", "d", "s", "w"]:
		for q in 4:
			tex[k + str(q)] = load("res://assets/ground/%s%d.png" % [k, q])
	blob = load("res://assets/ground/blob.png")
	field = load("res://assets/ground/field.png")
	# su: lekeler toplanarak çizilir, gölgelendirici eşikten geçirip yuvarlak kıyı, akış ve köpük çizer
	wgroup = CanvasGroup.new()
	wgroup.z_index = 3 - 10
	wgroup.fit_margin = 0.0
	wgroup.clear_margin = 0.0
	wmat = ShaderMaterial.new()
	wmat.shader = load("res://scripts/water.gdshader")
	wgroup.material = wmat
	add_child(wgroup)
	var addm := CanvasItemMaterial.new()
	addm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for q in 4:
		if ResourceLoader.exists("res://assets/ground/h%d.png" % q):
			tex["h" + str(q)] = load("res://assets/ground/h%d.png" % q)
	# ayrıntı dokusu: 0. geçiş çimen/kar, 1. geçiş toprak
	var dt := load("res://assets/ground/detay.png")
	for p in 2:
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/ground.gdshader")
		m.set_shader_parameter("detay", dt)
		m.set_shader_parameter("kanal", Vector3(1, 0, 0) if p == 0 else Vector3(0, 1, 0))
		gmat.append(m)
	var n := ceili(Game.NMAX / float(C))
	for p in PASSES:
		for cj in n:
			for ci in n:
				var c := Chunk.new()
				c.gr = self
				c.ci = ci
				c.cj = cj
				c.pass_i = p
				if p == 3:
					c.material = addm
					wgroup.add_child(c)
				else:
					c.z_index = p - 10
					if p < 2:
						c.material = gmat[p]
					add_child(c)
				chunks.append(c)

var mixq := 0
var _selq := -1      # taşkının çizilen boyu (0..10)
var _selv := -1
var gmat: Array[ShaderMaterial] = []

func _mixq() -> int:
	return 0 if g.snow >= 0.999 else ceili(g.snow * 4.0)

func _gkey() -> int:
	return (3 if g.snow >= 0.999 else (2 if g.season() == 3 else g.season())) * 10 + _mixq()

func refresh() -> void:
	season = -1

func _process(_dt: float) -> void:
	if g and not g.tiles.is_empty() and _gkey() != season * 10 + mixq:
		mixq = _mixq()
		season = 3 if g.snow >= 0.999 else (2 if g.season() == 3 else g.season())
		wday = g.day
		_water_look()
		var sk := season == 3
		gmat[0].set_shader_parameter("guc", 0.55 if sk else 1.0)
		gmat[1].set_shader_parameter("guc", 0.75)
		gmat[0].set_shader_parameter("kanal", Vector3(0, 0, 1) if sk else Vector3(1, 0, 0))
		gmat[0].set_shader_parameter("kazanc", [Vector3(1.12, 1.2, 1.1), Vector3(1.16, 1.16, 1.2), Vector3(1.1, 1.1, 1.05), Vector3(1.28, 1.3, 1.34)][season])
		gmat[1].set_shader_parameter("kazanc", Vector3(1.3, 1.32, 1.38) if sk else Vector3(1.12, 1.08, 1.04))
		for c in chunks:
			c.queue_redraw()
	if g and not g.tiles.is_empty():
		var sq := roundi(Game.Sel.seviye(g) * 10.0)
		if sq != _selq or g.sel_ver != _selv:
			_selq = sq
			_selv = g.sel_ver
			_sel_ciz()
	if g and not g.tiles.is_empty() and season >= 0 and g.day != wday:
		wday = g.day
		for c in chunks:
			if c.pass_i == 1 or c.pass_i == 2:
				c.queue_redraw()

## yalnız taşkının değdiği parçalar yeniden çizilir
var _selp := {}
func _sel_ciz() -> void:
	var y := {}
	for q in g.sel_k:
		y[Vector2i((q % Game.N) / C, (q / Game.N) / C)] = true
	for c in chunks:
		if c.pass_i in [1, 3] and (y.has(Vector2i(c.ci, c.cj)) or _selp.has(Vector2i(c.ci, c.cj))):
			c.queue_redraw()
	_selp = y

## mevsime göre su renkleri ve akarsu yönü
func _water_look() -> void:
	var s := season
	wmat.set_shader_parameter("ice", 1.0 if s == 3 else 0.0)
	wmat.set_shader_parameter("c_shallow", [Vector3(0.25, 0.51, 0.57), Vector3(0.24, 0.50, 0.56), Vector3(0.27, 0.46, 0.50), Vector3(0.7, 0.8, 0.85)][s])
	wmat.set_shader_parameter("c_deep", [Vector3(0.07, 0.23, 0.35), Vector3(0.06, 0.22, 0.35), Vector3(0.09, 0.21, 0.29), Vector3(0.5, 0.6, 0.7)][s])
	wmat.set_shader_parameter("c_shore", [Vector3(0.40, 0.60, 0.57), Vector3(0.42, 0.62, 0.57), Vector3(0.42, 0.56, 0.53), Vector3(0.8, 0.86, 0.9)][s])
	wmat.set_shader_parameter("flow", g.rflow)
	wmat.set_shader_parameter("c_sand", [Vector3(0.74, 0.66, 0.50), Vector3(0.76, 0.67, 0.49), Vector3(0.70, 0.62, 0.48), Vector3(0.88, 0.9, 0.93)][s])

## çimen öbekleri, kır çiçekleri ve geniş renk lekeleri: parça başına renk başına tek çizim komutu
const PATCH_C := [[Color(0.16, 0.26, 0.06, 0.13), Color(0.72, 0.76, 0.36, 0.09)], [Color(0.15, 0.24, 0.05, 0.13), Color(0.74, 0.70, 0.32, 0.10)], [Color(0.30, 0.24, 0.08, 0.12), Color(0.80, 0.68, 0.40, 0.10)]]

func _tufts(ci: CanvasItem, bi: int, bj: int) -> void:
	var s := season
	if s != 3 and mixq > 1:
		return
	var N := Game.N
	_kat = {}
	for j in range(bj * C, mini(N, bj * C + C)):
		for i in range(bi * C, mini(N, bi * C + C)):
			var t := g.T(i, j)
			if t.t != "g" or t.get("hl", false):
				continue
			var h: int = absi((i * 73856093) ^ (j * 19349663) ^ 0x5bd1e995)
			var c := Vector2((i - j) * 32, (i + j + 1) * 16)
			_dokuntu(i, j, h, c, s)
			if s == 3:
				continue
			# geniş, yumuşak koyu / açık lekeler: çayır tek düze görünmesin
			if h % 3 == 0:
				_put(ci, blob, c + Vector2(float(h % 23) - 11.0, float((h >> 5) % 11) - 5.0), 1.6 + float((h >> 3) % 5) * 0.25, h % 2 == 0, PATCH_C[s][(h >> 7) % 2])
			if g.wear[j * N + i] > 15:
				continue
			# karede 0–2 ot öbeği
			for k in (h % 7) / 3:
				var q := h >> (4 + k * 6)
				_quad("ot%d_%d" % [q % 4, s], c + Vector2(float(q % 37) - 18.0, float((q >> 3) % 15) - 7.0), 0.75 + float((q >> 2) % 5) * 0.09, q % 2 == 0)
			# kır çiçekleri: baharda bol, yazın az; öbek öbek aynı renk
			if s < 2 and h % (7 if s == 0 else 16) == 0:
				_quad("cicek%d" % ((i / 5 * 7 + j / 5 * 3) % 4), c + Vector2(float((h >> 4) % 25) - 12.0, float((h >> 8) % 9) - 4.0), 0.7 + float((h >> 6) % 4) * 0.1, (h >> 3) % 2 == 0)
	for t in _kat:
		var q: Array = _kat[t]
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), q[2], q[0], PackedColorArray([Color.WHITE]), q[1], PackedInt32Array(), PackedFloat32Array(), t.get_rid())
	_kat = {}

## yere dökülenler (tools/blender/cesit.py): ağaç diplerinde yaprak, dal, eğrelti; açıkta seyrek çakıl ve dal; kışın kar öbeği, kardan çıkan kuru ot
func _dokuntu(i: int, j: int, h: int, c: Vector2, s: int) -> void:
	if g.wear[j * Game.N + i] > 12:
		return
	var h2: int = absi((i * 83492791) ^ (j * 73856093) ^ 0x2f6e2b1)
	var y := c + Vector2(float(h2 % 27) - 13.0, float((h2 >> 5) % 13) - 6.0)
	var bk := 0.82 + float((h2 >> 9) % 7) * 0.06
	var f := (h2 >> 12) % 2 == 0
	var z: int = (h2 >> 13) % 1000
	var u: int = h2 >> 8
	if s == 3:
		if z < 95:
			_quad("yd_obek%d" % (u % 3), y, bk, f)
		elif z < 190:
			_quad("yd_karot%d" % (u % 3), y, bk, f)
		elif z < 215:
			_quad("yd_kcakil%d" % (u % 2), y, bk, f)
		elif z < (250 if _agac(i, j) == 0 else 330):
			_quad("yd_kdal%d" % (u % 2), y, bk, f)
		return
	var ag := _agac(i, j)   # 0 açık, 1 iğneli, 2 yapraklı dibi
	if s == 2 and ag == 2:
		if z < 720:
			_quad("yd_yaprak%d" % (u % 4), y, bk, f)
		if (h >> 3) % 3 == 0:
			_quad("yd_yaprak%d" % ((u + 1) % 4), c + Vector2(float((h >> 6) % 25) - 12.0, float((h >> 10) % 11) - 5.0), 0.8, not f)
	elif s == 2 and z < 60:
		_quad("yd_yaprak%d" % (u % 4), y, bk * 0.85, f)
	elif z < (35 if ag == 0 else 200):
		_quad("yd_dal%d" % (u % 2), y, bk, f)
	elif z < (62 if ag == 0 else 420):
		_quad("yd_eg%d" % (u % 2), y, bk, f)
	elif z > 975:
		_quad("yd_cakil%d" % (u % 2), y, bk, f)

## karenin çevresinde dikili ağaç var mı (0 yok, 1 iğneli, 2 yapraklı)
func _agac(i: int, j: int) -> int:
	var N := Game.N
	var e := 0
	for b in range(maxi(0, j - 1), mini(N, j + 2)):
		for a in range(maxi(0, i - 1), mini(N, i + 2)):
			var o = g.res_at[b * N + a]
			if o != null and o.k == "tree" and o.amt > 0:
				if o.v != 0:
					return 2
				e = 1
	return e

var _kat := {}   # sayfa dokusu -> [köşeler, doku yerleri, sıra]: her sayfa parça başına tek çizim komutu

## ot, çiçek ve döküntü resimleri parça başına, sayfa başına tek üçgen dizisinde toplanır
func _quad(n: String, p: Vector2, k: float, flip: bool) -> void:
	var z: Array = Cizim.SP[n]
	var t: Texture2D = Cizim.SAYFA[n]
	if not _kat.has(t):
		_kat[t] = [PackedVector2Array(), PackedVector2Array(), PackedInt32Array()]
	var q: Array = _kat[t]
	var f: float = k / z[6]
	var x0: float = p.x - z[4] * f
	var y0: float = p.y - z[5] * f
	var ts := t.get_size()
	var u0: float = z[0] / ts.x
	var u1: float = (z[0] + z[2]) / ts.x
	var v0: float = z[1] / ts.y
	var v1: float = (z[1] + z[3]) / ts.y
	if flip:
		x0 = p.x - (z[2] - z[4]) * f
		var w := u0
		u0 = u1
		u1 = w
	var b: int = q[0].size()
	q[0].append_array([Vector2(x0, y0), Vector2(x0 + z[2] * f, y0), Vector2(x0 + z[2] * f, y0 + z[3] * f), Vector2(x0, y0 + z[3] * f)])
	q[1].append_array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)])
	q[2].append_array([b, b + 1, b + 2, b, b + 2, b + 3])

func _put(ci: CanvasItem, t: Texture2D, c: Vector2, k: float, flip: bool, col := Color.WHITE) -> void:
	var w := 68.0 * k
	var h := 35.0 * k
	# aynalama eksi genişlikle yapılır: draw_set_transform ile gölgelendiriciye karenin değil karonun yeri gider,
	# ayrıntı dokusu her aynalı karoda aynı yerden okunur ve çimende tekrar eden çizgiler çıkar
	ci.draw_texture_rect(t, Rect2(c.x - w / 2, c.y - h / 2, -w if flip else w, h), false, col)

func draw_chunk(ci: CanvasItem, bi: int, bj: int, p: int) -> void:
	if not g or g.tiles.is_empty() or season < 0:
		return
	var s := season
	var N := Game.N
	if p == 2:
		_tufts(ci, bi, bj)
		return
	for j in range(bj * C, mini(N, bj * C + C)):
		for i in range(bi * C, mini(N, bi * C + C)):
			var t := g.T(i, j)
			var c := Vector2((i - j) * 32, (i + j + 1) * 16)
			var fl: bool = t.n > 0.5
			match p:
				0:
					if t.t != "w":
						# geniş, yumuşak çayır lekeleri: zemin tek düze olmasın ama gürültü de yapmasın
						var v := clampf((t.e - 0.42) / 0.45, 0.0, 1.0)
						var gt := Color(0.88 + 0.12 * v, 0.9 + 0.1 * v, 0.84 + 0.1 * v)
						if g.mtype == "tundra" and s != 3:
							gt *= Color(1.0, 0.93, 0.74)
						_put(ci, tex["g%d" % s], c, 1.5, fl, gt)
						if mixq > 0 and s != 3:
							# kar örtüsü yavaş yavaş birikir / erir
							_put(ci, tex["g3"], c, 1.5, fl, Color(1, 1, 1, mixq / 4.0 * (0.6 + 0.4 * float((i * 7 + j * 3) % 5) / 4.0)))
				1:
					if not g.sel_k.is_empty() and g.sel_k.has(j * N + i) and g.day >= int(g.sel.at):
						# taşkının bıraktığı kara çamur günden güne kurur
						var kal := 1.0 - clampf((g.day - int(g.sel.at) - 1) / 9.0, 0.0, 1.0)
						if kal > 0.0:
							_put(ci, tex["d%d" % (0 if s == 3 else s)], c, 1.5, fl, Color(0.62, 0.54, 0.48, 0.85 * kal))
							continue
					if t.t == "d": _put(ci, tex["d%d" % s], c, 1.6, fl)
					elif t.get("hl", false):
						# kayalık tepe: taşlı, çorak zemin
						if s != 3 and tex.has("h0"):
							# resim, yer, boy ve ton kareden kareye değişir: aynı taş sıra sıra dizilmesin
							var hh: int = absi((i * 73856093) ^ (j * 19349663))
							var ho := Vector2(float(hh % 25) - 12.0, float((hh >> 5) % 13) - 6.0)
							var hv := 0.86 + float((hh >> 9) % 8) * 0.025
							_put(ci, tex["d%d" % s], c, 1.6, fl, Color(0.86, 0.84, 0.8))
							_put(ci, tex["h%d" % ((hh >> 3) % 4)], c + ho, 1.35 + float((hh >> 7) % 6) * 0.09, (hh >> 12) % 2 == 0, Color(hv, hv, hv, 0.8))
						else:
							_put(ci, tex["d%d" % s], c, 1.6, fl, Color(0.8, 0.78, 0.74, 0.95))
					elif t.t == "g" and g.wear[j * N + i] > 25:
						_put(ci, tex["d%d" % s], c, 1.25, fl, Color(1, 1, 1, minf(0.8, (g.wear[j * N + i] - 25) / 35.0)))
				2:
					pass   # kum artık su gölgelendiricisinde ince, yuvarlak kıyı şeridi olarak çizilir
				3:
					if t.t == "w":
						# kırmızı: alan, yeşil: derinlik, mavi: akarsu (toplamalı karışım, 0.25 ağırlık)
						var dn := clampf((float(g.wd[j * N + i]) - 1.0) / 3.0, 0.0, 1.0)
						_put(ci, field, c, 1.9, false, Color(0.25, 0.25 * dn, 0.25 if t.get("rv", false) else 0.0, 1.0))
					elif _selq > 0 and g.sel_k.has(j * N + i):
						_put(ci, field, c, 1.9, false, Color(0.25 * _selq / 10.0, 0.0, 0.12, 1.0))
