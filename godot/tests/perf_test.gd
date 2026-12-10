extends SceneTree
## Büyük köy performans testi: 80 köylüyle simülasyonun kare başına maliyeti.
func _init() -> void:
	var g := Game.new()
	g.fresh_game()
	g.diff = 2
	var c := Game.N / 2
	g.st.w = 2000
	g.st.s = 2000
	g.st.f = 3000
	for n in 20:
		for dx in range(-12, 12):
			var b = g.place("hut", c + dx, c - 6 - n % 6 * 2 + (n / 6) * 14)
			if b != null:
				b.done = true
				break
	for k in 75:
		g.add_vil(c + 0.5 + randf() * 4 - 2, c + 0.5 + randf() * 4 - 2)
	g.want = {"wood": 25, "stone": 15, "gather": 20, "farm": 0, "hunt": 0, "fish": 0, "potter": 0, "tool": 0, "tailor": 0, "heal": 0, "herd": 0, "guard": 0}
	g.assign_roles()
	var parts := {"vil": 0, "deer": 0, "wolves": 0, "wild": 0, "rest": 0, "decide": 0}
	for k in 600:
		var a0 := Time.get_ticks_usec()
		for v in g.vil.duplicate():
			g.update_v(v, 0.05)
		var a1 := Time.get_ticks_usec()
		g.update_deer(0.05)
		var a2 := Time.get_ticks_usec()
		g.update_wolves(0.05)
		var a3 := Time.get_ticks_usec()
		g.update_wild(0.05)
		var a4 := Time.get_ticks_usec()
		parts.vil += a1 - a0
		parts.deer += a2 - a1
		parts.wolves += a3 - a2
		parts.wild += a4 - a3
		g.t += 0.05
	var dc := 0
	var a5 := Time.get_ticks_usec()
	for v in g.vil:
		if v.job == null:
			pass
	for k in 200:
		var v = g.vil[k % g.vil.size()]
		g.release(v)
		v.job = null
		v.path = []
		g.decide(v)
		dc += 1
	parts.decide = Time.get_ticks_usec() - a5
	print("parçalar (ms toplam/600 adım): ", parts, " decide başına ms ", parts.decide / 200000.0)
	var t0 := Time.get_ticks_usec()
	var worst := 0
	for k in 2000:
		var a := Time.get_ticks_usec()
		g.update(0.05)
		worst = maxi(worst, Time.get_ticks_usec() - a)
	var avg := (Time.get_ticks_usec() - t0) / 2000.0
	print("köylü %d · ortalama %.2f ms · en kötü %.1f ms (her adım 0.05 sn oyun zamanı)" % [g.vil.size(), avg / 1000.0, worst / 1000.0])
	quit()
