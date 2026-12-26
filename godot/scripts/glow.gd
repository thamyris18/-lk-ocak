extends Node2D
## Gece ışıkları: ocak, kulübe kapıları, yanan ağaçlar. CanvasModulate'in karartmadığı ayrı katmanda,
## toplamalı karışımla tek dokuyla çizilir.

var g: Game
var cam: Camera2D
var tex: Texture2D
var dark := 0.0
var dusk := 0.0                    # ateşler akşam daha erken parlamaya başlar
var full := true                   # Ayarlar: kapalıysa ateş yalnız karanlıkta parlar (gündüz/akşamüstü parlaması yok)
var ecl := 0.0                     # güneş tutulması (main ayarlar)

func _ready() -> void:
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.35, Color(1, 1, 1, 0.45))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	gt.width = 64
	gt.height = 64
	tex = gt
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m

var rd := 0.0
func _process(dt: float) -> void:
	if g == null or g.tiles.is_empty():
		return
	var f := g.day_frac()
	var l := 0.5 - 0.5 * cos(f * TAU)
	dark = maxf(clampf((0.32 - l) / 0.22, 0, 1), ecl * 0.85)
	dusk = maxf(clampf((0.5 - l) / 0.3, 0, 1), dark)
	rd -= dt
	if rd <= 0:
		rd = 1.0 / 20.0
		queue_redraw()

func _glow(p: Vector2, r: float, col: Color) -> void:
	draw_texture_rect(tex, Rect2(p.x - r, p.y - r * 0.6, r * 2, r * 1.2), false, col)

func _draw() -> void:
	if g == null or g.tiles.is_empty():
		return
	var rt := Time.get_ticks_msec() / 1000.0
	var vs := get_viewport_rect().size / cam.zoom
	var vr := Rect2(cam.position - vs / 2, vs).grow(120)
	var on: bool = dark > 0.02
	for b in g.bld:
		if not b.done:
			continue
		var p := Game.iso(b.i + 0.5, b.j + 0.5)
		if not vr.has_point(p):
			continue
		if b.k == "fire":
			if g.sonuk():
				continue   # yakacak bitti
			# titrek alev ışığı: geniş sıcak hale + parlak göbek; gündüz de hafifçe
			var fl := 1.0 + 0.07 * sin(rt * 7.0) + 0.05 * sin(rt * 13.3) + 0.03 * sin(rt * 23.0)
			# aydınlık sahneye toplamalı ışık çabuk patlar: gündüz ve akşamüstü az, karanlıkta tam
			var k := (0.1 + 0.2 * dusk + 0.7 * dark) if full else dark
			if k <= 0.01:
				continue
			_glow(p + Vector2(0, -6), 170 * fl, Color(1.0, 0.5, 0.18, 0.5 * k))
			_glow(p + Vector2(0, -8), 70 * fl, Color(1.0, 0.65, 0.3, 0.42 * k))
			_glow(p + Vector2(0, -10), 26 * (2.0 - fl), Color(1.0, 0.85, 0.55, 0.4 * k))
		elif b.k == "mesale":
			if dusk > 0.05:
				var mf := 1.0 + 0.08 * sin(rt * 8.0 + b.i) + 0.05 * sin(rt * 14.7 + b.j)
				_glow(p + Vector2(0, -2), 86 * mf, Color(1.0, 0.55, 0.22, 0.36 * dark))
				_glow(p + Vector2(0, -32), 30 * mf, Color(1.0, 0.72, 0.36, 0.5 * dusk))
		elif on and b.k == "pottery":
			_glow(p + Vector2(-6, -4), 40, Color(1.0, 0.5, 0.2, 0.35 * dark))
		elif on and (b.k == "hut" or b.k == "shaman" or b.k == "lodge"):
			_glow(p + Vector2(4, 0), 46, Color(1.0, 0.6, 0.25, 0.32 * dark))
		if b.get("burn", 0.0) > 0.0:
			_glow(p + Vector2(0, -16), 90, Color(1.0, 0.45, 0.15, 0.25 + 0.4 * dark))
	for o in g.burning:
		var q := Game.iso(o.i + 0.5, o.j + 0.5)
		if vr.has_point(q):
			_glow(q + Vector2(0, -24), 100, Color(1.0, 0.45, 0.15, 0.25 + 0.45 * dark))
	# ateş böcekleri: bahar ve yaz geceleri, dünyaya bağlı ızgarada (kamera kayınca yerinde kalırlar)
	if dark > 0.3 and g.vis_season() <= 1 and g.wk() != "rain" and cam.zoom.x > 0.7:
		var cell := 150.0
		var gx0 := floori(vr.position.x / cell)
		var gy0 := floori(vr.position.y / cell)
		for gy in range(gy0, gy0 + int(vr.size.y / cell) + 2):
			for gx in range(gx0, gx0 + int(vr.size.x / cell) + 2):
				var h := absi(gx * 73856093 ^ gy * 19349663) % 1000
				if h > 380:
					continue
				var base := Vector2((gx + (h % 97) / 97.0) * cell, (gy + (h % 61) / 61.0) * cell)
				var k := float(h)
				var fp := base + Vector2(sin(rt * 0.6 + k) * 26.0, cos(rt * 0.45 + k * 1.3) * 14.0)
				var pulse := maxf(0.0, sin(rt * 1.8 + k * 2.1))
				if pulse > 0.05:
					_glow(fp, 14.0, Color(0.7, 1.0, 0.35, 0.5 * pulse * dark))
					_glow(fp, 4.0, Color(0.95, 1.0, 0.7, 0.9 * pulse * dark))
	# komşu köylerin ateşleri uzaktan görünür
	if on:
		for tb in g.tribes:
			if not tb.found:
				continue
			var tq := Game.iso(tb.i + 0.5, tb.j + 0.5)
			if vr.has_point(tq):
				var tf := 1.0 + 0.06 * sin(rt * 6.0 + tb.id) + 0.04 * sin(rt * 11.0)
				_glow(tq, 130 * tf, Color(1.0, 0.52, 0.2, 0.45 * dark))
				_glow(tq + Vector2(0, -4), 34 * tf, Color(1.0, 0.82, 0.5, 0.5 * dark))
		# yavru köylerin ocağı ve bitmiş ata tapınağının ateşi (kullanıcı istedi; komşu köylerle aynı ölçü)
		for ky in g.imece.koy:
			var yq := Game.iso(ky.i + 0.5, ky.j + 0.5)
			if ky.kopuk or not vr.has_point(yq):
				continue
			var yf := 1.0 + 0.06 * sin(rt * 6.0 + ky.i) + 0.04 * sin(rt * 11.0)
			_glow(yq, 130 * yf, Color(1.0, 0.52, 0.2, 0.45 * dark))
			_glow(yq + Vector2(0, -4), 34 * yf, Color(1.0, 0.82, 0.5, 0.5 * dark))
		if g.Ime.tap_ev(g) >= 4:
			var aq := Game.iso(g.imece.tap.i + 0.5, g.imece.tap.j + 0.5)
			if vr.has_point(aq):
				var af := 1.0 + 0.06 * sin(rt * 6.5) + 0.04 * sin(rt * 12.0)
				_glow(aq + Vector2(0, -8), 110 * af, Color(1.0, 0.52, 0.2, 0.45 * dark))
				_glow(aq + Vector2(0, -12), 28 * af, Color(1.0, 0.82, 0.5, 0.5 * dark))
	if on and g.camp != null and g.is_seen(g.camp.x, g.camp.y):
		var cq := Game.iso(g.camp.x, g.camp.y)
		if vr.has_point(cq):
			_glow(cq + Vector2(0, 8), 80, Color(1.0, 0.5, 0.2, 0.4 * dark))
