extends SceneTree
## Yürüyüşe yakından bakmak için: aynı kişi aynı yolda, ESKI verilirse üstte eski iskelet dosyasıyla.
##   FOTO=<klasör> [ESKI=<eski rig.gd>] godot --rendering-driver opengl3 --path . --script res://tests/foto_yuruyus.gd [-- akış kare]
## Kareler ham RGB yazılır (kare%04d.raw), ölçü boy.txt içinde; ayrıca birkaçı PNG.
const V := preload("res://scripts/world_view.gd")
const EN := 960
const BOY := 540
const YAK := 4.2
var RE = null
var g
var m
var kat: Node2D
var kisiler := []

class Kat extends Node2D:
	var t
	func _draw() -> void:
		t.ciz(self)

func _init() -> void:
	tara()

func ciz(c: Node2D) -> void:
	var ek := Vector2(EN, BOY) / YAK
	c.draw_rect(Rect2(Vector2.ZERO, ek), Color("7f9a52"))
	var sira := 2 if RE != null else 1
	for r in sira:
		var y0 := ek.y * (0.5 * r if sira == 2 else 0.0)
		if r == 1:
			c.draw_rect(Rect2(0, y0 - 0.4, ek.x, 0.8), Color(0, 0, 0, 0.5))
		for q in 5:
			var o: Dictionary = kisiler[q]
			var x0 := ek.x * (q + 0.5) / 5.0
			var p := Game.iso(o.v.x, o.v.y)
			var yer := Vector2(x0, y0 + 50.0)
			# zemin çizgileri kişiyle birlikte değil, dünyayla durur: ayak kayarsa çizgiye göre belli olur
			for n in range(-6, 7):
				for w in range(-3, 4):
					var z := Vector2(n * 8.0, w * 8.0) - Vector2(fposmod(p.x, 8.0), fposmod(p.y, 8.0))
					if absf(z.x) < 22.0 and absf(z.y) < 9.0:
						c.draw_rect(Rect2(yer + z - Vector2(0.5, 0.4), Vector2(1.0, 0.8)), Color(0.25, 0.32, 0.14, 0.75))
			var d: Vector2 = Game.iso_v(o.v.path[0]) - p
			var R = RE if r == 0 and RE != null else Rig
			var P: Dictionary = R.pose(o.tip, 0.0, o.v.af, o.v.ks) if r == 0 and RE != null else Rig.pose(o.tip, 0.0, o.v.af, o.v.ks, V.adim_boyu(o.v, d) / o.ciz)
			if o.tip == "elder":
				P.tool = 3.14
			R.draw(c, m.view.atlas2, m.view.SP, o.pre, P, yer, -1.0 if d.x < 0 else 1.0, o.ciz, Color.WHITE, o.esya, float(P.tool), {"yon": V.yon_bul(d)})
		c.draw_set_transform_matrix(Transform2D.IDENTITY)
		c.draw_string(ThemeDB.fallback_font, Vector2(3, y0 + 8), ("ÖNCE" if r == 0 else "SONRA") if sira == 2 else "", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color.WHITE)

func tara() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	var akis := float(a[0]) if a.size() > 0 else 1.0
	var kare := int(a[1]) if a.size() > 1 else 60
	var fd := OS.get_environment("FOTO")
	DirAccess.make_dir_recursive_absolute(fd)
	if OS.get_environment("ESKI") != "":
		RE = GDScript.new()
		RE.source_code = FileAccess.get_file_as_string(OS.get_environment("ESKI")).replace("class_name Rig", "")
		RE.reload()
	root.size = Vector2i(EN, BOY)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 4: await process_frame
	m.demo = true
	g = Game.new()
	g.akis = akis
	var s := sqrt(0.5)
	for e in [["walk", 1.7, 1.0, 1.0, Vector2(s, -s), "pm03", ""], ["walk", 1.7, 1.0, 1.0, Vector2(1, 0), "pf02", ""], ["walk", 1.7, 1.0, 1.0, Vector2(-1, 0), "pm06", ""], ["elder", 1.445, 0.8, 1.0, Vector2(s, -s), "pm08", "staff"], ["carry", 1.7, 1.0, 1.0, Vector2(s, -s), "pf05", "c_berry"]]:
		kisiler.append({"tip": e[0], "hiz": e[1], "k": e[2], "ciz": e[3], "pre": e[5], "esya": e[6], "v": {"x": 60.0, "y": 60.0, "an": 0.0, "face": 1, "af": 0.0, "path": [Vector2(60, 60) + (e[4] as Vector2) * 900.0]}})
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.content_scale_factor = 1.0
	var ust := CanvasLayer.new()
	ust.layer = 120
	root.add_child(ust)
	kat = Kat.new()
	kat.t = self
	kat.scale = Vector2.ONE * YAK
	ust.add_child(kat)
	m.process_mode = Node.PROCESS_MODE_DISABLED
	for n in kare + 40:
		for o in kisiler:
			g.step_path(o.v, akis / 60.0, o.hiz, o.k)
		if n < 40:
			continue
		kat.queue_redraw()
		await process_frame
		await process_frame
		var im: Image = root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if n == 40:
			var b := FileAccess.open(fd + "/boy.txt", FileAccess.WRITE)
			b.store_string("%d %d" % [im.get_width(), im.get_height()])
		var fl := FileAccess.open(fd + "/kare%04d.raw" % (n - 40), FileAccess.WRITE)
		fl.store_buffer(im.get_data())
		if (n - 40) % 5 == 0 and n < 80:
			im.save_png(fd + "/k%02d.png" % (n - 40))
	quit()
