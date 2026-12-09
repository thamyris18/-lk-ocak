extends Node2D
## Ekran üstü hava efektleri: yağmur çizgileri, kar taneleri, renk tonu. Gece ışığından etkilenmez.

var g: Game
var drops := []
var rt := 0.0

func _ready() -> void:
	for k in 160:
		drops.append(Vector3(randf(), randf(), 0.5 + randf()))

func _process(dt: float) -> void:
	rt += dt
	queue_redraw()

func _draw() -> void:
	if g == null or g.tiles.is_empty():
		return
	var sz := get_viewport_rect().size
	var wk := g.wk()
	var s := g.season()
	if wk == "rain":
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.16, 0.24, 0.35, 0.16))
		for p in drops:
			var x := fposmod(p.x * sz.x - rt * 90 * p.z, sz.x)
			var y := fposmod(p.y * sz.y + rt * 420 * p.z, sz.y)
			draw_line(Vector2(x, y), Vector2(x - 4, y + 12), Color(0.75, 0.84, 0.94, 0.45), 1.0)
	elif wk == "drought":
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 0.75, 0.35, 0.07))
	elif wk == "harsh":
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.7, 0.78, 1, 0.1))
	if s == 3:
		var n := 140 if wk == "harsh" else 70
		var spd := 55.0 if wk == "harsh" else 28.0
		for k in n:
			var p: Vector3 = drops[k]
			var x := fposmod(p.x * sz.x + sin(rt * 0.8 + p.y * 9) * 14, sz.x)
			var y := fposmod(p.y * sz.y + rt * spd * p.z, sz.y)
			draw_rect(Rect2(x, y, 2 * p.z, 2 * p.z), Color(1, 1, 1, 0.75))
	var f := g.day_frac()
	var gh := maxf(0, 1 - absf(f - 0.2) / 0.09) + maxf(0, 1 - absf(f - 0.79) / 0.09)
	var c := sz / 2
	# kenar gölgesi (vinyet)
	var R := sz.length() / 2
	for q in 6:
		var a := 0.05 * (q + 1) / 6.0
		draw_arc(c, R * (0.75 + q * 0.06), 0, TAU, 48, Color(0.04, 0.03, 0.02, a), R * 0.08)
