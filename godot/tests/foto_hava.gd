extends SceneTree
const Kayit := preload("res://scripts/kayit.gd")
var m; var g; var FD := ""; var FL: FileAccess; var n := 0
func bekle(k := 2) -> void:
	for i in k: await process_frame
func _init() -> void: tara()
func tara() -> void:
	await process_frame
	root.size = Vector2i(2000, 1200)
	FD = OS.get_environment("FOTO"); DirAccess.make_dir_recursive_absolute(FD)
	FL = FileAccess.open(FD + "/liste.txt", FileAccess.WRITE)
	var par := OS.get_cmdline_user_args()
	Kayit.yaz("user://ilk-ocak.json", FileAccess.get_file_as_string(par[0]))
	m = load("res://main.tscn").instantiate(); root.add_child(m)
	await bekle(4)
	g = m.g; g.speed = 0
	for c in m.get_children():
		if c is CanvasLayer:
			for h in c.get_children():
				if h is Control and h != m.post: h.visible = false
	g.event = null
	for ad in par.slice(1):
		var p := ad.split(",")   # hava, mevsim, saat, yakınlık, dx, dy
		g.day = Game.SDAYS * int(p[1]) + 2 + Game.SDAYS * 4 * 20
		g.t = (g.day + float(p[2])) * Game.DAY
		g.snow = 1.0 if int(p[1]) == 3 else 0.0
		g.wet = 1.0 if p[0] == "rain" else 0.0
		g.weather = null if p[0] == "yok" or p[0] == "sel" else {"k": p[0], "until": g.day + 3}
		if p[0] == "sel":
			g.sel = {"at": g.day - 1, "z": true, "k": Game.Sel.bolge(g).keys()}; Game.Sel.kur(g)
		m.ground.refresh()
		var f: Dictionary = g.fire()
		for z in 2:
			m.cam.zoom = Vector2.ONE * float(p[3]); m.cam.position = Game.iso(f.i + float(p[4]), f.j + float(p[5]))
			await bekle(7 if z == 0 else 2)
		var im: Image = root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8); im.save_jpg(FD + "/%04d.jpg" % n, 0.92)
		FL.store_line("%04d\t%s" % [n, ad]); FL.flush(); n += 1
	quit()
