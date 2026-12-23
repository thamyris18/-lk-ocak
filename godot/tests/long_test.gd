extends SceneTree
## Uzun oyun testi: denge botu oyunu kendisi oynar (yönetim açık, bina, gelişim, tüccar),
## olay kartlarında rastgele seçenek seçer, 10 günde bir kaydedip yükler ve her gün
## kural denetimi yapar (canlı suda/binada mı, stok eksi mi, köylü takılı mı, kabile/hedef/olay alanları geçerli mi).
## godot --headless --path godot --script res://tests/long_test.gd -- <gün> <oyun> [tohum] [zorluk]
var g: Game
var age_day := {}
var rit_n := {}

func spot(k: String) -> Vector2i:
	var f := g.fire()
	for r in range(2, 26):
		for a in 48:
			var i: int = f.i + roundi(cos(a * TAU / 48.0) * r)
			var j: int = f.j + roundi(sin(a * TAU / 48.0) * r)
			if g.can_place(i, j, k):
				return Vector2i(i, j)
	return Vector2i(-1, -1)

## 4×3 karelik tarla (30 odun): engelsiz en yakın yere
func tarla_ac() -> bool:
	if g.st.w < 30:
		return false
	var f := g.fire()
	for r in range(5, 30):
		for a in 32:
			var q := Rect2i(f.i + roundi(cos(a * TAU / 32.0) * r) - 2, f.j + roundi(sin(a * TAU / 32.0) * r) - 1, 4, 3)
			var iyi := true
			for j in range(q.position.y, q.end.y):
				for i in range(q.position.x, q.end.x):
					if iyi and not g.field_ok(i, j):
						iyi = false
			if iyi:
				return g.place_field(q) != null
	return false

func try_build(k: String) -> bool:
	if Game.BD[k].has("tech") and not g.tech.has(Game.BD[k].tech):
		return false
	if not g.afford(k):
		return false
	if k == "field":
		return tarla_ac()
	var p := spot(k)
	if p.x < 0:
		return false
	return g.place(k, p.x, p.y) != null

func pending() -> int:
	return g.bld.filter(func(b): return not b.done and b.k != "field").size()

func want_list() -> Array:
	var pop := g.vil.size()
	var w := []
	if g.count("odunluk") < 1:
		w.append("odunluk")
	if g.cap() - pop <= 1:
		w.append("hut")
	if g.count("store") < 1 + pop / 12 or (g.count("store") < 2 + pop / 8 and not Game.Yig.dolu(g).is_empty()):
		w.append("store")
	if g.count("field") < mini(30, 2 + pop / 3) and g.age >= 1:
		w.append("field")
	for k in ["healer", "otcu", "well", "workshop", "gergi", "tailor", "ogut", "firin", "rack", "tezgah", "dokum", "lodge", "shaman", "grave", "totem"]:
		if g.count(k) < 1:
			w.append(k)
	if g.day > 25 and g.count("forester") < 1 + pop / 40:
		w.append("forester")
	if g.count("fish") < 1:
		w.append("fish")
	if g.count("pen") < 2:
		w.append("pen")
	if g.count("tower") < (2 if g.age >= 3 else 1):
		w.append("tower")
	if g.count("menhir") < 2:
		w.append("menhir")
	if g.age >= 3 and g.count("workshop") < 2:
		w.append("workshop")
	if g.count("well") < 1 + pop / 20 and g.tech.has("kuyu"):
		w.append("well")
	if g.count("healer") < 1 + pop / 25:
		w.append("healer")
	if g.count("odunluk") < 1 + pop / 50:
		w.append("odunluk")
	for k in ["ogut", "firin", "gergi"]:
		if g.count(k) < 1 + pop / 45:
			w.append(k)
	if g.count("pottery") < 1:
		w.append("pottery")
	return w

func player_day() -> void:
	# gelişim: önce çağ, sonra en ucuz
	var av := Game.TECH.filter(func(x): return g.tech_avail(x))
	av.sort_custom(func(a, b): return (0 if a.has("up") else 100) + a.cost < (0 if b.has("up") else 100) + b.cost)
	for x in av:
		if g.kp >= x.cost:
			g.research(x.k)
			break
	# gelenekler: bilgi ve fazla odun/taş varsa en düşük kademeliyi güçlendir
	var tks: Array = Game.TRAD.keys()
	tks.sort_custom(func(a, b): return g.trad_lv(a) < g.trad_lv(b))
	for tk in tks:
		var tc: Array = g.trad_cost(tk)
		if g.trad_why(tk) == "" and int(g.st.get(tc[1], 0)) - tc[2] > g.scap() * 0.4:
			g.trad_up(tk)
			break
	# yükseltme
	for b in g.bld:
		if b.done and not b.up and (b.k == "hut" or b.k == "store" or b.k == "rack") and b.lv < 2 and g.can_upgrade(b) == "ok":
			g.upgrade(b)
			break
	# yapı
	if pending() < 2:
		for k in want_list():
			if try_build(k):
				break
	# geç oyun törenleri: fazla kaynak kültüre
	var cap: int = g.scap()
	for rk in ["tas", "solen", "masal"]:
		var R: Dictionary = Game.RITUALS[rk]
		var rich: bool = g.st.w > cap * 0.6 or g.st.s > cap * 0.6 or g.kp > 40
		if rich and g.forecast().ok_food and g.ritual_why(rk) == "ok" and g.st.f >= R.f + g.vil.size() * 6:
			g.order_ritual(rk)
			rit_n[rk] = rit_n.get(rk, 0) + 1
			break
	# tüccar: bakır ve kalay
	if g.trader != null:
		for q in g.trader.offers.size():
			var o: Dictionary = g.trader.offers[q]
			if (o.get == "cu" and g.st.cu < 12) or (o.get == "sn" and g.st.sn < 8):
				g.trade(q)

var bad := {}      # tür -> sayı
var sample := {}   # tür -> ilk örnek

func note(k: String, s: String) -> void:
	bad[k] = int(bad.get(k, 0)) + 1
	if not sample.has(k):
		sample[k] = s
	elif sample[k].count(" | ") < 5:
		sample[k] += " | " + s

func _unused_place_near(k: String) -> Variant:
	var c := Game.N / 2
	for r in range(3, 18):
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

func check_pos(kind: String, o: Dictionary, land_only: bool) -> void:
	var x: float = o.x
	var y: float = o.y
	if is_nan(x) or is_nan(y) or is_inf(x) or is_inf(y):
		note(kind + ": geçersiz konum", str(o.get("t", o.get("kind", ""))))
		return
	var i := floori(x)
	var j := floori(y)
	if not g.inb(i, j):
		note(kind + ": harita dışında", "%s %.1f,%.1f" % [o.get("t", o.get("kind", "")), x, y])
		return
	if land_only and g.T(i, j).t == "w":
		var jb = o.get("job")
		note(kind + ": suyun üstünde", "%s %.2f,%.2f tx=%s wp=%d iş=%s" % [o.get("t", o.get("kind", o.get("name", ""))), x, y, str(o.get("tx")), o.get("wp", []).size(), (jb.type + "/" + str(jb.get("ph", ""))) if jb != null else "-"])
	var b = g.bld_at[j * Game.N + i]
	if not (kind in ["köylü", "akıncı", "kurt", "ayı"]) and b != null and b.done and not (b.k in ["field", "road", "trap", "pen"]) and not Game.WALLS.has(b.k):
		if o.get("pen") == null:
			note(kind + ": binanın içinde", "%s %s üstünde" % [o.get("t", o.get("kind", "")), b.k])

var last := {}   # köylü id -> [iş imzası, x, y, süre]

func check_all(dt: float) -> void:
	for v in g.vil:
		if v.get("hidden", false):
			continue
		check_pos("köylü", v, true)
	for d in g.deer:
		check_pos("geyik", d, true)
	for a in g.wild:
		if a.pen == null:
			check_pos("yabani", a, true)
	for w in g.wolves:
		check_pos("kurt", w, true)
	for w in g.bears:
		check_pos("ayı", w, true)
	for w in g.raiders:
		check_pos("akıncı", w, true)
	for w in g.dogs:
		if not w.get("run", false):   # kovalarken düşmana doğrudan koşar
			check_pos("köpek", w, true)
	for k in g.st:
		var n = g.st[k]
		if (n is float or n is int) and (n < 0 or is_nan(float(n))):
			note("stok eksi: " + k, str(n))
	# takılı kalan köylü: aynı iş, aynı yer, 3 günden uzun
	for v in g.vil:
		var j = v.job
		var sig := "-" if j == null else "%s/%s" % [j.type, j.get("ph", "")]
		var id: int = v.get("id", 0)
		var L = last.get(id)
		if sig.begins_with("watch") or sig.begins_with("sleep"):
			continue   # kulede nöbet ve uyku uzun sürer
		if L != null and L[0] == sig and absf(L[1] - v.x) < 0.05 and absf(L[2] - v.y) < 0.05 and sig != "-" and not v.get("hidden", false):
			L[3] += dt
			if L[3] > Game.DAY * 3 and not L[4]:
				L[4] = true
				note("takılı köylü", "%s iş=%s %.1f,%.1f yol=%d" % [v.name, sig, v.x, v.y, v.path.size()])
		else:
			last[id] = [sig, v.x, v.y, 0.0, false]

func check_new() -> void:
	# komşu kabileler
	for tb in g.tribes:
		if int(tb.get("pop", 0)) < 0:
			note("kabile nüfusu eksi", str(tb.get("n", "")))
		if not g.inb(int(tb.i), int(tb.j)):
			note("kabile harita dışında", str(tb.get("n", "")))
		var r = tb.get("rel", 0)
		if is_nan(float(r)) or float(r) < -100.5 or float(r) > 100.5:
			note("kabile ilişkisi sınır dışı", "%s %s" % [tb.get("n", ""), str(r)])
	# hedefler: sabit + değişen hep en çok 3 satır
	if g.scen == "" and g.quests.size() > 3:
		note("hedef sayısı fazla", str(g.quests.size()))
	# büyük olay planı geçmişte asılı kalmasın
	var pl = g.great.get("plan")
	if pl is Dictionary and int(pl.get("at", 1 << 30)) < g.day - 2:
		note("büyük olay planı geçmişte kaldı", "%s at %s gün %d" % [pl.get("k", ""), str(pl.get("at")), g.day])
	for s in g.story:
		if int(s.get("at", 0)) < g.day - 2:
			note("hikâye adımı geçmişte kaldı", "%s at %s gün %d" % [s.get("id", ""), str(s.get("at")), g.day])
	# köylü alanları
	for v in g.vil:
		if v.hp > 100 or v.hp <= 0:
			note("köylü canı sınır dışı", "%s %d" % [v.name, v.hp])
		if v.age < 0 or v.age > 110:
			note("köylü yaşı sınır dışı", "%s %.1f" % [v.name, v.age])
		if v.job != null and v.job.has("b") and v.job.b != null and not g.bld.has(v.job.b):
			note("iş silinmiş binaya bağlı", "%s %s" % [v.name, v.job.type])
	var ids := {}
	for v in g.vil:
		if ids.has(v.id):
			note("aynı kimlik iki köylüde", "%s ve %s (%d)" % [ids[v.id], v.name, v.id])
		ids[v.id] = v.name
	if g.vil.size() > g.cap() + 25:
		note("nüfus kapasiteyi çok aştı", "%d / %d" % [g.vil.size(), g.cap()])

func roundtrip() -> void:
	if g.over or g.vil.is_empty():
		return   # dağılan kabile kaydedilmez
	var d1 := g.ser()
	var g2 := Game.new()
	if not g2.load_data(JSON.parse_string(JSON.stringify(d1))):
		note("kayıt yüklenemedi", "gün %d" % g.day)
		return
	var d2 := g2.ser()
	for k in ["day", "kp", "age", "cult"]:
		if str(d1.get(k)) != str(d2.get(k)):
			note("kaydet-yükle farkı: " + k, "%s -> %s" % [str(d1.get(k)), str(d2.get(k))])
	if (d1.vil as Array).size() != (d2.vil as Array).size() or (d1.bld as Array).size() != (d2.bld as Array).size():
		note("kaydet-yükle farkı: köylü/bina", "%d/%d -> %d/%d" % [d1.vil.size(), d1.bld.size(), d2.vil.size(), d2.bld.size()])
	for k in d1.st:
		if absf(float(d1.st[k]) - float(d2.st.get(k, -999))) > 0.01:
			note("kaydet-yükle farkı: stok " + k, "%s -> %s" % [str(d1.st[k]), str(d2.st.get(k))])
	# kaynaklar kareye göre aynı mı (sıra kayması ağaçları geri getirirdi)
	var byp := {}
	for o in g.res:
		byp[o.j * Game.N + o.i] = o.amt
	var mism := 0
	for o in g2.res:
		var q: int = o.j * Game.N + o.i
		if not byp.has(q) or int(byp[q]) != int(o.amt):
			mism += 1
	if mism > 0 or g.res.size() != g2.res.size():
		note("kaydet-yükle farkı: kaynaklar", "%d uyuşmaz, %d -> %d kaynak" % [mism, g.res.size(), g2.res.size()])
	g2.age_free = g.age_free
	g = g2   # oyuna yüklenen kopyayla devam (yükleme sonrası davranış da sınanır)
	last = {}

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var days := int(args[0]) if args.size() > 0 else 150
	var games := int(args[1]) if args.size() > 1 else 3
	var sd := int(args[2]) if args.size() > 2 else 500
	var df := int(args[3]) if args.size() > 3 else 1
	var free := args.size() > 4 and args[4] == "serbest"   # çağ şartı yok: geç çağlar da sınansın
	for gi in games:
		seed(sd + gi * 13)
		g = Game.new()
		g.seed_override = sd + gi * 13
		g.fresh_game()
		g.diff = df
		g.tut = -1
		g.mgr = {"on": true, "f": "denge"}
		g.age_free = free
		age_day = {}
		rit_n = {}
		last = {}
		var lastd := -1
		var t0 := Time.get_ticks_msec()
		var steps := 0
		while g.day < days and not g.over:
			g.update(0.1)
			steps += 1
			if g.event != null:
				var n: int = g.event.o.size()
				g.resolve_event(randi() % n)
				if g.event != null:
					g.resolve_event(n - 1)
			if steps % 5 == 0:
				check_all(0.5)
			if g.day != lastd:
				lastd = g.day
				player_day()
				check_new()
				if g.day % 10 == 0:
					roundtrip()
		print("oyun %d (tohum %d): gün %d, köylü %d, çağ %d, bitti %s, kabile %d, büyük olay %d, %.0f sn" % [gi, sd + gi * 13, g.day, g.vil.size(), g.age, g.over, g.tribes.size(), g.great.get("n", 0), (Time.get_ticks_msec() - t0) / 1000.0])
		if g.over:
			print("   ölümler ", g.stats.get("dc", {}))
	print("---- ihlaller ----")
	if bad.is_empty():
		print("HİÇ YOK: OK")
	for k in bad:
		print("%s: %d  (örnek: %s)" % [k, bad[k], sample[k]])
	quit()
