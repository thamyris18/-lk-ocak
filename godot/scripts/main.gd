extends Node2D
## Ana sahne: oyunu kurar, kamerayı ve dokunmatik girişi yönetir, gece-gündüz ışığını ve kaydı yapar.

const SAVE := "user://ilk-ocak.json"
var g := Game.new()
var ground: Node2D
var view: Node2D
var ui: CanvasLayer
var cam: Camera2D
var light: CanvasModulate
var touches := {}
var pinch_d := 0.0
var pinch_z := 1.0
var down_pos := Vector2.ZERO
var pressed := false
var moved := false
var save_t := 10.0
var hud_t := 0.0
var demo := false

func _ready() -> void:
	ground = Node2D.new()
	ground.set_script(load("res://scripts/ground.gd"))
	ground.g = g
	add_child(ground)
	view = Node2D.new()
	view.set_script(load("res://scripts/world_view.gd"))
	view.g = g
	add_child(view)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	light = CanvasModulate.new()
	add_child(light)
	var wl := CanvasLayer.new()
	wl.layer = 1
	var wx := Node2D.new()
	wx.set_script(load("res://scripts/weather.gd"))
	wx.g = g
	wl.add_child(wx)
	add_child(wl)
	ui = CanvasLayer.new()
	ui.set_script(load("res://scripts/ui.gd"))
	ui.layer = 2
	ui.g = g
	ui.main = self
	add_child(ui)
	g.toast.connect(ui.show_toast)
	g.jobs_changed.connect(ui.render_jobs)
	ui.build_chosen.connect(func(k): set_mode(k); view.sel = null)
	ui.new_game.connect(new_game)
	if not _load():
		_start_fresh()
		ui.show_toast("Kabilen ocağın başında toplandı. İlk iş: yeni bir kulübe.", false)
		get_tree().create_timer(1.8).timeout.connect(func(): ui.show_toast("İşçiler düğmesinden köylülere iş ver.", false))
	else:
		ui.show_toast("Kaldığın yerden devam ediyorsun.", false)
	if OS.has_feature("web") and str(JavaScriptBridge.eval("location.hash")) == "#demo":
		_demo()
	ui._sync_speed()
	ui.render_jobs()

## deneme kipi (adres sonuna #demo): kayıt yapılmaz, hayvanlar ve yeni binalar ocağın yanına konur
func _demo() -> void:
	demo = true
	_start_fresh()
	var c := Game.N / 2
	g.kp = 30
	for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar", "kopek", "age1", "evcil"]:
		g.research(k)
	g.st.w = 400
	g.st.s = 200
	var spots := [[c - 3, c + 1, "workshop"], [c - 3, c - 2, "tailor"], [c + 1, c + 3, "rack"], [c - 1, c + 4, "healer"], [c + 4, c + 2, "totem"], [c + 3, c - 4, "pen"], [c + 5, c - 1, "lodge"]]
	for e in spots:
		for d in 4:
			if g.can_place(e[0] + d, e[1], e[2]):
				var b = g.place(e[2], e[0] + d, e[1])
				b.done = true
				g.built(b)
				break
	var x0 := c + 0.5
	var y0 := c + 0.5
	for e in [["mammoth", 6, 2], ["rhino", 2, 6], ["goat", -5, 3], ["sheep", -4, 5], ["boar", 4, -5]]:
		g.wild.append(g._wild(e[0], x0 + e[1], y0 + e[2]))
	g.spawn_bear()
	if not g.bears.is_empty():
		g.bears[0].x = x0 - 6
		g.bears[0].y = y0 - 2
	g.t = (g.day + 0.4) * Game.DAY
	g.spawn_raid()
	for k in g.raiders.size():
		g.raiders[k].x = x0 + 2 + k * 0.7
		g.raiders[k].y = y0 - 6 + k * 0.3
	for d in range(-4, 5):
		var rb = g.place("road", c + d, c + 2) if g.can_place(c + d, c + 2, "road") else null
		if rb != null:
			rb.done = true
	for d in range(1, 8):
		g.wear[(c - 1) * Game.N + c + d] = 60
	var tr = g.res.filter(func(o): return o.k == "tree" and o.amt > 0)
	tr.sort_custom(func(a, b): return g.d2(a.i, a.j, c, c) < g.d2(b.i, b.j, c, c))
	tr[0].pri = true
	g.vil[1].sick = 1
	g.vil[2].cold = true
	g.speed = 0
	cam.position = Game.iso(x0, y0)
	cam.zoom = Vector2.ONE * 1.1
	ground.refresh()

func _start_fresh() -> void:
	g.fresh_game()
	ground.refresh()
	cam.position = Game.iso(Game.N / 2.0, Game.N / 2.0) + Vector2(0, 16)
	cam.zoom = Vector2.ONE * 1.35

func new_game() -> void:
	DirAccess.remove_absolute(SAVE)
	_start_fresh()
	set_mode("")
	view.sel = null
	ui.open_sheet(null)
	ui._sync_speed()
	ui.show_toast("Kabilen ocağın başında toplandı. İlk iş: yeni bir kulübe.", false)

func set_mode(k: String) -> void:
	view.mode = k
	var h := ""
	if k == "goto":
		h = "Gideceği yere dokun"
	elif k == "move":
		h = "Yeni yere dokun"
	elif k == "road":
		h = "Patika için karelere art arda dokun"
	elif k == "fish":
		h = "Su kenarında bir kareye dokun"
	elif k == "fence":
		h = "Çit için karelere art arda dokun"
	elif k != "":
		h = "%s için bir kareye dokun" % Game.BD[k].name
	ui.set_hint(h)

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if not g.over and g.speed > 0 and not ui.turn.visible:
		var s := dt * g.speed
		while s > 0:
			var h := minf(s, 0.05)
			g.update(h)
			s -= h
			if g.over:
				break
	var f = view.follow
	if f != null:
		if g.vil.has(f):
			cam.position = cam.position.lerp(Game.iso(f.x, f.y) - Vector2(0, 14), minf(1.0, dt * 5))
		else:
			view.follow = null
	_light()
	hud_t -= dt
	if hud_t <= 0:
		hud_t = 0.2
		ui.refresh()
	save_t -= dt
	if save_t <= 0:
		save_t = 10.0
		save_game()

func _light() -> void:
	var f := g.day_frac()
	var l := 0.5 - 0.5 * cos(f * TAU)
	var dark := clampf((0.42 - l) / 0.32, 0, 1)
	var c := Color.WHITE.lerp(Color(0.32, 0.36, 0.58), dark * 0.62)
	var gh := maxf(0, 1 - absf(f - 0.2) / 0.09) + maxf(0, 1 - absf(f - 0.79) / 0.09)
	if gh > 0:
		c = c.lerp(Color(1, 0.75, 0.55), 0.18 * minf(1, gh))
	light.color = c

# ---------------- giriş ----------------
func _to_world(p: Vector2) -> Vector2:
	return get_viewport().get_canvas_transform().affine_inverse() * p

func _tile_at(p: Vector2) -> Vector2:
	var w := _to_world(p)
	return Vector2((w.x / 32.0 + w.y / 16.0) / 2.0, (w.y / 16.0 - w.x / 32.0) / 2.0)

func _clamp_cam() -> void:
	var z := clampf(cam.zoom.x, 0.3, 2.4)
	cam.zoom = Vector2(z, z)
	cam.position.x = clampf(cam.position.x, -Game.N * 32, Game.N * 32)
	cam.position.y = clampf(cam.position.y, 0, Game.N * 32)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			touches[e.index] = e.position
		else:
			touches.erase(e.index)
		if touches.size() == 2:
			var ps := touches.values()
			pinch_d = maxf(1, ps[0].distance_to(ps[1]))
			pinch_z = cam.zoom.x
			moved = true
	elif e is InputEventScreenDrag:
		touches[e.index] = e.position
		if touches.size() == 2:
			var ps := touches.values()
			cam.zoom = Vector2.ONE * pinch_z * ps[0].distance_to(ps[1]) / pinch_d
			_clamp_cam()
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				pressed = true
				moved = touches.size() > 1
				down_pos = e.position
			else:
				if pressed and not moved:
					_tap(e.position)
				pressed = false
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP and e.pressed:
			cam.zoom *= 1.1
			_clamp_cam()
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN and e.pressed:
			cam.zoom /= 1.1
			_clamp_cam()
	elif e is InputEventMouseMotion:
		if view.mode != "":
			var t := _tile_at(e.position)
			view.hover = Vector2i(floori(t.x), floori(t.y))
		if pressed and touches.size() < 2:
			if e.position.distance_to(down_pos) > 8:
				moved = true
			if moved:
				view.follow = null
				cam.position -= e.relative / cam.zoom
				_clamp_cam()

func _tap(p: Vector2) -> void:
	if ui.any_sheet():
		ui.open_sheet(null)
		return
	var t := _tile_at(p)
	var i := floori(t.x)
	var j := floori(t.y)
	if view.mode == "goto":
		if view.sel != null and view.sel.has("hunger") and g.vil.has(view.sel):
			g.send_to(view.sel, i, j)
		set_mode("")
		return
	if view.mode == "move":
		if view.sel == null or not g.bld.has(view.sel) or g.move_bld(view.sel, i, j):
			set_mode("")
		return
	if view.mode != "":
		var b = g.place(view.mode, i, j)
		if view.mode == "fence" or view.mode == "road":
			if not g.afford(view.mode):
				ui.show_toast("Odun bitti, çit çizimi durdu." if view.mode == "fence" else "Taş bitti, patika çizimi durdu.", false)
				set_mode("")
		elif b != null:
			view.sel = b
			set_mode("")
		return
	var w := _to_world(p)
	var best = null
	var bd := 18.0 * 18.0
	for v in g.vil:
		if v.hidden:
			continue
		var q: Vector2 = Game.iso(v.x, v.y) - Vector2(0, 14)
		if q.distance_squared_to(w) < bd:
			bd = q.distance_squared_to(w)
			best = v
	if best != null:
		view.sel = best
		return
	if g.inb(i, j):
		if g.bld_at[j * Game.N + i] != null:
			view.sel = g.bld_at[j * Game.N + i]
			return
		if g.res_at[j * Game.N + i] != null:
			view.sel = g.res_at[j * Game.N + i]
			return
	for o in g.res:
		var q := Game.iso(o.i + 0.5, o.j + 0.5)
		if absf(q.x - w.x) < 14 and w.y < q.y and w.y > q.y - 40:
			view.sel = o
			return
	view.sel = null

# ---------------- kayıt ----------------
func save_game() -> void:
	if demo:
		return
	if g.over or g.vil.is_empty():
		return
	var d := g.ser()
	d.cam = [cam.position.x, cam.position.y, cam.zoom.x]
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))

func _load() -> bool:
	if not FileAccess.file_exists(SAVE):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if typeof(d) != TYPE_DICTIONARY or not g.load_data(d):
		return false
	ground.refresh()
	if d.has("cam"):
		cam.position = Vector2(d.cam[0], d.cam[1])
		cam.zoom = Vector2.ONE * d.cam[2]
	return true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()


func jump_to(x: float, y: float) -> void:
	view.follow = null
	cam.position = Game.iso(x, y)
	_clamp_cam()
