extends SceneTree
func _init():
	var bad := 0
	for r in 30:
		var g := Game.new()
		g.fresh_game()
		var c := Game.N / 2
		g.st.w = 100
		g.st.s = 100
		var h = null
		for dx in range(3, 12):
			h = g.place("hut", c + dx, c + 4)
			if h != null:
				break
		h.done = true
		var w0: int = g.st.w
		var moved := false
		for dx in range(3, 12):
			if g.move_bld(h, c + dx, c + 7):
				moved = true
				break
		g.demolish(h)
		if not (moved and g.st.w - w0 == Game.BD.hut.cost.w / 2):
			bad += 1
			print("moved=", moved, " w0=", w0, " w=", g.st.w, " cap=", g.scap())
	print("bad ", bad)
	quit()
