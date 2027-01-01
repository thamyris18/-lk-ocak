extends SceneTree
## Denge testi: oyunu kendi kendine oynayan basit bir oyuncu (yönetim açık, ev ve çağ yapıları kurar,
## gelişim alır, tüccardan bakır/kalay alır, kartlarda ilk seçeneği seçer).
## godot --headless --path godot --script res://tests/bal_test.gd -- <gün> <oyun> [tohum] [zorluk] [serbest]

const TUR := Game.DAY * 0.5   # oyuncu günde iki kez karar verir (gün uzasa da günlük sıklık aynı)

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
	if g.count("field") < mini(60, 2 + pop / 3) and g.age >= 1:   # 30'da kalan köy 100 kişiyi geçince kıtlığa giriyordu
		w.append("field")
	for k in ["healer", "otcu", "well", "workshop", "gergi", "tailor", "ogut", "firin", "rack", "tezgah", "dokum", "lodge", "shaman", "grave", "totem"]:
		if g.count(k) < 1:
			w.append(k)
	if g.t > 25 * TUR and g.count("forester") < 1 + pop / 40:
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

var prep_n := 0

func player_day() -> void:
	# çağ hazırlığı: yalnız kış kaldıysa ve yiyecek kışa yetiyorsa
	if g.prep_why() == "" and g.forecast().ok_food:
		g.prep_do()
		prep_n += 1
	# gelişim: önce çağ, sonra en ucuz
	var av := Game.TECH.filter(func(x): return g.tech_avail(x))
	av.sort_custom(func(a, b): return (0 if a.has("up") else 100) + a.cost < (0 if b.has("up") else 100) + b.cost)
	var sakla: bool = g.prep_why().ends_with(" gerek")   # çağ hazırlığının bilgisini biriktiriyor
	for x in av:
		if g.kp >= x.cost and (x.has("up") or not sakla):
			g.research(x.k)
			break
	# gelenekler: bilgi ve fazla odun/taş varsa en düşük kademeliyi güçlendir
	var tks: Array = Game.TRAD.keys()
	tks.sort_custom(func(a, b): return g.trad_lv(a) < g.trad_lv(b))
	for tk in tks:
		var tc: Array = g.trad_cost(tk)
		if not sakla and g.trad_why(tk) == "" and int(g.st.get(tc[1], 0)) - tc[2] > g.scap() * 0.4:
			g.trad_up(tk)
			break
	# arayış: buluş ve gelenekten artan bilgi
	if not sakla and Game.Ara.hazir(g):
		for k in g.arayis.sec:
			if Game.Ara.neden(g, k) == "":
				Game.Ara.basla(g, k)
				break
	# köyün istekleri: malı köyü darda bırakmayacaksa verir, yapıysa kurar
	for q in g.istek.l.duplicate():
		if q.b != "":
			if not Game.Ist.yeter(g, q) and pending() < 2 and not g.bld.any(func(b): return b.k == q.b and not b.done):
				try_build(q.b)
		elif Game.Ist.yeter(g, q) and Game.Ist.elde(g, q) >= int(q.n) * (1.5 if q.r in ["w", "s", "yk"] else 1.0) and (q.r != "f" or g.forecast().ok_food):
			Game.Ist.karsila(g, q)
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
		if rich and not (sakla and rk == "masal") and g.forecast().ok_food and g.ritual_why(rk) == "ok" and g.st.f >= R.f + g.vil.size() * 6:
			g.order_ritual(rk)
			rit_n[rk] = rit_n.get(rk, 0) + 1
			break
	# tüccar: bakır ve kalay
	if g.trader != null:
		for q in g.trader.offers.size():
			var o: Dictionary = g.trader.offers[q]
			if (o.get == "cu" and g.st.cu < 12) or (o.get == "sn" and g.st.sn < 8):
				g.trade(q)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var days := int(args[0]) if args.size() > 0 else 200
	var games := int(args[1]) if args.size() > 1 else 2
	var sd := int(args[2]) if args.size() > 2 else 100
	var df := int(args[3]) if args.size() > 3 else 1
	for gi in games:
		seed(sd + gi * 7)
		g = Game.new()
		g.seed_override = sd + gi * 7
		g.fresh_game()
		g.diff = df
		g.tut = -1
		g.age_free = "serbest" in args   # çağ şartları kalkar: geç çağların zincirleri kısa sürede sınanır
		g.mgr = {"on": true, "f": "denge"}
		age_day = {}
		rit_n = {}
		var last := -1
		var rows := []
		var t0 := Time.get_ticks_msec()
		while g.day < days and not g.over:
			g.update(0.1)
			if g.event != null:
				# göçmen: yiyecek kışa yetmiyorsa geri çevir (akıllı oyuncu)
				var gc: bool = str(g.event.get("id", "")) == "gocmen" and not g.forecast().ok_food
				g.resolve_event(2 if gc else 0)
			var tur := int(g.t / TUR)
			if tur != last:
				last = tur
				player_day()
				if Game.Saga.git_neden(g) == "":
					Game.Saga.git(g)
				if not age_day.has(g.age):
					age_day[g.age] = g.day
				if tur % (10 if days <= 200 else 50) == 0:
					rows.append("dk%.1f " % (g.t / 60.0) + "g%d k%d y%d(et%d kuru%d) yk%d o%d t%d su%d bil%d kül%d çağ%d hasta%d soğuk%d ceset%d şifacı%d kuyu%d giysi%d" % [g.day, g.vil.size(), int(g.st.f), g.st.et, g.st.ke, g.st.yk, int(g.st.w), int(g.st.s), int(g.st.wa), g.kp, int(g.cult), g.age, g.vil.filter(func(v): return v.sick).size(), g.vil.filter(func(v): return v.cold).size(), g.bodies.size(), g.vil.filter(func(v): return v.role == "heal").size(), g.count("well"), int(g.st.get("c", 0))])
					var rc := {}
					for v in g.vil:
						if not v.child:
							rc[v.role] = rc.get(v.role, 0) + 1
					rows.append("      roller %s balık-%.2f fındık%d tarla%d çocuk%d" % [str(rc), g.Bal.ortalama(g), int(g.st.fi), g.count("field"), g.vil.filter(func(v): return v.child).size()])
		print("=== oyun %d (tohum %d, zorluk %d) %.0f sn ===" % [gi, sd + gi * 7, df, (Time.get_ticks_msec() - t0) / 1000.0])
		for r in rows:
			print("  ", r)
		print("  bitti: gün %d, köylü %d (en çok %d), çağ %d, dağıldı %s" % [g.day, g.vil.size(), g.stats.get("maxpop", 0), g.age, g.over])
		print("  çağ günleri: ", age_day)
		print("  çağ hazırlığı: ", prep_n)
		print("  törenler: ", rit_n)
		print("  ölümler: ", g.stats.get("dc", {}), " toplam ", g.stats.get("deaths", 0))
		print("  gelenekler ", g.trad)
		print("  hikâye: ", g.saga.book.map(func(q): return "g%d %s" % [q[0], q[1]]), " bitti ", g.saga.done, " şimdi ", g.saga.k, " ", g.saga.tk, " armağan ", g.saga.perk)
		print("  doğa: balık eksiği %.2f · tutulan %d · fındık %d · sepet %d · köpek %d (yavru yeri %d) · mezar ziyareti sözü %d" % [g.Bal.ortalama(g), int(g.qc.get("fish", 0)), int(g.st.fi), g.count("sepet"), g.dogs.size(), int(g.stats.get("yav", 0)), g.anma.l.size()])
		print("  akın ", g.stats.get("raids", 0), " büyük olay ", g.great.get("n", 0), " takas ", g.stats.get("trades", 0), " göçmen ", g.stats.get("imm", 0))
		print("  zincir: un %d, ekmek %d, deri %d · depoda tahıl %d, un %d, ham deri %d, yakacak %d, ot %d" % [g.stats.get("z_ogut", 0), g.stats.get("z_firin", 0), g.stats.get("z_derici", 0), g.st.ta, g.st.un, g.st.hd, g.st.yk, g.st.ot])
		print("  yeni: kuru et %d, kumaş %d, külçe %d · fidan %d · kule oku yapılan %d atılan %d · kesilen hayvan %d, kurt kapan %d · öküz %d saman %d · cevher %d tuz %d çakmak %d · alet niteliği %.1f · dolu %s · yığın %d · depo %d" % [g.stats.get("z_kurut", 0), g.stats.get("z_doku", 0), g.stats.get("z_dokum", 0), g.stats.get("fidan", 0), g.stats.get("okn", 0), g.stats.get("okat", 0), g.stats.get("kes", 0), g.stats.get("agil_kurt", 0), Game.Agil.okuz(g), g.st.sm, g.st.cu, g.st.tz, g.st.fl, g.tq, str(Game.Yig.dolu(g)), g.yig.size(), g.count("store")])
		print("  silah: %s · kırılan %d, tamir %d · alet %d · deri %d kemik %d · " % [Game.Don.kabile(g), int(g.stats.get("kirik", 0)), int(g.stats.get("tamir", 0)), g.st.t, g.st.h, g.st.b] + Game.Giy.ozet(g) + " · lif %d yün %d" % [g.st.li, g.st.yu])
		print("  akıl: kriz ", g.stats.get("crises", 0), " ilham ", g.stats.get("insp", 0), " hayal ", g.stats.get("dreams", 0), " ayrılan ", g.stats.get("left", 0), " eş ", g.vil.filter(func(v): return int(v.get("mate", -1)) >= 0).size() / 2, " ortalama keyif ", int(g.avg_hap()))
		var reqs := []
		for x in Game.TECH:
			if x.has("up") and x.up == g.age + 1:
				for r in g.age_reqs(x):
					if not r[1]:
						reqs.append("%s %s/%s" % [r[0], r[2], r[3]])
		print("  sonraki çağ eksik: ", reqs)
	quit()
