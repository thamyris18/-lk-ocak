extends SceneTree
## Ekransız simülasyon testi: godot --headless --path godot --script res://tests/sim_test.gd

func _init() -> void:
	var g := Game.new()
	var log := []
	g.toast.connect(func(m, w): log.append(m))
	g.fresh_game()
	var c := Game.N / 2
	g.st.w = 300
	g.st.s = 100
	var placed := {}
	for k in ["lodge", "fish", "pottery", "store", "field"]:
		for r in range(3, 14):
			if placed.has(k):
				break
			for a in 24:
				var i := c + roundi(cos(a * 0.26) * r)
				var j := c + roundi(sin(a * 0.26) * r)
				if g.can_place(i, j, k):
					var b = g.place(k, i, j)
					b.done = true
					placed[k] = [i, j]
					break
	print("binalar: ", placed)
	g.assign_roles()
	g.want = {"wood": 1, "stone": 0, "gather": 0, "farm": 0, "hunt": 2, "fish": 1, "potter": 1}
	g.assign_roles()
	print("roller: ", g.vil.map(func(v): return v.role))
	var f0: int = g.st.f
	for step in 6000:  # 300 saniye = 10 gün
		g.update(0.05)
		if g.over:
			break
	print("gün ", g.day, " köylü ", g.vil.size(), " yiyecek ", g.st.f, " çömlek ", g.st.p, " geyik ", g.deer.size(), " hava ", g.weather)
	# gece kurt saldırısı
	g.t = (g.day + 0.86) * Game.DAY
	g.spawn_wolves(3)
	var trace := []
	for step in 1200:
		g.update(0.05)
		if step % 100 == 0:
			trace.append("%dk/%dv" % [g.wolves.size(), g.vil.size()])
	print("kurt: ", " ".join(trace))
	var d := g.ser()
	var g2 := Game.new()
	print("kayıt-yükleme: ", g2.load_data(JSON.parse_string(JSON.stringify(d))), " köylü ", g2.vil.size(), " geyik ", g2.deer.size())
	print("ilkler: ", g.first.keys())
	print("son bildirimler: ", log.slice(-8))
	quit()
