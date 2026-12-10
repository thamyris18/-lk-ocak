extends Node2D
## Sis: keşfedilmemiş kareler koyu. Kare başına bir piksellik doku, izometrik dönüşümle tek çizimde serilir;
## doğrusal süzme kenarları yumuşatır.

var g: Game
var img: Image
var tex: ImageTexture
var ver := -1
const FOG := Color(0.05, 0.07, 0.04, 0.95)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _process(_dt: float) -> void:
	if g == null or g.seen.size() != Game.N * Game.N:
		return
	if g.fog_ver == ver and not g.fog_full:
		return
	var N := Game.N
	if img == null or g.fog_full:
		g.fog_full = false
		img = Image.create(N, N, false, Image.FORMAT_RGBA8)
		for q in N * N:
			img.set_pixel(q % N, q / N, Color(0, 0, 0, 0) if g.seen[q] == 1 else FOG)
		g.fog_new.clear()
		tex = ImageTexture.create_from_image(img)
	else:
		for q in g.fog_new:
			img.set_pixel(q % N, q / N, Color(0, 0, 0, 0))
		g.fog_new.clear()
		tex.update(img)
	ver = g.fog_ver
	queue_redraw()

func _draw() -> void:
	if tex == null:
		return
	draw_set_transform_matrix(Transform2D(Vector2(32, 16), Vector2(-32, 16), Vector2.ZERO))
	draw_texture_rect(tex, Rect2(0, 0, Game.N, Game.N), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)
