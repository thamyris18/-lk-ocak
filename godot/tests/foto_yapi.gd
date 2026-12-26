extends SceneTree
## bütün yapılar yan yana: çağ × mevsim × gece × yarım/tam
const Kayit := preload("res://scripts/kayit.gd")
var m; var g; var ui; var FD := ""; var FL: FileAccess; var n := 0
var kat: Node2D
var adlar := []
class Yaz extends Node2D:
	var t
	func _draw():
		for a in t.adlar:
			draw_string_outline(ThemeDB.fallback_font, a[0], a[1], HORIZONTAL_ALIGNMENT_CENTER, 90, 9, 3, Color.BLACK)
			draw_string(ThemeDB.fallback_font, a[0], a[1], HORIZONTAL_ALIGNMENT_CENTER, 90, 9, Color.WHITE)
func bekle(k := 2) -> void:
	for i in k: await process_frame
func _init() -> void: tara()
func temiz(ci: int, cj: int, r: int) -> void:
	for j in range(cj - r, cj + r):
		for i in range(ci - r, ci + r):
			if g.inb(i, j):
				var q: int = j * g.N + i
				var tl: Dictionary = g.tiles[q]
				tl.t = "g"; tl.erase("hl"); tl.erase("fr")
				g.res_at[q] = null
				g.bld_at[q] = null
func koy(k: String, i: int, j: int, done := true) -> Dictionary:
	var b: Dictionary = g.add_bld(k, i, j, done)
	return b
func cek(ad: String) -> void:
	kat.queue_redraw()
	m.view.queue_redraw()
	await bekle(4)
	var im: Image = root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(FD + "/%04d.jpg" % n, 0.92)
	FL.store_line("%04d\t%s" % [n, ad]); FL.flush(); n += 1
var orta := Vector2.ZERO
var c0 := Vector2i.ZERO
func kur() -> void:
	await process_frame
	root.size = Vector2i(2000, 1200)
	FD = OS.get_environment("FOTO"); DirAccess.make_dir_recursive_absolute(FD)
	FL = FileAccess.open(FD + "/liste.txt", FileAccess.WRITE)
	Kayit.yaz("user://ilk-ocak.json", FileAccess.get_file_as_string(OS.get_environment("KAYIT") if OS.get_environment("KAYIT") != "" else "res://tests/eski_kayit.json"))
	m = load("res://main.tscn").instantiate(); root.add_child(m)
	await bekle(4)
	g = m.g; ui = m.ui; g.speed = 0
	for c in m.get_children():
		if c is CanvasLayer: 
			for h in c.get_children():
				if h is Control and h != m.post: h.visible = false
	g.seen.fill(1); g.fog_full = true; g.weather = null; g.event = null; g.wet = 0.0
	g.deer.clear(); g.herds.clear(); g.wolves.clear(); g.bears = []; g.raiders = []; g.trader = null
	g.vil.clear()
	var N: int = g.N
	c0 = Vector2i(N / 2, N / 2)
	temiz(c0.x, c0.y, 34)
	g.zones.clear()
	kat = Yaz.new(); kat.t = self; kat.z_index = 4000; m.add_child(kat)
	m.cam.zoom = Vector2.ONE * 1.75
	orta = Game.iso(c0.x + 0.5, c0.y + 0.5) + Vector2(0, -8)
func tara() -> void:
	await kur()
	var ks: Array = Game.BD.keys().filter(func(k): return k not in ["fire", "field", "road", "kopru", "iskele", "wall", "swall", "fence", "kapi"])
	ks.append_array(["hut:2", "store:2", "rack:2"])
	ks.push_front("fire")
	var yer := []
	var idx := 0
	# ekranda düzgün ızgara: (i-j) sütun, (i+j) satır
	for sat in 7:
		for sut in 6:
			var a: int = (sut * 2 - 5) * 2   # i-j = 4 → 128 px
			var bb: int = (sat - 3) * 6      # i+j = 6 → 96 px
			yer.append(Vector2i(c0.x + (bb + a) / 2, c0.y + (bb - a) / 2))
	print(ks.size(), " yapı ", yer.size(), " yer")
	m.cam.zoom = Vector2.ONE * 1.75
	m.set_process(true)
	var dongu := OS.get_cmdline_user_args()
	for ad in dongu:
		# "çağ,mevsim,gece,yarım" ör. 0,0,0,100
		var p := ad.split(",")
		g.bld.clear(); g.bld_at.fill(null); adlar.clear()
		g.age = int(p[0])
		g.day = Game.SDAYS * int(p[1]) + 4 + Game.SDAYS * 4
		g.t = (g.day + (0.95 if p[2] == "1" else 0.4)) * Game.DAY
		g.snow = 1.0 if int(p[1]) == 3 else 0.0
		g.st.yk = 500
		for x in ks.size():
			var kk: String = ks[x]
			var k := kk.get_slice(":", 0)
			var b := koy(k, yer[x].x, yer[x].y, k == "fire" or p[3] == "100")
			if kk.contains(":"): b.lv = 2
			if not b.done: b.prog = g.work_of(b) * int(p[3]) / 100.0
			if k == "ari" : b.bal = 3.0
			if k == "bahce": b.g = 2.0
			adlar.append([Game.iso(yer[x].x + 0.5, yer[x].y + 0.5) + Vector2(-45, 26), kk])
		g._onbellek_sil(); m.ground.refresh()
		m.cam.position = orta
		await bekle(14)
		m.cam.position = orta; m.cam.zoom = Vector2.ONE * 1.75
		await cek(ad)
	if OS.get_environment("KAT") != "":
		var G = m.ground
		G.gmat[0].set_shader_parameter("guc", 0.0)
		await cek("ayrıntısız")
		G.gmat[0].set_shader_parameter("guc", 1.0)
		for pp in [2, 1, 3]:
			for c in G.chunks:
				c.visible = c.pass_i != pp
			await cek("geçiş yok %d" % pp)
		G.gmat[0].set_shader_parameter("guc", 0.0)
		await cek("yalnız taban")
	quit()
