extends Node2D
## Ekran üstü hava efektleri: yağmur çizgileri, kar taneleri, renk tonu. Gece ışığından etkilenmez.

var g: Game
var drops := []
var rt := 0.0
var vig: Texture2D
var flake: Texture2D

func _ready() -> void:
	var ft := GradientTexture2D.new()
	var fg := Gradient.new()
	fg.set_color(0, Color.WHITE)
	fg.set_color(1, Color(1, 1, 1, 0))
	fg.add_point(0.45, Color(1, 1, 1, 0.8))
	ft.gradient = fg
	ft.fill = GradientTexture2D.FILL_RADIAL
	ft.fill_from = Vector2(0.5, 0.5)
	ft.fill_to = Vector2(1.0, 0.5)
	ft.width = 32
	ft.height = 32
	flake = ft
	for k in 160:
		drops.append(Vector3(randf(), randf(), 0.5 + randf()))

func _process(dt: float) -> void:
	rt += dt
	queue_redraw()

var us := 0
func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_d()
	us = Time.get_ticks_usec() - t0

func _d() -> void:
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
			var r := 1.5 + 1.7 * p.z   # yakın taneler iri ve yumuşak
			draw_texture_rect(flake, Rect2(x - r, y - r, r * 2, r * 2), false, Color(1, 1, 1, 0.45 + 0.35 * fposmod(p.x * 7.0, 1.0)))
	var f := g.day_frac()
	var gh := maxf(0, 1 - absf(f - 0.2) / 0.09) + maxf(0, 1 - absf(f - 0.79) / 0.09)
	var c := sz / 2
	# kenar gölgesi (vinyet)
	if vig == null:
		var gt := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(0.04, 0.03, 0.02, 0))
		gr.set_color(1, Color(0.04, 0.03, 0.02, 0.16))
		gr.add_point(0.7, Color(0.04, 0.03, 0.02, 0))
		gt.gradient = gr
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 1.0)
		gt.width = 128
		gt.height = 64
		vig = gt
	draw_texture_rect(vig, Rect2(Vector2.ZERO, sz), false)
