extends Node2D
## Su dalgaları, kaynaklar, binalar ve köylüler. Her karede derinliğe göre sıralanıp çizilir.

var g: Game
var atlas: Texture2D
var SP := {}
var sel = null          # seçili nesne (Dictionary) ya da null
var hover := Vector2i(-1, -1)
var mode := ""          # inşa kipi
var rt := 0.0
const VEC := {"workshop": 1, "tailor": 1, "rack": 1, "healer": 1, "totem": 1, "pen": 1}
var _al := 1.0
const SHADOW := Color(0.04, 0.07, 0.02, 0.34)
const CARRY_SPR := {"w": "v_c_wood", "s": "v_c_stone", "berry": "v_c_berry", "grain": "v_c_grain", "meat": "v_c_meat", "fish": "v_c_fish", "clay": "v_c_pot"}

func _ready() -> void:
	atlas = load("res://assets/atlas.png")
	var f := FileAccess.open("res://assets/atlas.json", FileAccess.READ)
	SP = JSON.parse_string(f.get_as_text())
	for k in SP:  # yürüyen sprite'lar ayak ortasından tutturulur
		if k.begins_with("v_walk") or k.begins_with("deer_") or k.begins_with("wolf_"):
			var s: Array = SP[k]
			s[4] = s[2] / 2.0
			s[5] = s[3] - s[6]

func _process(dt: float) -> void:
	rt += dt
	queue_redraw()

func spr(n: String, p: Vector2, k := 1.0, flip := false, col := Color.WHITE) -> void:
	if not SP.has(n):
		return
	var s: Array = SP[n]
	var f: float = k / s[6]
	var src := Rect2(s[0], s[1], s[2], s[3])
	if flip:
		draw_set_transform(p, 0, Vector2(-1, 1))
		draw_texture_rect_region(atlas, Rect2(-s[4] * f, -s[5] * f, s[2] * f, s[3] * f), src, col)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		draw_texture_rect_region(atlas, Rect2(p.x - s[4] * f, p.y - s[5] * f, s[2] * f, s[3] * f), src, col)

func ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	draw_set_transform(c, 0, Vector2(1, ry / rx))
	draw_circle(Vector2.ZERO, rx, col)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func ring(c: Vector2, rx: float, ry: float) -> void:
	draw_set_transform(c, 0, Vector2(1, ry / rx))
	draw_arc(Vector2.ZERO, rx, 0, TAU, 32, Color("ffd34a"), 2.0 * rx / ry * 0.5 + 1.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func dia(c: Vector2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -16), c + Vector2(32, 0), c + Vector2(0, 16), c + Vector2(-32, 0)]), col)

func bar(p: Vector2, v: float) -> void:
	draw_rect(Rect2(p.x - 17, p.y, 34, 6), Color(0.08, 0.05, 0.03, 0.75))
	draw_rect(Rect2(p.x - 16, p.y + 1, 32 * v, 4), Color("f0a63a"))

func _view_rect() -> Rect2:
	var cam := get_viewport().get_camera_2d()
	var vs := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - vs / 2 - Vector2(80, 80), vs + Vector2(160, 200))

func _draw() -> void:
	if not g or g.tiles.is_empty():
		return
	var vr := _view_rect()
	var s := g.season()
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
	# canlı su dalgaları
	if s != 3:
		for j in range(j0, j1 + 1):
			for i in range(i0, i1 + 1):
				var tt := g.T(i, j)
				if tt.t != "w" or (i * 7 + j * 13) % 3 != 0:
					continue
				var c := Vector2((i - j) * 32, (i + j + 1) * 16)
				if not vr.has_point(c):
					continue
				var ph: float = tt.n * 20.0
				var a := 0.12 + 0.12 * sin(rt * 1.3 + ph)
				var o := sin(rt * 0.5 + ph) * 6
				var pts := PackedVector2Array()
				for q in 7:
					var x := -10.0 + q * 22.0 / 6.0
					pts.append(c + Vector2(x + o, sin(q / 6.0 * TAU) * -2.0 + 1))
				draw_polyline(pts, Color(0.88, 0.96, 1, a), 1.2, true)
	# inşa önizlemesi
	if mode != "" and g.inb(hover.x, hover.y):
		var c := Vector2((hover.x - hover.y) * 32, (hover.x + hover.y + 1) * 16)
		dia(c, Color(1, 0.83, 0.29, 0.45) if g.can_place(hover.x, hover.y, mode) and g.afford(mode) else Color(0.9, 0.27, 0.2, 0.45))
	var L := []
	var flat := []
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			var p := Game.iso(i + 0.5, j + 0.5)
			if not vr.has_point(p):
				continue
			var o = g.res_at[j * N + i]
			if o != null:
				L.append([i + j + 1.0, 0, o, p])
			var b = g.bld_at[j * N + i]
			if b != null:
				if b.k == "field" and b.stage != "ripe":
					flat.append([b, p])
				else:
					L.append([i + j + 1.0, 1, b, p])
	for v in g.vil:
		if v.hidden:
			continue
		var p := Game.iso(v.x, v.y)
		if vr.has_point(p):
			L.append([v.x + v.y + 0.01, 2, v, p])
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
				L.append([o.x + o.y, kk, o, p])
		kk += 1
	for e in flat:
		draw_bld(e[0], e[1], s)
	L.sort_custom(func(a, b): return a[0] < b[0])
	for e in L:
		var o = e[2]
		var p: Vector2 = e[3]
		match e[1]:
			0:
				draw_res(o, p, s)
				if sel == o:
					ring(p, 16, 8)
			1:
				draw_bld(o, p, s)
				if sel == o:
					ring(p + Vector2(0, 2), 24, 11)
			2:
				draw_vil(o, p)
			3:
				ellipse(p + Vector2(2, 0), 10, 3, Color(0.08, 0.12, 0.04, 0.22))
				if o.tx != null:
					spr("deer_walk%d" % (int(o.an * 6) % 4), p, 1.0, o.face < 0)
				else:
					spr("deer_graze%d" % (int(rt * 0.8 + o.x * 3) % 4), p, 1.0, o.face < 0)
			4:
				ellipse(p + Vector2(2, 0), 11, 3.5, Color(0.08, 0.12, 0.04, 0.28))
				var n := "wolf_atk2" if o.bite > 1.0 else ("wolf_run" if o.tgt != null else ("wolf_eye" if g.is_night() else "wolf_walk")) + str(int(o.an * (10 if o.tgt != null else 7)) % 4)
				spr(n, p, 1.0, o.face < 0)
				if o.hp < 3:
					draw_rect(Rect2(p.x - 6, p.y - 24, 12 * o.hp / 3.0, 2.5), Color("e5481d"))
			5:
				draw_wild(o, p)
			6:
				draw_bear(o, p)
			7:
				draw_raider(o, p)
			8:
				ellipse(p + Vector2(1, 0), 7, 2.4, Color(0.08, 0.12, 0.04, 0.25))
				var mv: bool = not o.path.is_empty()
				spr(("wolf_run" if o.run else "wolf_walk") + str(int(o.an * (10 if o.run else 7)) % 4 if mv else 0), p, 0.68, o.face < 0, Color(1, 0.78, 0.5))

func draw_res(o: Dictionary, p: Vector2, s: int) -> void:
	var z: float = o.sz
	match o.k:
		"tree":
			ellipse(p + Vector2(7, 2), 22 * z, 8 * z, SHADOW)
			if o.amt <= 0:
				spr("r_stump", p, 0.42 * z)
			else:
				spr("r_pine" if o.v == 0 else "r_oak%d" % s, p, 0.78 * z, z > 1.02)
		"rock":
			if o.amt <= 0:
				ellipse(p, 6, 3, Color("8d8a83"))
			else:
				var zz: float = z * (0.55 + 0.45 * o.amt / o.max)
				ellipse(p + Vector2(4, 2), 15 * zz, 5.5 * zz, SHADOW)
				spr("r_rock" if float(o.amt) / o.max > 0.5 else "r_rock2", p, 0.55 * zz, o.v == 1)
		"bush":
			ellipse(p + Vector2(3, 1), 11 * z, 4 * z, SHADOW)
			spr("r_bush1" if o.amt > 0 else "r_bush0", p, 0.42 * z, o.v == 1)

func draw_bld(b: Dictionary, p: Vector2, s: int) -> void:
	var prog: float = 1.0 if b.done else b.prog / maxf(0.01, Game.BD[b.k].work)
	if b.k == "fire":
		spr("fire%d" % (int(rt * 7) % 4), p + Vector2(0, 2), 1.05)
		return
	if b.k == "field":
		var col := Color(1, 1, 1, 1.0 if b.done else 0.4 + 0.6 * prog)
		var n := "f_empty" if not b.done or b.stage == "empty" else ("f_ripe" if b.stage == "ripe" else "f_grow")
		spr(n, p + Vector2(0, 6), 1.0, false, col)
		if s == 3:
			dia(p, Color(0.9, 0.93, 0.93, 0.5))
		if not b.done:
			bar(p + Vector2(0, -26), prog)
		return
	if b.k == "fence":
		var a := 0.35 + 0.65 * prog
		var any := false
		for dv in Game.DIRS4:
			var nb = g.bld_at[(b.j + dv.y) * Game.N + b.i + dv.x] if g.inb(b.i + dv.x, b.j + dv.y) else null
			if nb != null and nb.k == "fence":
				any = true
		var ea = g.bld_at[b.j * Game.N + b.i + 1] if g.inb(b.i + 1, b.j) else null
		var nn = g.bld_at[(b.j - 1) * Game.N + b.i] if g.inb(b.i, b.j - 1) else null
		if nn != null and nn.k == "fence":
			spr("fence_b", p + Vector2(16, -17), 0.95, false, Color(1, 1, 1, a))
		if ea != null and ea.k == "fence":
			spr("fence_a", p + Vector2(16, -1), 0.95, false, Color(1, 1, 1, a))
		if not any:
			spr("fence_post", p, 0.6, false, Color(1, 1, 1, a))
		return
	if VEC.has(b.k):
		_al = 0.35 + 0.65 * prog
		call("b_" + b.k, b, p, s)
		_al = 1.0
		if not b.done:
			bar(p + Vector2(0, -50), prog)
		return
	ellipse(p + Vector2(7, 7), 36, 14, SHADOW)
	if b.done:
		spr("b_" + b.k, p + Vector2(0, 4))
	else:
		spr("s_" + b.k, p + Vector2(0, 4))
		if prog > 0.55:
			spr("b_" + b.k, p + Vector2(0, 4), 1.0, false, Color(1, 1, 1, (prog - 0.55) / 0.45))
		bar(p + Vector2(0, -60), prog)

func vil_sprite(v: Dictionary) -> Array:
	var j = v.job
	var walking: bool = not v.path.is_empty()
	if v.child:
		return ["v_child", walking]
	if v.carry != null:
		return [CARRY_SPR.get(v.carry.k, CARRY_SPR.get(v.carry.r, "v_c_berry")), walking]
	if j != null and not walking:
		if j.type == "gather" and j.ph == "work":
			return ["v_chop" if j.node.k == "tree" else ("v_build" if j.node.k == "rock" else "v_grind"), false, true]
		if j.type == "build" and j.ph == "work":
			return ["v_build", false, true]
		if j.type == "farm" and j.ph == "work":
			return ["v_grind", false, true]
		if j.type == "fish" and j.ph == "work":
			return ["v_fish1" if int(v.an / 1.6) % 3 == 2 else "v_fish0", false]
		if j.type == "clay":
			return ["v_craft" if j.ph == "shape" else "v_grind", false, true]
		if j.type == "fight":
			return ["v_hunter", false, true]
		if j.type == "craft" and j.ph == "work":
			return ["v_craft", false, true]
		if (j.type == "heal" or j.type == "tame") and j.ph == "work":
			return ["v_grind", false, true]
	if v.role == "hunt":
		return ["v_hunter", walking]
	if v.age >= 55:
		return ["v_elder", walking]
	if walking:
		return ["v_walk%d" % (int(v.an * 7) % 4), false]
	return ["v_walk0", false]

func draw_vil(v: Dictionary, p: Vector2) -> void:
	var r := vil_sprite(v)
	var bob := 0.0
	if r[1]:
		bob = absf(sin(v.an * 12)) * 1.6
	elif r.size() > 2:
		bob = absf(sin(v.an * 7)) * 1.2
	if sel == v:
		ring(p, 10, 5)
	ellipse(p + Vector2(2, 1), 7, 3, Color(0.08, 0.12, 0.04, 0.28))
	spr(r[0], p - Vector2(0, bob), 1.0, v.face < 0)
	if v.hp < 60:
		draw_rect(Rect2(p.x - 6, p.y - 38, 12 * v.hp / 100.0, 2.5), Color("e5481d"))
	if v.sick:
		for q in 3:
			var a := rt * 2 + q * 2.1
			draw_circle(p + Vector2(cos(a) * 5, -44 + sin(a) * 2), 1.6, Color("8fd14f"))
	elif v.cold:
		for q in 3:
			var a := q * 1.047
			var o := Vector2(cos(a), sin(a)) * 3.5
			draw_line(p + Vector2(9, -38) - o, p + Vector2(9, -38) + o, Color("bfe3ff"), 1.2)


# ---------------- vektör çizim yardımcıları ----------------
func C(h: String, a := 1.0) -> Color:
	var c := Color(h)
	c.a *= a * _al
	return c

func poly(pts: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), col)

func lines(pts: Array, col: Color, w: float) -> void:
	draw_polyline(PackedVector2Array(pts), col, w, true)

func qcurve(a: Vector2, c: Vector2, b: Vector2, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		pts.append(a.lerp(c, t).lerp(c.lerp(b, t), t))
	draw_polyline(pts, col, w, true)

func hpbar(p: Vector2, wd: float, v: float) -> void:
	draw_rect(Rect2(p.x - wd / 2, p.y, wd * v, 2.5), Color("e5481d"))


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

func draw_wild(a: Dictionary, p: Vector2) -> void:
	var f: float = a.face
	var mv: bool = a.tx != null or a.follow != null
	var sw := sin(a.an * 9) * 2 if mv else 0.0
	var x := p.x
	var y := p.y
	var P := func(dx: float, dy: float) -> Vector2: return Vector2(x + dx * f, y + dy)
	match a.t:
		"mammoth":
			var s2 := sin(a.an * 5) * 2.5 if mv else 0.0
			ellipse(Vector2(x + 2, y + 1), 26, 7, Color(0.08, 0.12, 0.04, 0.3))
			for e in [[-15, s2], [-7, -s2], [6, -s2], [14, s2]]:
				draw_rect(Rect2(x + e[0] * f - 3 + e[1], y - 18, 6.5, 18), Color("3e2616"))
			ellipse(P.call(-3, -28), 23, 15, Color("5b3a24"))
			ellipse(P.call(-3, -35), 19, 8, Color("7a5032"))
			ellipse(P.call(4, -38), 14, 10, Color("6e4630"))
			ellipse(P.call(4, -42), 10, 5, Color("86593a"))
			ellipse(P.call(16, -33), 9.5, 11, Color("5b3a24"))
			ellipse(P.call(14, -42), 6, 5, Color("7a5236"))
			for k in range(-24, 21, 3):
				var L := 6 + ((k * 7) & 3)
				draw_line(P.call(k, -17), P.call(k + 1.5, -17 + L), Color("33200f"), 1.5)
			qcurve(P.call(22, -28), P.call(28, -16), P.call(24, -5 + sin(a.an * 2) * 1.5), Color("4a2e1c"), 4.5)
			qcurve(P.call(20, -24), P.call(34, -18), P.call(31, -31), Color("efe6cf"), 2.8)
			ellipse(P.call(19, -35), 1.3, 1.3, Color("160d07"))
			if a.hp < Game.WILDP.mammoth.hp:
				hpbar(Vector2(x, y - 56), 20, a.hp / float(Game.WILDP.mammoth.hp))
		"rhino":
			ellipse(Vector2(x + 2, y + 1), 18, 5, Color(0.08, 0.12, 0.04, 0.3))
			for e in [[-10, sw], [-5, -sw], [5, -sw], [10, sw]]:
				draw_rect(Rect2(x + e[0] * f - 2.5 + e[1], y - 11, 5, 11), Color("4a3a2c"))
			ellipse(P.call(-2, -17), 17, 9, Color("76604a"))
			ellipse(P.call(2, -23), 10, 5, Color("8a7158"))
			ellipse(P.call(15, -15), 7, 5.5, Color("6d5844"))
			poly([P.call(19, -17), P.call(27, -28), P.call(22, -14)], Color("d8ccb0"))
			poly([P.call(15, -19), P.call(18, -25), P.call(18, -18)], Color("d8ccb0"))
			ellipse(P.call(14, -17), 1, 1, Color("160d07"))
			for k in range(-14, 11, 4):
				draw_line(P.call(k, -10), P.call(k + 1, -6), Color("5c4a38"), 1.2)
			if a.hp < Game.WILDP.rhino.hp:
				hpbar(Vector2(x, y - 36), 16, a.hp / float(Game.WILDP.rhino.hp))
		_:
			var c1 := Color(WCOL[a.t][0])
			var c2 := Color(WCOL[a.t][1])
			ellipse(Vector2(x + 2, y + 1), 9, 3, Color(0.08, 0.12, 0.04, 0.25))
			for e in [[-5, sw], [-2, -sw], [3, -sw], [6, sw]]:
				draw_line(P.call(e[0], -7), Vector2(x + e[0] * f + e[1], y), Color("3b332c") if a.t == "sheep" else c2, 1.6)
			if a.t == "sheep":
				for e in [[-4, -10], [0, -12], [4, -10], [-1, -8], [3, -8]]:
					ellipse(P.call(e[0], e[1]), 4.5, 3.6, c1)
				ellipse(P.call(8, -11), 3, 2.4, c2)
			elif a.t == "goat":
				ellipse(Vector2(x, y - 10), 7.5, 4.5, c1)
				poly([P.call(5, -12), P.call(8, -18), P.call(11, -16), P.call(9, -10)], c1)
				ellipse(P.call(10, -17), 2.6, 2, c1)
				qcurve(P.call(9, -19), P.call(6, -25), P.call(3, -21), Color("5a4a38"), 1.3)
				poly([P.call(10, -15), P.call(11, -12), P.call(12, -15)], Color("f2ece0"))
			else:
				ellipse(Vector2(x, y - 9), 10, 6, c1)
				poly([P.call(-8, -14), P.call(6, -16), P.call(4, -12)], Color("2e241b"))
				ellipse(P.call(10, -9), 4.5, 3.5, c1)
				ellipse(P.call(14, -9), 1.8, 1.6, Color("6b4f3c"))
				draw_line(P.call(12, -8), P.call(14, -12), Color("efe6cf"), 1.4)
				if a.hp < Game.WILDP.boar.hp:
					hpbar(Vector2(x, y - 22), 12, a.hp / float(Game.WILDP.boar.hp))

func draw_bear(w: Dictionary, p: Vector2) -> void:
	var f: float = w.face
	var sw := sin(w.an * 8) * 2.5 if not w.path.is_empty() else 0.0
	var x := p.x
	var y := p.y
	var P := func(dx: float, dy: float) -> Vector2: return Vector2(x + dx * f, y + dy)
	ellipse(Vector2(x + 2, y + 1), 17, 5, Color(0.08, 0.12, 0.04, 0.3))
	for e in [[-10, sw], [-5, -sw], [5, -sw], [10, sw]]:
		draw_rect(Rect2(x + e[0] * f - 3 + e[1], y - 12, 6, 12), Color("3d2a1b"))
	ellipse(P.call(-2, -19), 17, 10.5, Color("5a3f2a"))
	ellipse(P.call(3, -26), 10, 6, Color("6b4c33"))
	ellipse(P.call(14, -20), 7.5, 6.5, Color("5a3f2a"))
	ellipse(P.call(19, -18), 3.6, 2.8, Color("7a5a40"))
	ellipse(P.call(11, -26), 2.4, 2.4, Color("4a3322"))
	ellipse(P.call(17, -26), 2.2, 2.2, Color("4a3322"))
	ellipse(P.call(16, -21), 1.1, 1.1, Color("ffd34a") if g.is_night() else Color("120a05"))
	if w.bite > 1.2:
		poly([P.call(20, -17), P.call(24, -15), P.call(20, -14)], Color("f2ece0"))
	if w.hp < 6:
		hpbar(Vector2(x, y - 36), 16, w.hp / 6.0)

func draw_raider(w: Dictionary, p: Vector2) -> void:
	var f: float = w.face
	ellipse(p + Vector2(0, 1), 9, 3.5, Color(0.75, 0.12, 0.08, 0.35))
	var n: String = "v_walk%d" % (int(w.an * 8) % 4) if not w.path.is_empty() else "v_hunter"
	spr(n, p, 1.0, f < 0, Color(1, 0.62, 0.55))
	draw_line(p + Vector2(-7 * f, -2), p + Vector2(-9 * f, -36), Color("6b4a2b"), 1.6)
	poly([p + Vector2(-9 * f, -36), p + Vector2(-6 * f, -33), p + Vector2(-9 * f, -30)], Color("c0281c"))
	if w.loot != null:
		ellipse(p + Vector2(6 * f, -16), 4, 3, Color("d8b04a"))
	if w.fz != null:
		var a := sin(w.an * 10)
		draw_line(p + Vector2(4 * f, -14), p + Vector2((10 + a * 3) * f, -22 + a * 4), Color("9d998f"), 2)
	if w.hp < 4:
		hpbar(Vector2(p.x, p.y - 40), 12, w.hp / 4.0)
