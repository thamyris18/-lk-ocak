extends SceneTree
## ağaçlı kareye kurma: oyuncunun yolundan (hayalet, Kur) geçer, aşamaların ekranını çeker. FOTO=<klasör>
var m; var g; var FD := ""
func bekle(k := 3) -> void:
	for i in k: await process_frame
func cek(ad: String) -> void:
	m.view.queue_redraw()
	await bekle(5)
	root.get_texture().get_image().save_png(FD + "/" + ad + ".png")
	print("foto ", ad)
func _init() -> void: tara()
func tara() -> void:
	await process_frame
	root.size = Vector2i(1560, 720)
	FD = OS.get_environment("FOTO")
	DirAccess.make_dir_recursive_absolute(FD)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await bekle(5)
	m.demo = true   # kayıt yazılmasın
	m._start_fresh(1, false)
	g = m.g
	await bekle(5)
	if m.ui.get("acilis") != null: m.ui.acilis.visible = false
	print("başlangıç hızı: ", g.speed, " düğme: ", m.ui.hiz_b.text)
	g.st.w = 200
	g.st.s = 100
	var c := Vector2(g.fire().i, g.fire().j)
	var o = null
	for r in g.res:
		if r.k == "tree" and r.amt > 0 and g.can_place(r.i, r.j, "hut", true):
			var d := Vector2(r.i, r.j).distance_to(c)
			if d > 4.0 and (o == null or d < Vector2(o.i, o.j).distance_to(c)): o = r
	print("ağaç ", o.i, ",", o.j)
	m.cam.zoom = Vector2.ONE * 2.4
	m.cam.position = Game.iso(o.i + 0.5, o.j + 0.5)
	await cek("0-once")
	m.set_mode("hut")
	m.mouse_hover = false
	m.cam.position = Game.iso(o.i + 0.5, o.j + 0.5)
	m.view.hover = Vector2i(o.i, o.j)
	m._sync_ghost()
	print("Kur düğmesi: ", m.ui.hint_ok.text, " açık: ", not m.ui.hint_ok.disabled)
	await cek("1-hayalet")
	m.confirm_place()
	var b = g.bld_at[o.j * Game.N + o.i]
	print("kondu: ", b != null)
	await cek("2-kondu")
	m.view.sel = null
	g.prio.build = 2
	var a := {"kes": false, "kur": false}
	for n in 24000:
		g.event = null
		g.wolves = []
		g.st.f = 200
		g.st.wa = 100
		g.update(0.05)
		if not a.kes and g.vil.any(func(v): return v.job != null and v.job.type == "gather" and is_same(v.job.node, o) and v.job.ph == "work"):
			a.kes = true
			m.cam.position = Game.iso(o.i + 0.5, o.j + 0.5)
			await cek("3-kesiyor")
		if not a.kur and b.prog > g.work_of(b) * 0.4:
			a.kur = true
			m.cam.position = Game.iso(o.i + 0.5, o.j + 0.5)
			await cek("4-kuruyor")
		if b.done: break
	print("bitti: ", b.done)
	m.cam.position = Game.iso(o.i + 0.5, o.j + 0.5)
	await cek("5-bitti")
	quit()
