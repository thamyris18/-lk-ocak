extends SceneTree
## akin_olc.gd -- <kayıt> <ilk tohum> <adet> : aynı köye aynı akın; ölen, yaralanan, öldürülen, çalınan, süre
func _init() -> void:
	olc()
func olc() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	DirAccess.copy_absolute(a[0], ProjectSettings.globalize_path("user://film.json"))
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	for q in 3:
		await process_frame
	m.set_process(false)
	for k in int(a[2]):
		m._load("user://film.json")
		var g = m.g
		g.tut = -1
		seed(int(a[1]) + k)
		g.speed = 1
		g.raiders.clear()
		g.wolves.clear()
		g.bears.clear()
		for q in 20:
			g.update(0.1)
			if g.event != null:
				g.resolve_event(0)
		g.raiders.clear()
		var n0: int = g.vil.size()
		g.alarm = a.size() > 3
		g.spawn_raid()
		var n: int = g.raiders.size()
		var hp0 := 0.0
		var ids := {}
		for v in g.vil:
			hp0 += v.hp
			ids[v.id] = v.hp
		var t := 0.0
		while t < 200.0 and not g.raiders.is_empty():
			g.update(0.1)
			t += 0.1
			if g.event != null:
				g.resolve_event(0)
		var yara := 0.0
		var kalan := {}
		for v in g.vil:
			kalan[v.id] = 1
			if ids.has(v.id):
				yara += maxf(0.0, ids[v.id] - v.hp)
		var olen := 0
		for i in ids:
			if not kalan.has(i):
				olen += 1
		print("AKIN %d kişi %d akıncı %d ölen %d yara %d öldürülen %d çaldı %d süre %d" % [int(a[1]) + k, n0, n, olen, int(yara), g.raid_killed, int(g.raid_stole), int(t)])
	quit()
