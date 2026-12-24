extends Node2D
## Tarla toprağı (gölgelerin ve ekinin altında). Kare haritası yalnız bir şey değişince güncellenir;
## bütün tarlalar tek çokgenle çizilir (tarla.gdshader). Küçük harita da aynı haritayı kullanır.
var wv
var img: Image
var tex: ImageTexture
var simg: Image            # tarla sınırları: komşu tarlaların arasında dar ot şeridi (kare başına 4 bit: sol, sağ, üst, alt)
var stex: ImageTexture
var last := {}      # kare -> son yazılan renk
var box := Rect2i()
var chk := 0.0

func _ready() -> void:
	show_behind_parent = true
	material = ShaderMaterial.new()
	material.shader = load("res://scripts/tarla.gdshader")

func _process(dt: float) -> void:
	chk -= dt
	if chk <= 0.0:
		chk = 0.25
		guncelle()

func guncelle() -> void:
	var g: Game = wv.g
	if g == null or g.tiles.is_empty():
		return
	var N := Game.N
	if img == null or img.get_width() != N:
		img = Image.create(N, N, false, Image.FORMAT_RGBA8)
		tex = ImageTexture.create_from_image(img)
		last = {}
		simg = Image.create(N, N, false, Image.FORMAT_R8)
		stex = ImageTexture.create_from_image(simg)
		material.set_shader_parameter("smap", stex)
		material.set_shader_parameter("fmap", tex)
		material.set_shader_parameter("n_tiles", float(N))
	var now := {}
	var bx := Rect2i()
	for b in g.bld:
		if b.k != "field":
			continue
		var pr := 1.0 if b.done else clampf(b.prog / g.work_of(b), 0.0, 1.0)
		# her tarlanın toprağı bir tutam başka tonda: büyük köyde tek kahverengi düzlük olmasın
		var ton: float = float(absi((int(b.i) * 73856093) ^ (int(b.j) * 19349663)) % 7) / 6.0 - 0.5
		var c := Color(1.0, clampf((b.fert - 0.4) / 0.8 + ton * 0.36, 0.0, 1.0), 1.0 if b.rest else 0.0, maxf(0.02, pr))
		var r := Rect2i(b.i, b.j, b.w, b.h)
		bx = r if bx.size == Vector2i.ZERO else bx.merge(r)
		for q in g.bld_cells(b):
			now[q] = c
	var ch := false
	for q in last:
		if not now.has(q):
			img.set_pixel(q.x, q.y, Color(0, 0, 0, 0))
			ch = true
	for q in now:
		if not last.has(q) or last[q] != now[q]:
			img.set_pixel(q.x, q.y, now[q])
			ch = true
	if ch:
		last = now
		tex.update(img)
		_sinir(g, now)
	if bx != box:
		box = bx
		queue_redraw()
	material.set_shader_parameter("snow", g.snow)
	material.set_shader_parameter("wet", g.wet)

## yan yana iki ayrı tarlanın ortak kenarı
func _sinir(g: Game, now: Dictionary) -> void:
	simg.fill(Color.BLACK)
	for q: Vector2i in now:
		var b = g.bld_at[q.y * Game.N + q.x]
		var bit := 0
		var n := 1
		for y in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
			if now.has(q + y) and not is_same(g.bld_at[(q.y + y.y) * Game.N + q.x + y.x], b):
				bit |= n
			n *= 2
		if bit > 0:
			simg.set_pixel(q.x, q.y, Color8(bit, 0, 0))
	stex.update(simg)

func _draw() -> void:
	if box.size == Vector2i.ZERO:
		return
	var r := box.grow(1)
	draw_colored_polygon(PackedVector2Array([Game.iso(r.position.x, r.position.y), Game.iso(r.end.x, r.position.y), Game.iso(r.end.x, r.end.y), Game.iso(r.position.x, r.end.y)]), Color.WHITE)
