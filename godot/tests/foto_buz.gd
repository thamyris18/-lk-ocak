extends SceneTree
const Game := preload("res://scripts/game.gd")
## Buz balıkçılığı (#demobuz) saniye saniye: FOTO=<klasör> xvfb-run … godot … -s tests/foto_buz.gd -- <kare> <saniye arası> [yakınlık] [hız]
func _init() -> void: tara()
func tara() -> void:
	await process_frame
	root.size = Vector2i(1688, 780)
	var FD := OS.get_environment("FOTO"); DirAccess.make_dir_recursive_absolute(FD)
	var par := OS.get_cmdline_user_args()
	var sah := OS.get_environment("SAHNE")   # başka sahne: #demoiskelekis
	OS.set_environment("ILKOCAK_DENEME", sah if sah != "" else "#demobuz")
	var m = load("res://main.tscn").instantiate(); root.add_child(m)
	for i in 6: await process_frame
	m.ui.visible = OS.has_environment("ARAYUZ")
	m.g.speed = 0
	for q in int(par[0]):
		if par.size() > 2: m.cam.zoom = Vector2.ONE * float(par[2])
		if OS.has_environment("YASLI"):   # bırakılmış delikler: kapanma evreleri
			var y := 0
			for d in m.g.delik.values():
				d.t = m.g.t - Game.Buz.SURE * [0.2, 0.5, 0.8][y % 3]
				y += 1
		for i in 4: await process_frame
		if par.size() > 4 and q == 0:   # ilk kareye dek ileri sar
			for z in int(float(par[4]) / 0.05): m.g.update(0.05)
		if par.size() > 3: print("gd: ", q, " ", m.g.vil.filter(func(v): return v.role in ["fish", "water"]).map(func(v): return [v.name, v.job.type if v.job else "-", v.job.get("ph", "") if v.job else "", v.carry]))
		root.get_texture().get_image().save_png(FD + "/%02d.png" % q)
		for z in int(float(par[1]) / 0.05):
			m.g.update(0.05)
			if OS.has_environment("INCE") and z % 4 == 3:   # izler için kare kare
				m.iz.bek = 0.0
				await process_frame
	quit()
