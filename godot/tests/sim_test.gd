extends SceneTree
## Ekransız simülasyon testi: godot --headless --path godot --script res://tests/sim_test.gd

var g: Game
var log := []

func place_near(k: String) -> Variant:
	var c := Game.N / 2
	for r in range(3, 16):
		for a in 32:
			var i := c + roundi(cos(a * 0.2) * r)
			var j := c + roundi(sin(a * 0.2) * r)
			if g.can_place(i, j, k):
				var b = g.place(k, i, j)
				if b != null:
					b.done = true
					g.built(b)
					return b
	return null

func run(sec: float) -> void:
	for step in int(sec / 0.05):
		g.update(0.05)
		if g.over:
			return

func _init() -> void:
	g = Game.new()
	g.toast.connect(func(m, w): log.append(m))
	g.fresh_game()
	g.age_free = true
	g.st.w = 600
	g.st.s = 300
	g.kp = 40
	print("vahşi: ", _wild_count())
	for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar", "kopek", "age1", "evcil", "yay", "cakmak"]:
		if not g.research(k):
			print("ARAŞTIRILAMADI: ", k, " ", g.tech_why(g.tech_def(k)))
	print("çağ ", Game.AGES[g.age], " alet seviyesi ", g.tool_tier, " bilgi ", g.kp, " vahşi: ", _wild_count())
	for k in ["lodge", "lodge", "fish", "store", "workshop", "tailor", "rack", "healer", "totem", "pen", "hut", "hut", "hut"]:
		if place_near(k) == null:
			print("KURULAMADI: ", k)
	print("köpek: ", g.dogs.size())
	for i in 6:
		g.add_vil(Game.N / 2 + 0.5, Game.N / 2 + 1.5)
	g.st.b = 6
	g.st.h = 6
	g.want = {"wood": 1, "stone": 1, "gather": 1, "farm": 0, "hunt": 4, "fish": 0, "potter": 0, "tool": 1, "tailor": 1, "heal": 1, "herd": 1}
	g.assign_roles()
	g.vil[0].sick = 1
	run(400)
	print("gün ", g.day, " köylü ", g.vil.size(), " yiyecek ", g.st.f, " alet ", g.st.t, " giysi ", g.st.c, " deri ", g.st.h, " kemik ", g.st.b, " evcil ", g.wild.filter(func(a): return a.pen != null).size(), " hasta ", g.vil.filter(func(v): return v.sick).size())
	g.spawn_bear()
	g.t = (g.day + 0.35) * Game.DAY
	g.spawn_raid()
	var tr := []
	for step in 2400:
		g.update(0.05)
		if step % 200 == 0:
			tr.append("%dayı/%dakın/%dköylü" % [g.bears.size(), g.raiders.size(), g.vil.size()])
		if g.over:
			break
	print("saldırı: ", " ".join(tr))
	g.kp += 20
	g.st.cu = 6
	for k in ["kazik", "age2", "saban", "dokuma", "bakir"]:
		if not g.research(k):
			print("ARAŞTIRILAMADI: ", k, " ", g.tech_why(g.tech_def(k)))
	g.day = 59
	g.t = 60 * Game.DAY - 0.1
	run(1)
	print("çağ ", Game.AGES[g.age], " vahşi: ", _wild_count())
	var d := g.ser()
	var g2 := Game.new()
	print("kayıt-yükleme: ", g2.load_data(JSON.parse_string(JSON.stringify(d))), " köylü ", g2.vil.size(), " vahşi ", g2.wild.size(), " çağ ", g2.age, " köpek ", g2.dogs.size())
	# 4. aşama: patika, komutlar, öncelik, otomatik kurallar, günlük
	var c0 := Vector2i(Game.N / 2, Game.N / 2)
	g.st.s += 20
	g.st.w += 60
	var roads := 0
	for dx in range(3, 9):
		if g.place("road", c0.x + dx, c0.y + 3) != null:
			roads += 1
	var hut = null
	for dx in range(-6, 6):
		hut = g.place("hut", c0.x + dx, c0.y - 5)
		if hut != null:
			break
	hut.pri = true
	var free = null
	for v in g.vil:
		if not v.child:
			free = v
			break
	g.set_role(free, "")
	var sent := g.send_to(free, c0.x + 6, c0.y + 3)
	var tr0 = g.res.filter(func(o): return o.k == "tree" and o.amt > 0)[0]
	var marked := g.mark_area(tr0) + 1
	tr0.pri = true
	g.auto.wood.on = true
	g.auto.wood.thr = 9999
	run(120)
	print("patika ", roads, " · gönder ", sent, " (", free.job.type if free.job != null else "boş", ") · kulübe bitti ", hut.done, " · işaretli ", marked, " · çiğnenen kare ", Array(g.wear).filter(func(x): return x > 25).size(), " · oduncu ", g.vil.filter(func(v): return v.role == "wood").size(), " ek ", g.auto_add.get("wood", []).size())
	var mv = null
	for b0 in g.bld:
		if b0.k == "store" or b0.k == "lodge":
			mv = b0
			break
	if mv != null:
		var moved := false
		for dx in range(-8, 8):
			if g.move_bld(mv, c0.x + dx, c0.y + 8):
				moved = true
				break
		print("taşındı ", moved)
	var w0: int = g.st.w
	g.demolish(hut)
	print("yıkım iadesi odun +", g.st.w - w0, " · tahmin ", g.forecast())
	var d4 := g.ser()
	var g4 := Game.new()
	print("kayıt-yükleme 2: ", g4.load_data(JSON.parse_string(JSON.stringify(d4))), " günlük ", g4.elog.size(), " öncelikli ", g4.res.filter(func(o): return o.pri).size(), " oto ", g4.auto.wood, " yerli olay ", g4.elog.filter(func(e): return e.at != null).size())
	g.check_goals()
	print("hedefler ", g.goals_done.size(), "/", g.goal_list().size(), " sıradaki ", g.next_goal(), " tehlike ", g.threat_word(), " akın boyu ", g.raid_size())
	var g5 := Game.new()
	g5.fresh_game()
	g5.diff = 0
	for k in 600:
		g5.update(0.5)
	print("huzurlu: gün ", g5.day, " akın zamanı ", g5.raid_at, " ayı ", g5.bears.size(), " köylü ", g5.vil.size(), " hedef ", g5.goals_done)
	# 2. kademe: olaylar, tüccar, kule, duvar, anıt, senaryo
	var evs := []
	for id in ["gocmen", "yabanci", "adak", "bitki", "av", "anlatici", "elci", "aile"]:
		g.event = g.make_event(id)
		var p0 := g.vil.size()
		g.resolve_event(0)
		evs.append("%s:%d" % [id, g.vil.size() - p0])
	print("olaylar ", evs, " mutluluk ek ", g.mood_bonus())
	g.trader_next = g.day
	g.spawn_trader()
	g.st.f += 200
	var tn := 0
	for k in 4:
		if g.trade(k):
			tn += 1
	print("tüccar ", g.trader != null, " takas ", tn, " bakır ", g.st.cu)
	g.st.w += 200
	g.st.s += 300
	g.st.cu += 10
	var tw = null
	for dx in range(-10, 10):
		tw = g.place("tower", c0.x + dx, c0.y + 10)
		if tw != null:
			break
	tw.done = true
	g.built(tw)
	var wl := 0
	for dx in range(-3, 4):
		var wb = g.place("swall", c0.x + dx, c0.y - 12)
		if wb != null:
			wb.done = true
			wl += 1
	g.spawn_raid()
	var foes0 := g.raiders.size()
	run(40)
	print("kule bekçi ", g.vil.filter(func(v): return v.role == "guard").size(), " ok atışı sonrası akıncı ", foes0, "->", g.raiders.size(), " taş duvar ", wl)
	g.st.merge({"w": 400, "s": 700, "tn": 40}, true)
	var an = null
	for dx in range(-10, 10):
		an = g.place("anit", c0.x + dx, c0.y + 13)
		if an != null:
			break
	an.done = true
	g.built(an)
	g.check_win()
	print("anıt kazanıldı ", g.won, " başarım örnekleri ", Game.ACH.filter(func(x): return g.ach_ok(x.k, {})).map(func(x): return x.k))
	var d6 := g.ser()
	var g6 := Game.new()
	print("kayıt-yükleme 3: ", g6.load_data(JSON.parse_string(JSON.stringify(d6))), " kazandı ", g6.won, " istatistik ", g6.stats)
	for sc in ["vadi", "kuzey", "mamut", "surgun"]:
		var gs := Game.new()
		gs.fresh_game()
		gs.setup_scen(sc)
		for k in 400:
			gs.update(0.5)
		print("senaryo ", sc, ": köylü ", gs.vil.size(), " zorluk ", gs.diff, " vahşi ", gs.wild.size(), " hedef ", gs.scen_goal(), " akın ", gs.raid_at)
	# 3. kademe
	g.kp += 60
	g.st.cu += 20
	var t3 := []
	for k in ["deri_zirh", "yerlesik", "ambar", "gubre", "yuk", "bakir_silah", "bakir_zirh"]:
		if not g.tech.has(k):
			t3.append("%s:%s" % [k, g.research(k)])
	print("3. kademe gelişimler ", t3, " çağ ", g.age, " vuruş ", g.wdmg())
	var hut3 = g.bld.filter(func(b): return b.k == "hut" and b.done)[0]
	var cap0 := g.cap()
	g.st.w += 100
	g.st.s += 100
	print("yükselt ", g.can_upgrade(hut3), " ", g.upgrade(hut3))
	run(60)
	print("uzun ev lv ", hut3.lv, " kapasite ", cap0, "->", g.cap(), " ad ", g.bname(hut3))
	var fld = g.bld.filter(func(b): return b.k == "field")
	if not fld.is_empty():
		fld[0].fert = 0.5
		g.toggle_rest(fld[0])
		g.new_day()
		print("tarla dinlen ", fld[0].rest, " verim ", fld[0].fert)
	g.upd_pack()
	g.st.ar = 3
	var trs := {}
	for v in g.vil:
		trs[v.tr] = trs.get(v.tr, 0) + 1
	print("yük ", g.pack, " özellikler ", trs)
	var dk := Game.daily_seed_for("2026-12-10")
	print("günlük tohum aynı ", dk == Game.daily_seed_for("2026-12-10"), " farklı ", dk != Game.daily_seed_for("2026-12-11"))
	var gd := Game.new()
	gd.seed_override = dk
	gd.fresh_game()
	gd.setup_scen("gunluk")
	print("günlük seed ", gd.seed == dk, " hedef ", gd.goal_text(), " ", gd.scen_goal())
	var gk := Game.new()
	gk.fresh_game()
	gk.setup_scen("kosu")
	gk.apply_perks(["erzak", "kalabalik", "bilge", "usta"])
	print("koşu köylü ", gk.vil.size(), " bilgi ", gk.kp, " yiyecek ", gk.st.f)
	gk.day = 40
	gk.check_win()
	print("koşu süre doldu ", gk.lost, " miras ", gk.legacy_gain())
	var d7 := g.ser()
	var g7 := Game.new()
	print("kayıt-yükleme 4: ", g7.load_data(JSON.parse_string(JSON.stringify(d7))), " zırh ", g7.st.ar, " lv ", g7.bld.filter(func(b): return b.lv >= 2).size(), " özellik ", g7.vil[0].tr)
	var bad := log.filter(func(m): return "öldü" in m)
	print("ölümler: ", bad)
	print("bilgi kazancı: ", log.filter(func(m): return m.begins_with("+")).size(), " · son: ", log.slice(-6))
	quit()

func _wild_count() -> String:
	var c := {}
	for a in g.wild:
		c[a.t] = c.get(a.t, 0) + 1
	return str(c)
