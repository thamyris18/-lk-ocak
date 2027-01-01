extends SceneTree
const Game := preload("res://scripts/game.gd")
## Aynı yerler dört mevsimde (ağaç, kaya, zemin, kıyı): FOTO=<klasör> DIL=tr xvfb-run … godot … -s tests/foto_mevsim.gd -- [yakınlık] [mevsimler, ör. 0123] [yer sayısı] [arayüz 1]
## Yerler: 0 ormanın sık yeri, 1 kayalık, 2 kamışlı kıyı, 3 ocak, 4 aşı boyası ocağı, 5 tuz kaynağı
func _init() -> void: tara()
func tara() -> void:
	await process_frame
	root.size = Vector2i(1688, 780)
	var FD := OS.get_environment("FOTO"); DirAccess.make_dir_recursive_absolute(FD)
	var par := OS.get_cmdline_user_args()
	OS.set_environment("ILKOCAK_DENEME", "#demobuz")
	var m = load("res://main.tscn").instantiate(); root.add_child(m)
	for i in 6: await process_frame
	m.ui.visible = par.size() > 3
	var g = m.g
	g.speed = 0
	g.seen.fill(1)
	g.tut = -1
	g.event = null
	g.raiders = []
	g.delik = {}
	for o in g.res: o.erase("burn")
	var sik := func(L: Array, r: float) -> Vector2:
		var en := Vector2(Game.N / 2.0, Game.N / 2.0)
		var e := -1
		for n in range(0, L.size(), maxi(1, L.size() / 160)):
			var c: int = L.filter(func(q): return absf(q.i - L[n].i) < r and absf(q.j - L[n].j) < r).size()
			if c > e and L[n].i > 12 and L[n].j > 12 and L[n].i < Game.N - 12 and L[n].j < Game.N - 12:
				e = c
				en = Vector2(L[n].i, L[n].j)
		return en
	var Y := [sik.call(g.res_k.tree, 5.0), sik.call(g.res_k.rock.filter(func(q): return not g.T(q.i, q.j).get("hl", false)), 7.0), sik.call(g.shore, 4.0), Vector2(g.fire().i, g.fire().j)]
	for sp in g.specs:
		if sp.spk == "ochre": Y.append(Vector2(sp.i, sp.j))
	for sp in g.specs:
		if sp.spk == "salt": Y.append(Vector2(sp.i, sp.j))
	for s in (par[1] if par.size() > 1 else "0123"):
		g.day = Game.SDAYS * int(s) + 2
		g.t = g.day * Game.DAY + Game.DAY * 0.4
		g.snow = 1.0 if s == "3" else 0.0
		for n in mini(Y.size(), int(par[2]) if par.size() > 2 else 9):
			m.cam.position = Game.iso(Y[n].x, Y[n].y)
			m.cam.zoom = Vector2.ONE * (float(par[0]) if par.size() > 0 else 1.6)
			for i in 5: await process_frame
			root.get_texture().get_image().save_png(FD + "/%d-%s.png" % [n, s])
	quit()
