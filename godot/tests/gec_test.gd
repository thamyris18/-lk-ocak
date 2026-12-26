extends "res://tests/bal_test.gd"
## Geç oyun testi: bal_test'in oyuncusu + pazar, ticaret yolu, ittifak, keşif ve anıt; üç zafere kadar oynar.
## Her 25 günde bir satırı hemen dosyaya yazar, 200 günde bir kaydı saklar (sonradan oradan sürdürülebilir).
## godot --headless --path godot --script res://tests/gec_test.gd -- <gün> <tohum> <zorluk> <klasör> [kayıt.json]

var out: FileAccess
var ad := ""

func yaz(s: String) -> void:
	out.store_line(s)
	out.flush()

func want_list() -> Array:
	var w := super()
	if g.tech.has("ticaret") and g.count("market") < 1:
		w.push_front("market")
	if g.age >= 4 and g.count("anit") < 1:
		w.push_front("anit")
	return w

func gec_day() -> void:
	for tb in g.tribes:
		if not tb.found:
			continue
		if tb.rel < -20 and g.sofra() > g.vil.size() * 8 and g.st.h >= 20:
			g.tribe_peace(tb)
		elif g.age >= 3 and tb.rel < Game.ALLY_REL and not tb.get("al", false) and g.forecast().ok_food and g.sofra() > g.vil.size() * 6:
			g.tribe_gift(tb)
		if g.tribe_route_why(tb) == "":
			g.tribe_route(tb)
		if g.tribe_ally_why(tb) == "":
			g.tribe_ally(tb)
	if g.day % 6 == 0 and g.age >= 1 and g.tribes.any(func(q): return not q.found):
		for v in g.vil:
			if not v.child and not v.sick and v.role == "" and g.send_scout(v):
				break

## imece: boşta kalan çoksa tapınak, göç, kervan (oyuncunun yapacağı gibi)
var imk := {}
func imece_day() -> void:
	if OS.get_environment("IMECE") == "0" or not Game.Ime.acik(g):
		return
	if Game.Ime.tap_neden(g) == "" and g.imece.aday.is_empty():
		var w := ""
		if g.imece.tap.is_empty():
			w = Game.Ime.oner(g, "tapinak")
		if w == "":
			w = Game.Ime.tap_basla(g)
		yaz("   g%d tapınak %s" % [g.day, "başladı" if w == "" else w])
	if Game.Ime.goc_neden(g) == "":
		var w := Game.Ime.oner(g, Game.Ime.TIP.keys()[g.imece.koy.size()])
		if w == "":
			w = Game.Ime.goc(g)
		yaz("   g%d göç %s" % [g.day, w if w != "" else g.imece.koy[-1].ad])
	for h in Game.Ime.hedefler(g):
		if g.day % 3 == 0 and g.st.ta > g.vil.size() * 20:
			var b := 2 if Game.Ime.kerv_neden(g, h.h, "ta", 2) == "" else 0
			if Game.Ime.kerv_basla(g, h.h, "ta", b, ["mal", "dost", "bilgi"][g.day % 3 if b == 0 else 0]) == "":
				imk.kerv = int(imk.get("kerv", 0)) + 1

func imece_satir() -> String:
	var I: Dictionary = g.imece
	return "   imece: çalışan %d boş %d tap %s %%%d kervan %d/%d köy %s" % [Game.Ime.calisan(g), g.free_count(), str(I.tap.get("ev", "-")), Game.Ime.yuzde(g), I.kerv.size(), int(I.kn), str(I.koy.map(func(q): return "%s n%d b%d s%d" % [q.ad, q.n, q.bag, q.sv]))]

func satir(ms: float, dc0: Dictionary) -> String:
	var dc: Dictionary = g.stats.get("dc", {})
	var fk := []
	for k in dc:
		if int(dc[k]) > int(dc0.get(k, 0)):
			fk.append("%s+%d" % [k, int(dc[k]) - int(dc0.get(k, 0))])
	var fc := g.forecast()
	var S := g.st
	var rc := {}
	for v in g.vil:
		var r: String = "çocuk" if v.child else (v.role if v.role != "" else "boş")
		rc[r] = rc.get(r, 0) + 1
	return "g%d m%d çağ%d k%d/%d | sofra%d(f%d et%d ke%d) ta%d un%d %dgün | yk%d w%d s%d su%d/%d | h%d hd%d b%d fl%d li%d km%d cu%d sn%d bk%d tn%d tz%d sm%d ot%d | kült%d bil%d keyif%d hasta%d soğuk%d | tarla%d kare | ölüm %s | %.0f ms/gün | dolu %s yığın%d | %s" % [
		g.day, g.season(), g.age, g.vil.size(), g.cap(), g.sofra(), S.f, S.et, S.ke, S.ta, S.un, fc.food_days, S.yk, S.w, S.s, S.wa, g.water_need(), S.h, S.hd, S.b, S.fl, S.li, S.km, S.cu, S.sn, S.bk, S.tn, S.tz, S.sm, S.ot,
		int(g.cult), g.kp, int(g.avg_hap()), g.vil.filter(func(v): return v.sick).size(), g.vil.filter(func(v): return v.cold).size(), g.count("field") * 4, ",".join(fk), ms, str(Game.Yig.dolu(g)), g.yig.size(), str(rc)]

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var days := int(a[0])
	var sd := int(a[1])
	ad = "%s/t%d-z%d" % [a[3], sd, int(a[2])]
	out = FileAccess.open(ad + ".txt", FileAccess.WRITE)
	seed(sd)
	g = Game.new()
	if a.size() > 4:
		g.load_data(JSON.parse_string(FileAccess.get_file_as_string(a[4])))
	else:
		g.seed_override = sd
		g.fresh_game()
		g.diff = int(a[2])
		g.tut = -1
		g.mgr = {"on": true, "f": "denge"}
	var last := g.day
	var ilk := {}
	var t0 := Time.get_ticks_msec()
	var dc0: Dictionary = g.stats.get("dc", {}).duplicate()
	var bit := days
	while g.day < bit and not g.over:
		g.update(0.1)
		if g.event != null:
			g.resolve_event(2 if str(g.event.get("id", "")) == "gocmen" and not g.forecast().ok_food else 0)
		if g.day == last:
			continue
		last = g.day
		player_day()
		gec_day()
		imece_day()
		if Game.Saga.git_neden(g) == "":
			Game.Saga.git(g)
		var olan := {"çağ%d" % g.age: true, "anıt": g.bld.any(func(b): return b.k == "anit" and b.done), "kültür": int(g.stats.get("cwin", 0)) == 1, "birlik": int(g.stats.get("uwin", 0)) == 1}
		for k in olan:
			if olan[k] and not ilk.has(k):
				ilk[k] = g.day
				yaz("*** g%d: %s" % [g.day, k])
				if ilk.has("anıt") and ilk.has("kültür") and ilk.has("birlik"):
					bit = mini(bit, g.day + 60)
		if g.day % 25 == 0:
			yaz(satir((Time.get_ticks_msec() - t0) / 25.0, dc0))
			yaz(imece_satir())
			t0 = Time.get_ticks_msec()
			dc0 = g.stats.get("dc", {}).duplicate()
		if g.day % 100 == 0:
			for x in Game.TECH:
				if x.has("up") and x.up == g.age + 1:
					yaz("   eksik: %s · hazırlık %s · kom %s" % [g.age_reqs(x).filter(func(q): return not q[1]).map(func(q): return "%s %s/%s" % [q[0], q[2], q[3]]), str(g.prep), g.tribes.map(func(t): return "%d%s%s%s" % [t.rel, "b" if t.found else "", "y" if t.get("tr", false) else "", "M" if t.get("al", false) else ""])])
			if g.age >= 4:
				yaz("   kom %s" % [g.tribes.map(func(t): return "%d%s%s%s" % [t.rel, "b" if t.found else "", "y" if t.get("tr", false) else "", "M" if t.get("al", false) else ""])])
		if g.day % 200 == 0:
			FileAccess.open("%s-g%d.json" % [ad, g.day], FileAccess.WRITE).store_string(JSON.stringify(g.ser()))
	yaz("BİTTİ gün %d köylü %d (en çok %d) çağ %d dağıldı %s · ilkler %s · ölümler %s · törenler %s · hikâye %s · akın %d" % [g.day, g.vil.size(), g.stats.get("maxpop", 0), g.age, g.over, ilk, g.stats.get("dc", {}), rit_n, g.saga.done, g.stats.get("raids", 0)])
	quit()
