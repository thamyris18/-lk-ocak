extends Node2D
## Zemin: yumuşak kenarlı karolar. Sadece mevsim değişince yeniden çizilir (Godot çizimi önbelleğe alır).

var g: Game
var season := -1
var tex := {}
var blob: Texture2D

func _ready() -> void:
	for k in ["g", "d", "s", "w"]:
		for q in 4:
			tex[k + str(q)] = load("res://assets/ground/%s%d.png" % [k, q])
	blob = load("res://assets/ground/blob.png")

func refresh() -> void:
	season = -1

func _process(_dt: float) -> void:
	if g and g.season() != season:
		season = g.season()
		queue_redraw()

func _put(t: Texture2D, c: Vector2, k: float, flip: bool, col := Color.WHITE) -> void:
	var w := 68.0 * k
	var h := 35.0 * k
	if flip:
		draw_set_transform(c, 0, Vector2(-1, 1))
		draw_texture_rect(t, Rect2(-w / 2, -h / 2, w, h), false, col)
		draw_set_transform_matrix(Transform2D.IDENTITY)
	else:
		draw_texture_rect(t, Rect2(c.x - w / 2, c.y - h / 2, w, h), false, col)

func _draw() -> void:
	if not g or g.tiles.is_empty() or season < 0:
		return
	var s := season
	var N := Game.N
	var L := []
	for j in N:
		for i in N:
			L.append([i, j, Vector2((i - j) * 32, (i + j + 1) * 16), g.T(i, j)])
	for e in L:
		if e[3].t != "w":
			_put(tex["g%d" % s], e[2], 1.5, e[3].n > 0.5)
	for e in L:
		if e[3].t == "d":
			_put(tex["d%d" % s], e[2], 1.6, e[3].n > 0.5)
	for e in L:
		if e[3].t == "s":
			_put(tex["s%d" % s], e[2], 1.5, e[3].n > 0.5)
	var water: Color = [Color("2f6f86"), Color("2c6b84"), Color("2f5f73"), Color("a9c3cf")][s]
	for e in L:
		if e[3].t == "w":
			_put(blob, e[2], 1.25, false, water)
	for e in L:
		if e[3].t == "w":
			_put(tex["w%d" % s], e[2], 1.45, e[3].n > 0.5, Color(1, 1, 1, 1.0 if s == 3 else 0.9))
	if s != 3:
		for e in L:
			if e[3].t != "w":
				continue
			var d: float = g.wd[e[1] * N + e[0]]
			if d >= 2:
				_put(blob, e[2], 1.6, false, Color(0.05, 0.21, 0.31, minf(0.55, (d - 1) * 0.18)))
			else:
				_put(blob, e[2], 1.2, false, Color(0.5, 0.82, 0.85, 0.16))
