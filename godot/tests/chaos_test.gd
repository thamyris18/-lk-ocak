extends SceneTree
## Zorlama testi: farklı tohum, zorluk ve harita türlerinde oyunu uzun süre rastgele oynatır.
## Rastgele araştırma, bina, rol, olay seçimi, ritüel, sefer, izci; ara ara kaydedip yeniden yükler.
## Değişmezleri denetler (eksi kaynak, NaN, harita dışı köylü, takılan iş). Çalıştır:
## godot --headless --path godot --script res://tests/chaos_test.gd [-- gün oyun_sayısı [ilk_tohum]]

const ADIM := 0.1   # 3× akıştaki benzetim adımı (main.gd)

var g: Game
var bad := []
var rng := RandomNumberGenerator.new()
var stuck := {}   # köylü id → [konum, iş türü, aynı kalınan adım]

func note(s: String) -> void:
	if bad.size() < 60 and not bad.has(s):
		bad.append(s)
		print("  ! ", s)

func check(tag: String) -> void:
	for r in g.st:
		var x = g.st[r]
		if typeof(x) == TYPE_FLOAT and is_nan(x):
			note("%s NaN kaynak %s" % [tag, r])
		elif x < -0.01:
			note("%s eksi kaynak %s=%s" % [tag, r, x])
	var kar := 0   # yapı kareleri ile kare tablosu tutuyor mu
	for b in g.bld:
		for c in g.bld_cells(b):
			kar += 1
			if not is_same(g.bld_at[c.y * Game.N + c.x], b):
				note("%s yapı karesi bozuk %s (%d,%d)" % [tag, b.k, c.x, c.y])
	var dolu := 0
	for b in g.bld_at:
		if b != null:
			dolu += 1
	if dolu != kar:
		note("%s boşta kalan yapı karesi: %d kare, %d yapı karesi" % [tag, dolu, kar])
	for v in g.vil:
		if is_nan(v.x) or is_nan(v.y) or v.x < 0 or v.y < 0 or v.x > Game.N or v.y > Game.N:
			note("%s harita dışı köylü %s (%s,%s)" % [tag, v.name, v.x, v.y])
		if v.hp > 100.5 or is_nan(float(v.hp)):
			note("%s can bozuk %s %s" % [tag, v.name, v.hp])
		var jt: String = v.job.type + ":" + str(v.job.get("ph", "")) if v.job != null else "-"
		var key: int = v.id
		var pos := Vector2(v.x, v.y)
		var s0 = stuck.get(key)
		if s0 != null and s0[1] == jt and pos.distance_to(s0[0]) < 0.05 and jt != "-" and not v.sick:   # hasta günlerce yatar
			s0[2] += 1
			if s0[2] == int(2.0 * Game.DAY / (60 * ADIM)) and v.job.type != "watch":   # 2 oyun günü aynı yerde aynı işte
				note("%s takılan köylü %s iş %s (%.1f,%.1f) rol %s" % [tag, v.name, jt, v.x, v.y, v.role])
		else:
			stuck[key] = [pos, jt, 0]

func place_rand(k: String) -> void:
	var c := Game.N / 2
	for tries in 40:
		var i := c + rng.randi_range(-14, 14)
		var j := c + rng.randi_range(-14, 14)
		if g.can_place(i, j, k):
			g.place(k, i, j)
			return

func act() -> void:
	match rng.randi() % 14:
		0, 1:
			var av := []
			for x in Game.TECH:
				if g.tech_avail(x) and g.tech_why(x) == "":
					av.append(x.k)
			if not av.is_empty():
				g.research(av[rng.randi() % av.size()])
		2, 3:
			var ks: Array = Game.BD.keys()
			var k: String = ks[rng.randi() % ks.size()]
			if k != "fire":
				place_rand(k)
		4:
			for r in g.want:
				g.want[r] = rng.randi_range(0, 3)
			g.want.gather = maxi(1, g.want.gather)
			g.want.water = maxi(1, g.want.water)
			g.assign_roles()
		5:
			var rk: Array = Game.RITUALS.keys()
			g.order_ritual(rk[rng.randi() % rk.size()])
		6:
			g.start_exped(rng.randi_range(2, 3))
		7:
			if not g.vil.is_empty():
				g.send_scout(g.vil[rng.randi() % g.vil.size()])
		8:
			if not g.bld.is_empty() and rng.randf() < 0.3:
				var b = g.bld[rng.randi() % g.bld.size()]
				if b.k == "hut" and b.get("lv", 1) == 1 and g.UPG.has("hut"):
					b.up = true
		9:
			# komşular: bul, hediye, barış, saldırı
			if not g.tribes.is_empty():
				var tb: Dictionary = g.tribes[rng.randi() % g.tribes.size()]
				tb.found = true
				match rng.randi() % 4:
					0: g.tribe_gift(tb)
					1: g.tribe_peace(tb)
					2: g.tribe_attack(tb)
					3: tb.rel = rng.randi_range(-60, 60)
		10:
			# büyük olay: hemen işaret ver ya da günü getir
			if g.event == null:
				if g.great.get("plan", {}).is_empty():
					g.great.next = g.day
				else:
					g.great.plan.at = g.day
				g.great_day()
		11:
			# töre koy, ya da reisi öldür (ardıl kartı)
			if rng.randf() < 0.7:
				var tk: Array = Game.TORE.keys()
				g.tore_set(tk[rng.randi() % tk.size()])
			elif g.chief_v() != null and g.vil.size() > 3:
				g.kill_vil(g.chief_v(), "kazada öldü")
		12:
			# alan çizip yık ya da vazgeç, duvarı güçlendir
			var yc := Game.N / 2
			var yr := Rect2i(yc + rng.randi_range(-14, 10), yc + rng.randi_range(-14, 10), rng.randi_range(1, 5), rng.randi_range(1, 5))
			g.Yik.alan_yap(g, yr, ["hepsi", "duvar", "yol", "bina", "tarla", "geri"][rng.randi() % 6])
			for b in g.bld:
				if not g.Yik.gucler(g, b).is_empty():
					g.Yik.guclendir(g, g.Yik.bitisik(g, b), g.Yik.gucler(g, b)[-1])
					break
		13:
			# tarla aç, boyunu değiştir (küçülür, büyür ya da ikisi birden)
			var fl := g.bld.filter(func(b): return b.k == "field" and not b.get("yk", false))
			if fl.is_empty() or rng.randf() < 0.3:
				var fc := Game.N / 2
				g.place_field(Rect2i(fc + rng.randi_range(-14, 8), fc + rng.randi_range(-14, 8), rng.randi_range(2, 6), rng.randi_range(2, 6)))
			else:
				var fr: Rect2i = g.field_rect(fl[0].fg)
				g.place_field(Rect2i(fr.position + Vector2i(rng.randi_range(-1, 1), rng.randi_range(-1, 1)), (fr.size + Vector2i(rng.randi_range(-2, 1), rng.randi_range(-2, 1))).max(Vector2i(2, 2))), fl[0].fg)

func reload() -> void:
	var d := g.ser()
	var txt := JSON.stringify(d)
	var g2 := Game.new()
	if not g2.load_data(JSON.parse_string(txt)):
		note("yükleme başarısız gün %d" % g.day)
		return
	g2.age_free = g.age_free
	# yüklenen oyun aynı köylü sayısı ve kaynakları vermeli
	if g2.vil.size() != g.vil.size():
		note("yüklemede köylü sayısı değişti %d→%d" % [g.vil.size(), g2.vil.size()])
	for r in g.st:
		var bek := float(g.st[r])
		if r == "ok":      # kuleye yoldaki oklar yüklemede atölyeye geri konur (vload)
			for v in g.vil:
				if v.carry != null and v.carry.r == "okd":
					bek += float(v.carry.n)
		if abs(float(g2.st.get(r, -999)) - bek) > 0.5:
			note("yüklemede kaynak değişti %s %s→%s" % [r, bek, g2.st.get(r)])
	g = g2
	stuck.clear()

func play(seed: int, diff: int, mt: String, days: int) -> void:
	rng.seed = seed * 7919 + diff
	g = Game.new()
	g.seed_override = seed
	g.diff = diff
	g.mtype = mt
	g.fresh_game()
	g.age_free = rng.randi() % 2 == 0
	g.mgr.on = rng.randi() % 2 == 0
	g.tut = false
	var steps_per_day := int(Game.DAY / ADIM)
	var t0 := Time.get_ticks_msec()
	for d in days:
		for s in steps_per_day:
			g.update(ADIM)
			if g.event != null and rng.randf() < 0.02:
				g.resolve_event(rng.randi() % g.event.o.size())
			if s % (steps_per_day / 6) == 0:   # günde altı rastgele hamle
				act()
			if s % 60 == 0:
				check("t%d/%s/%s g%d" % [seed, diff, mt, g.day])
			if g.over:
				break
		if g.over:
			break
		if d % 3 == 2:
			reload()
	print("tohum %d zorluk %d %s: gün %d, köylü %d, çağ %d, bitti %s, %d ms" % [seed, diff, mt, g.day, g.vil.size(), g.age, g.over, Time.get_ticks_msec() - t0])
	if g.over:
		print("   ölüm nedenleri ", g.stats.get("dc", {}), " son kaynaklar ", g.st)

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var days := int(args[0]) if args.size() > 0 else 30
	var n := int(args[1]) if args.size() > 1 else 4
	var maps: Array = Game.MAPS.keys()
	var first := int(args[2]) if args.size() > 2 else 0
	for k in range(first, first + n):
		play(101 + k, k % 3, maps[k % maps.size()], days)
	print("sonuç: %d sorun, %d oyun" % [bad.size(), n])
	quit(0 if bad.is_empty() and n > 0 else 1)
