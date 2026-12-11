extends Node2D
## Zemin: yumuşak kenarlı karolar, 16×16 karelik parçalar hâlinde.
## Godot ekran dışındaki parçaları çizmez; parçalar yalnızca mevsim değişince yeniden çizilir.
## Her katman (çimen, toprak, kum, su...) ayrı z sırasında, böylece parça sınırlarında dikiş olmaz.

const C := 16
const PASSES := 6  # 0 çimen, 1 toprak, 2 kum, 3 su rengi, 4 su dokusu, 5 su derinliği

var g: Game
var season := -1
var wday := -1
var tex := {}
var blob: Texture2D
var chunks: Array = []

class Chunk extends Node2D:
	var gr  # sahip zemin düğümü
	var ci := 0
	var cj := 0
	var pass_i := 0
	func _draw() -> void:
		gr.draw_chunk(self, ci, cj, pass_i)

func _ready() -> void:
	for k in ["g", "d", "s", "w"]:
		for q in 4:
			tex[k + str(q)] = load("res://assets/ground/%s%d.png" % [k, q])
	blob = load("res://assets/ground/blob.png")
	for q in 4:
		if ResourceLoader.exists("res://assets/ground/h%d.png" % q):
			tex["h" + str(q)] = load("res://assets/ground/h%d.png" % q)
	var n := ceili(Game.NMAX / float(C))
	for p in PASSES:
		for cj in n:
			for ci in n:
				var c := Chunk.new()
				c.gr = self
				c.ci = ci
				c.cj = cj
				c.pass_i = p
				c.z_index = p - 10
				add_child(c)
				chunks.append(c)

var mixq := 0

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
		for c in chunks:
			c.queue_redraw()
	elif g and not g.tiles.is_empty() and g.day != wday:
		wday = g.day
		for c in chunks:
			if c.pass_i == 1:
				c.queue_redraw()

func _put(ci: CanvasItem, t: Texture2D, c: Vector2, k: float, flip: bool, col := Color.WHITE) -> void:
	var w := 68.0 * k
	var h := 35.0 * k
	if flip:
		ci.draw_set_transform(c, 0, Vector2(-1, 1))
		ci.draw_texture_rect(t, Rect2(-w / 2, -h / 2, w, h), false, col)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		ci.draw_texture_rect(t, Rect2(c.x - w / 2, c.y - h / 2, w, h), false, col)

func draw_chunk(ci: CanvasItem, bi: int, bj: int, p: int) -> void:
	if not g or g.tiles.is_empty() or season < 0:
		return
	var s := season
	var N := Game.N
	var water: Color = [Color("23688a"), Color("226584"), Color("2a5a70"), Color("a9c3cf")][s]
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
					if t.t == "d": _put(ci, tex["d%d" % s], c, 1.6, fl)
					elif t.get("hl", false):
						# kayalık tepe: taşlı, çorak zemin
						if s != 3 and tex.has("h0"):
							_put(ci, tex["h%d" % ((i * 7 + j * 13) % 4)], c, 1.6, fl)
						else:
							_put(ci, tex["d%d" % s], c, 1.6, fl, Color(0.8, 0.78, 0.74, 0.95))
					elif t.t == "g" and g.wear[j * N + i] > 25:
						_put(ci, tex["d%d" % s], c, 1.25, fl, Color(1, 1, 1, minf(0.8, (g.wear[j * N + i] - 25) / 35.0)))
				2:
					if t.t == "s": _put(ci, tex["s%d" % s], c, 1.5, fl)
				3:
					if t.t == "w": _put(ci, blob, c, 1.25, false, water)
				4:
					if t.t == "w": _put(ci, tex["w%d" % s], c, 1.45, fl, Color(1, 1, 1, 1.0 if s == 3 else 0.22))
				5:
					if t.t == "w" and s != 3:
						var d: float = g.wd[j * N + i]
						if d >= 2:
							_put(ci, blob, c, 1.7, false, Color(0.03, 0.14, 0.24, minf(0.65, (d - 1) * 0.22)))
						else:
							_put(ci, blob, c, 1.15, false, Color(0.5, 0.84, 0.82, 0.2))
