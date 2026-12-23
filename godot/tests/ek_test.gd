extends "res://tests/bal_test.gd"
## Eklentilerin denge ölçümü: aynı tohumda "eski" oyuncu (yeni yapıları kullanmaz) ile "yeni" oyuncu (süs, elma, kovan,
## iskele, set, uzak sefer) karşılaştırılır. -- <gün> <tohum> <zorluk> <eski|yeni> [serbest]
var yeni := false
var hap_t := 0.0
var hap_n := 0
var ust := 0      # köyün ortalama keyfi 95'in üstünde olan gün
var sefer := {}
var sel_n := 0
var kr_n := 0
var su_alti := 0

func want_list() -> Array:
	var w := super()
	if not yeni:
		return w
	var pop := g.vil.size()
	if g.day > 25 and w.filter(func(k): return k in ["hut", "store", "field", "odunluk", "tower", "healer", "tailor", "otcu"]).is_empty():
		for k in ["oyun", "mesale", "ciceklik", "kutuk", "flama", "kafatasi", "iskele"]:
			if g.count(k) < 1:
				w.push_front(k)
		if g.count("bahce") < 1 + pop / 8:
			w.push_front("bahce")
		if g.count("ari") < 1 + pop / 20:
			w.push_front("ari")
	if Game.Sel.kalan(g) >= 0 and not Game.Sel.yapilar(g, Game.Sel.bolge(g)).is_empty():
		w.push_front("set")
	return w

func spot(k: String) -> Vector2i:
	if k == "set":
		var y := Game.Sel.yapilar(g, Game.Sel.bolge(g))
		for r in range(1, 4):
			for a in 16:
				var i: int = y[0].i + roundi(cos(a * TAU / 16.0) * r)
				var j: int = y[0].j + roundi(sin(a * TAU / 16.0) * r)
				if g.can_place(i, j, k):
					return Vector2i(i, j)
		return Vector2i(-1, -1)
	if k == "iskele":
		for sp in g.shore:
			if absi(sp.i - g.fire().i) < 24 and g.can_place(sp.i, sp.j, k):
				return Vector2i(sp.i, sp.j)
		return Vector2i(-1, -1)
	return super(k)

func player_day() -> void:
	super()
	var t := 0.0
	for v in g.vil:
		t += v.hap
	t /= maxf(1.0, g.vil.size())
	hap_t += t
	hap_n += 1
	if t >= 95.0:
		ust += 1
	if yeni and g.exped == null and g.day > 30 and g.season() != 3 and g.forecast().ok_food and g.adults().size() >= 8 and g.day % 12 == 0:
		var ys := Game.Sef.YER.keys().filter(func(y): return Game.Sef.acik(g, y))
		var y: String = ys[g.day / 12 % ys.size()]
		if g.start_exped(3, y) == "ok":
			sefer[y] = int(sefer.get(y, 0)) + 1

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[1]))
	g = Game.new()
	g.seed_override = int(a[1])
	g.fresh_game()
	g.diff = int(a[2])
	g.tut = -1
	yeni = a[3] == "yeni"
	g.age_free = "serbest" in a
	g.mgr = {"on": true, "f": "denge"}
	var last := -1
	var t0 := Time.get_ticks_msec()
	var ara := []
	g.toast.connect(func(m, _k):
		if m.begins_with("Akarsu taştı"): 
			sel_n += 1
			su_alti += g.bld.filter(func(b): return Game.Sel.suda(g, b.i, b.j)).size()
		if m.begins_with("Setler tuttu"): kr_n += 1
		if m.begins_with("Taşkın:"): ara.append("g%d %s" % [g.day, m]))
	while g.day < int(a[0]) and not g.over:
		g.update(0.1)
		if g.event != null:
			var gc: bool = str(g.event.get("id", "")) == "gocmen" and not g.forecast().ok_food
			g.resolve_event(2 if gc else (g.day % 2 if g.event.o.size() > 1 and str(g.event.id) == "sefer_k" else 0))
		if g.day != last:
			last = g.day
			player_day()
			if Game.Saga.git_neden(g) == "":
				Game.Saga.git(g)
			if g.day % 20 == 0:
				ara.append("g%d k%d ham%d çeşit%d bekl%d olay%d keyif%d" % [g.day, g.vil.size(), g.hap_ham, g.cesit, g.beklenti(), g.mood_bonus(), roundi(g.vil.reduce(func(t, v): return t + v.hap, 0.0) / maxi(1, g.vil.size()))])
	print("z%d t%s %s | gün %d köylü %d (en çok %d) çağ %d keyif %.0f (95+ %d gün) ölüm %d %s | bilgi %d buluş %d kültür %d hikâye %d | yiy %d bal %d | taşkın %d (su altında %d) set tuttu %d sefer %s | %.0f sn%s" % [g.diff, a[1], a[3], g.day, g.vil.size(), g.stats.get("maxpop", 0), g.age, hap_t / maxf(1, hap_n), ust, g.stats.get("deaths", 0), str(g.stats.get("dc", {})), g.kp, g.tech.size(), int(g.cult), g.saga.done.size(), g.yiyecek(), g.st.bl, sel_n, su_alti, kr_n, str(sefer), (Time.get_ticks_msec() - t0) / 1000.0, " DAĞILDI" if g.over else ""])
	print("   ", ara)
	quit()
