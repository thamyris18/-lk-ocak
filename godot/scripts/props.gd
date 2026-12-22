class_name Props
## Köylünün elindeki ya da sırtındaki eşyalar. "pp_<ad>" resmi varsa o kullanılır, yoksa kodla çizilir.
## Aletler (axe, hammer, spear, rod, staff) tutulan yerden +y yönünde uzanır; r döndürme açısıdır.
## Yükler (c_*) elde, sırttakiler (b_*) omuzda durur.

const WOOD := Color(0.45, 0.3, 0.17)
const STONE := Color(0.6, 0.58, 0.54)

static func draw(ci: CanvasItem, tex: Texture2D, sp: Dictionary, n: String, at: Vector2, r: float, p: Vector2, f: float, k: float) -> void:
	var key := "pp_" + n
	if sp.has(key):
		var rr := r if not (n.begins_with("c_") or n.begins_with("b_")) else 0.0
		if n == "staff":   # değnek elden yere doğru
			var d := Vector2(1.5, -at.y)
			rr = atan2(-d.x, d.y)
		_spr(ci, tex, sp[key], at, rr, p, f, k)
		return
	var T := func(q: Vector2) -> Vector2:
		var rr := r if not n.begins_with("c_") else 0.0
		var x := q.x * cos(rr) - q.y * sin(rr) + at.x
		var y := q.x * sin(rr) + q.y * cos(rr) + at.y
		return p + Vector2(x * f, y) * k
	var poly := func(pts: Array, col: Color) -> void:
		var out := PackedVector2Array()
		for q in pts:
			out.append(T.call(q))
		if absf(k * f) > 0.01:   # sıfır ölçekte şekil üçgenlenemez
			ci.draw_colored_polygon(out, col)
	var line := func(a: Vector2, b: Vector2, col: Color, w: float) -> void:
		ci.draw_line(T.call(a), T.call(b), col, w * k)
	match n:
		"axe":
			line.call(Vector2(0, -1), Vector2(0, 9.5), WOOD, 1.2)
			poly.call([Vector2(-0.8, 6.6), Vector2(3.6, 7.2), Vector2(4.2, 10.2), Vector2(-0.8, 10.4)], STONE)
		"hammer":
			line.call(Vector2(0, -1), Vector2(0, 7.5), WOOD, 1.2)
			poly.call([Vector2(-2.4, 6.4), Vector2(2.4, 6.4), Vector2(2.4, 9.6), Vector2(-2.4, 9.6)], STONE)
		"spear":
			line.call(Vector2(0, -7), Vector2(0, 15), WOOD, 1.0)
			poly.call([Vector2(-1.3, 14.5), Vector2(0, 19), Vector2(1.3, 14.5)], Color(0.32, 0.3, 0.3))
		"rod":
			line.call(Vector2(0, -1), Vector2(0, 17), Color(0.55, 0.4, 0.22), 0.8)
			var tip: Vector2 = T.call(Vector2(0, 17))
			ci.draw_line(tip, tip + Vector2(f * 2.0, 12.0) * k, Color(0.9, 0.9, 0.85, 0.6), 0.5 * k)
		"staff":
			# değnek: elden yere
			ci.draw_line(p + Vector2(at.x * f, at.y) * k, p + Vector2((at.x + 1.5) * f, 0) * k, WOOD, 1.2 * k)
		"c_wood", "b_wood":
			for q in 3:
				var y := -1.5 + q * 1.6
				poly.call([Vector2(-4.5, y - 0.8), Vector2(4.5, y - 1.2), Vector2(4.5, y + 0.4), Vector2(-4.5, y + 0.8)], WOOD.lightened(q * 0.08))
		"c_stone":
			poly.call([Vector2(-3, 1), Vector2(-2.2, -2), Vector2(1, -2.8), Vector2(3, -1), Vector2(2.6, 1.6), Vector2(-1, 2.2)], STONE)
		"c_berry":
			poly.call([Vector2(-3.2, -1), Vector2(3.2, -1), Vector2(2.4, 2.4), Vector2(-2.4, 2.4)], Color(0.55, 0.4, 0.22))
			for q in 4:
				var c := Vector2(-2.0 + q * 1.3, -1.5 - (q % 2) * 0.6)
				poly.call([c + Vector2(-0.7, 0), c + Vector2(0, -0.7), c + Vector2(0.7, 0), c + Vector2(0, 0.7)], Color(0.8, 0.15, 0.2))
		"c_meat":
			poly.call([Vector2(-3.5, 0), Vector2(-1, -2.6), Vector2(3, -1.6), Vector2(3.4, 1.2), Vector2(-1, 2)], Color(0.62, 0.2, 0.16))
			line.call(Vector2(3, 0), Vector2(5, 0.4), Color(0.92, 0.88, 0.8), 1.0)
		"c_fish":
			poly.call([Vector2(-4, 0), Vector2(0, -1.6), Vector2(3, 0), Vector2(0, 1.6)], Color(0.62, 0.68, 0.72))
			poly.call([Vector2(3, 0), Vector2(5, -1.5), Vector2(5, 1.5)], Color(0.5, 0.56, 0.6))
		"c_grain":
			poly.call([Vector2(-1.2, 3), Vector2(1.2, 3), Vector2(3, -3.5), Vector2(-3, -3.5)], Color(0.85, 0.7, 0.3))
		"c_pot", "c_water":
			poly.call([Vector2(-2.6, -2), Vector2(2.6, -2), Vector2(3.2, 1), Vector2(1.8, 2.8), Vector2(-1.8, 2.8), Vector2(-3.2, 1)], Color(0.72, 0.42, 0.24))
			if n == "c_water":
				poly.call([Vector2(-2.2, -2.4), Vector2(2.2, -2.4), Vector2(2.2, -1.6), Vector2(-2.2, -1.6)], Color(0.35, 0.6, 0.8))
		"c_hide":
			poly.call([Vector2(-4, -1.5), Vector2(4, -2), Vector2(3.6, 2), Vector2(-3.6, 2.2)], Color(0.62, 0.48, 0.3))

static func _spr(ci: CanvasItem, tex: Texture2D, s: Array, at: Vector2, r: float, p: Vector2, f: float, k: float) -> void:
	# resim: tutma noktası (ax, ay) elde
	var w: float = s[2]
	var h: float = s[3]
	var sc := k / float(s[6])
	if absf(sc * f) < 0.0001:
		return   # sıfır ölçekte dörtgen üçgenlenemez (motor hata yazar)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tw := float(tex.get_width())
	var th := float(tex.get_height())
	for c in [Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]:
		var lx: float = (c.x - float(s[4])) * sc
		var ly: float = (c.y - float(s[5])) * sc
		var x := at.x * k + lx * cos(r) - ly * sin(r)
		var y := at.y * k + lx * sin(r) + ly * cos(r)
		pts.append(p + Vector2(x * f, y))
		uvs.append(Vector2((float(s[0]) + c.x) / tw, (float(s[1]) + c.y) / th))
	ci.draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
