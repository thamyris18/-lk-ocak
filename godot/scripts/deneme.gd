extends RefCounted
## Deneme sahneleri: #demozincir<bölüm> (bölümler: maden, orman, kule, et, agil, tarla, depo, yikim [yikimalan, yikimguc, yikimkucuk], koy<çağ>; sonuna "kart", "kis", "canli" eklenebilir)

static func zincir(main, hs: String) -> void:
	var g: Game = main.g
	var view = main.view
	g.age = 4
	for k in ["bakir", "tunc", "saban", "tekerlek", "dokuma", "evcil", "yay", "kemik", "deri", "kurutma", "tutsu", "sal", "okucu", "bakir_silah", "tunc_silah"]:
		g.tech[k] = true
	g.tool_tier = 3
	g.tut = -1
	for b in g.bld.duplicate():
		if b.k == "anit":
			g.remove_bld(b)
	g.won = false
	g.epic = {}
	g.raid_at = -1
	g.horde_at = -1
	for o in g.burning + g.bburn:
		o.burn = 0.0
	g.burning = []
	g.bburn = []
	g.camp = null
	g.bodies = []
	g.raiders = []
	g.wolves = []
	g.bears = []
	g.event = null
	g.mgr.on = false
	var c := Vector2i(Game.N / 2, Game.N / 2)
	var bul := false
	for r in range(12, 60, 3):   # düz, boş bir alan
		for q in 24:
			var w := c + Vector2i(roundi(cos(q * TAU / 24) * r), roundi(sin(q * TAU / 24) * r))
			var ok := true
			for y in range(-7, 9):
				for x in range(-7, 9):
					ok = ok and g.inb(w.x + x, w.y + y) and g.T(w.x + x, w.y + y).t == "g" and not g.T(w.x + x, w.y + y).get("hl", false) and g.bld_at[(w.y + y) * Game.N + w.x + x] == null
			if ok:
				c = w
				bul = true
				break
		if bul:
			break
	g.reveal(c.x, c.y, 18)
	for y in range(c.y - 7, c.y + 9):
		for x in range(c.x - 7, c.x + 9):
			var o = g.res_at[y * Game.N + x]
			if o != null:
				g.res_at[y * Game.N + x] = null
				g.res.erase(o)
				g.res_k[o.k].erase(o)
	g.vil = g.vil.slice(0, 2)
	for q in 6:
		g.add_vil(c.x, c.y)
	for q in g.vil.size():
		var v: Dictionary = g.vil[q]
		v.x = c.x - 2.0 + q * 0.6
		v.y = c.y + 2.5
		v.path = []
		v.job = null
	g.st.merge({"cu": 9, "sn": 6, "yk": 80, "li": 20, "et": 60, "w": 120, "s": 40, "f": 60, "ta": 60, "b": 12, "sm": 40, "hd": 6, "h": 12, "fl": 5, "ok": 0}, true)
	g.day = Game.SDAYS * 3 + 1 if hs.contains("kis") else 21
	g.snow = 1.0 if hs.contains("kis") else 0.0
	g.t = (g.day + 0.3) * Game.DAY
	g.last_event = g.day
	g.wolf_roll = g.day
	var sec = null
	var adim := 160
	var kay := Vector2(0.5, 0.5)
	var yak := 2.2
	if hs.contains("maden"):
		sec = g.add_bld("dokum", c.x - 3, c.y, true)
		g.add_bld("tezgah", c.x, c.y - 1 + 3, true)
		var r = g.add_bld("rack", c.x + 3, c.y, true)
		r.lv = 2
		g.want = {"dokum": 2, "doku": 2, "kurut": 1}
	elif hs.contains("orman"):
		sec = g.add_bld("forester", c.x, c.y, true)
		g.want = {"orman": 2}
		for q in 20:
			var i: int = c.x - 4 + (q * 5) % 9
			var j: int = c.y - 4 + (q * 7) % 9
			if (i + j) % 2 == 0 and g.can_place(i, j) and absi(i - c.x) + absi(j - c.y) > 1:
				var o = g.Orm.ekle(g, i, j, 12 if q % 3 == 0 else 0, [2, 9, 17][q % 3], q % 2)
				if o.amt == 0:
					o.fd = true
		yak = 1.5
	elif hs.contains("kule"):
		var t1 = g.add_bld("tower", c.x - 1, c.y + 1, true)
		t1.ok = 0
		sec = t1
		var t2 = g.add_bld("tower", c.x + 4, c.y + 1, true)
		t2.ok = 22
		g.add_bld("workshop", c.x + 1, c.y + 4, true)
		g.want = {"guard": 1, "tool": 1}
		if hs.contains("canli") or hs.contains("tasi"):
			g.st.ok = 24
			adim = 90
	elif hs.contains("et"):
		g.add_bld("rack", c.x - 3, c.y, true)
		g.Yig.birak(g, c.x + 0.5, c.y + 0.5, {"et": 30, "hd": 3, "b": 6})
		g.Yig.birak(g, c.x + 2.5, c.y - 0.5, {"hd": 2, "b": 3})
		sec = g.add_bld("store", c.x + 4, c.y + 3, true)
		adim = 70
		yak = 2.6
	elif hs.contains("agil"):
		sec = g.add_bld("pen", c.x, c.y, true)
		for tp in ["goat", "goat", "sheep", "ox"]:
			g.wild.append(g._wild(tp, c.x + (1.5 if tp == "ox" else 0.5), c.y + (0.1 if tp == "ox" else 0.5), sec))
		g.want = {"herd": 1}
		yak = 2.6
	elif hs.contains("tarla"):
		var pen = g.add_bld("pen", c.x - 5, c.y - 4, true)
		g.wild.append(g._wild("ox", pen.i + 0.5, pen.j + 0.5, pen))
		var f = g.place_field(Rect2i(c.x - 3, c.y - 2, 8, 4))
		if f != null:
			for b in g.bld:
				if b.k == "field":
					b.done = true
					b.stage = "empty"
		g.st.to_arpa = 40
		g.want = {"farm": 3}
		for q in 3:   # sürmeye başlamış olsunlar
			g.vil[q].x = c.x - 3.0
			g.vil[q].y = c.y - 1.5 + q
		g.t = (20 + 0.3) * Game.DAY
		g.day = 20
		adim = 45
		yak = 2.4
	elif hs.contains("yikim"):   # sökülen ve güçlendirilen yapılar, alan çizme, tarla küçültme
		g.tech.kazik = true
		g.tech.age2 = true
		for q in 9:
			g.add_bld("fence", c.x - 4 + q, c.y - 3, true)
		for q in 5:
			g.add_bld("fence", c.x + 4, c.y - 2 + q, true)
			g.add_bld("road", c.x - 1 + q, c.y + 3, true)
		var h1 = g.add_bld("hut", c.x - 1, c.y - 1, true)
		g.add_bld("rack", c.x + 2, c.y, true)
		var f = g.place_field(Rect2i(c.x - 6, c.y - 1, 4, 6))
		for b in g.bld:
			if b.k == "field":
				b.done = true
				b.stage = "growing"
				b.g = Game.GROW * 0.7
		g.want = {}
		sec = h1
		if hs.contains("alan"):
			g.Yik.isaret(g, h1, true)
			adim = 0
			main.set_mode.call_deferred("yik")
		elif hs.contains("guc"):
			sec = g.bld_at[(c.y - 3) * Game.N + c.x + (2 if hs.contains("liste") else 0)]
			if hs.contains("liste"):
				(func(): main.ui.acts_role = true).call_deferred()
			var L: Array = g.Yik.bitisik(g, g.bld_at[(c.y - 3) * Game.N + c.x - 4])
			g.Yik.guclendir(g, L.slice(0, 5), "swall")
			adim = 60
		elif hs.contains("kucuk"):
			adim = 0
			(func():
				main.grow_field(f)
				view.fr = Rect2i(view.fr.position + Vector2i(0, 1), view.fr.size - Vector2i(1, 1))
				main._field_sync()).call_deferred()
		else:
			g.Yik.isaret(g, h1, true)
			for q in 5:
				g.Yik.isaret(g, g.bld_at[(c.y - 2 + q) * Game.N + c.x + 4], true)
				g.Yik.isaret(g, g.bld_at[(c.y + 3) * Game.N + c.x - 1 + q], true)
			adim = 420 if hs.contains("yigin") else 90
		yak = 1.6
	elif hs.contains("koy"):   # ev çeşitleri, avlular, tarla ve korkuluk: #demozincirkoy<çağ 0-4>[kis]
		g.age = int(hs.get_slice("koy", 1).left(1))
		view._bn_age = -1
		for q in 9:
			var b = g.add_bld("hut", c.x - 5 + (q % 3) * 3, c.y - 6 + (q / 3) * 3, true)
			b.lv = 2 if g.age >= 2 and q % 4 == 1 else 1
		g.add_bld("store", c.x + 4, c.y - 4, true)
		g.add_bld("store", c.x + 4, c.y - 2, true).lv = 2
		for q in 2:
			g._add_parcels(Rect2i(c.x - 6 + q * 5, c.y + 3, 4, 4), 900 + q, true)
		for b in g.bld:
			if b.k == "field" and b.fg == 901 and not hs.contains("kis"):
				b.stage = "ripe"
				b.g = 1.0
		adim = 0
		kay = Vector2(-0.5, 0.0)
		yak = 1.7
	elif hs.contains("bos"):   # boştaki köylüler ve iş renkleri: #demozincirbos
		for v in g.vil:
			v.job = null
			v.path = []
			v.carry = null
		for q in 4:
			g.add_vil(c.x + 2.5, c.y - 1.5, true)
		for q in 6:
			g.add_vil(c.x + 0.5, c.y + 0.5)
		for v in g.vil:
			v.sick = 0
		var L: Array = g.vil.filter(func(v): return not v.child)
		var C: Array = g.vil.filter(func(v): return v.child)
		var sira := [["sohbet", -3, 1, 2], ["sohbet", 1, 3, 3], ["asik", -1, 3, 2], ["yont", -3, -2, 1], ["otur", 3, 1, 1], ["masal", 2, -2, 1]]
		var n := 0
		var rl := ["wood", "farm", "gather", "", "water", "potter", "", "herd", "tool", "heal", "", "hunt"]
		for e in sira:
			for q in e[3]:
				if n < L.size():
					var v: Dictionary = L[n]
					v.role = rl[n % rl.size()]
					v.x = c.x + e[1] + 0.5
					v.y = c.y + e[2] + 0.5
					v.job = {"type": "bos", "k": e[0], "i": c.x + e[1], "j": c.y + e[2], "n": q, "ph": "work", "pt": 300.0, "bk": 0.1 if e[0] == "masal" else 1e9, "tek": 0.0, "say": e[3], "sira": q}
					n += 1
		for q in mini(4, C.size()):
			C[q].x = c.x + 2.5
			C[q].y = c.y - 1.5
			C[q].job = {"type": "bos", "k": "masal", "i": c.x + 2, "j": c.y - 2, "n": q + 1, "ph": "work", "pt": 300.0, "bk": 1e9, "tek": 0.0, "say": 5, "sira": q + 1}
		for v in L:
			if v.job != null and v.job.k == "masal":
				v.job.bk = 1e9
				v.job.say = 5
				v.age = 60.0
		g.t = g.day * Game.DAY + Game.DAY * 0.4
		kay = Vector2(0.8, 0.8)
		yak = 1.75
		adim = 20
	elif hs.contains("istek"):   # köylülerin istek balonları: #demozinciristek[kart|depo]
		for v in g.vil:
			v.job = null
			v.path = []
			v.sick = 0
		g.st.merge({"w": 90, "s": 6, "f": 200}, true)
		g.istek = Game.Ist.bos()
		var yr := [[-2.5, 1.5, "zemin"], [1.5, 2.5, "temel"], [3.0, -0.5, "mesale"]]
		for q in 3:
			Game.Ist.yeni(g, yr[q][2])
			var iv: Dictionary = g.vil_by_id(int(g.istek.l[q].v))
			iv.x = c.x + yr[q][0]
			iv.y = c.y + yr[q][1]
			iv.job = {"type": "bos", "k": "otur", "i": floori(iv.x), "j": floori(iv.y), "n": 0, "ph": "work", "pt": 300.0, "bk": 1e9, "tek": 0.0, "say": 1, "sira": q}
		g.t = g.day * Game.DAY + Game.DAY * 0.4
		sec = g.vil_by_id(int(g.istek.l[0].v))
		adim = 2
		yak = 1.3
	elif hs.contains("avyuz"):   # avcı avını yüzüyor, malı yığında: #demozinciravyuz
		for q in 3:
			var av: Dictionary = g.vil[q]
			av.role = "hunt"
			av.sick = 0
			av.x = c.x + [-3.0, 2.2, 0.4][q]
			av.y = c.y + [2.4, 3.2, -3.4][q]
			av.job = {"type": "hunt", "yl": 20.0}
			Game.Yig.av(g, av, av.x + 0.35, av.y + 0.1, [{"et": 10, "hd": 1, "b": 2}, {"et": 3, "hd": 1}, {"et": 60, "hd": 3, "b": 8}][q])
			av.timer = 90.0
		sec = g.vil[0]
		adim = 2
		yak = 1.9
	elif hs.contains("arayis"):   # Gelişim › Arayışlar: #demozincirarayiskart, süren arayış …arayiskart2
		g.age = maxi(g.age, 1)
		g.kp = 60
		g.arayis = Game.Ara.bos()
		g.arayis.kad = {"sap": 2, "sepet": 1, "patika": 1, "ezgi": 3, "kum": 1}
		g.arayis.n = 8
		Game.Ara.oner(g)
		if hs.contains("2"):
			Game.Ara.basla(g, g.arayis.sec[0])
			g.arayis.bas = g.day - 3
		(func():
			main.ui.tree.open()
			main.ui.tree.set_tab("ara")).call_deferred()
	elif hs.contains("kus"):   # #demozincirkus<yön 0-7>: kaz sürüsü, sıçrayan balıklar, yüzen ördekler (donuk kare)
		var en := 1e9
		for j in range(8, Game.N - 8):
			for i in range(8, Game.N - 8):
				if g.wd[j * Game.N + i] >= 3 and Vector2(i - c.x, j - c.y).length() < en:
					en = Vector2(i - c.x, j - c.y).length()
					kay = Vector2(i - c.x + 0.5, j - c.y + 0.5)
		g.reveal(c.x + kay.x, c.y + kay.y, 14)
		adim = 4
		yak = 3.0
	elif hs.contains("depo"):
		g.st.merge({"hd": 40, "fl": 40, "w": g.scap(), "ke": 30, "bk": 7, "tn": 3, "tz": 5, "km": 6}, true)
	if not hs.contains("bos"):
		g.assign_roles()
	g.speed = 1
	for q in adim:
		g.update(0.05)
	g.speed = 1 if hs.contains("canli") else 0
	main.cam.position = Game.iso(c.x + kay.x, c.y + kay.y) + Vector2(0, -14)
	if not hs.contains("kart") and not hs.contains("depo") and not hs.contains("yikimalan") and not hs.contains("yikimkucuk") and main.ui != null:
		(func(): main.ui.visible = false).call_deferred()
	main.cam.zoom = Vector2.ONE * yak
	if hs.contains("kart"):
		view.sel = sec
	if hs.contains("depo"):
		main.ui.show_depo.call_deferred()
	if hs.contains("kus"):
		var o: Vector2 = main.cam.position
		(func():
			var y := hs.right(1).to_int()
			view.birds = {"p": o + Vector2(0, -38), "v": Vector2.ZERO, "y": y, "a": y * PI / 4.0, "n": 7, "t": 0.0, "life": 1e9}
			view.fishfx = [0.08, 0.3, 0.5, 0.7, 0.92].map(func(u): return {"p": o + Vector2(-70 + 150 * u, 34), "t0": view.rt - 0.8 * u, "dx": 10.0 if y < 4 else -10.0})
			view.set_process(false)
			view.queue_redraw()).call_deferred()

## doğa ve mevsim ayrıntıları: #demodoga-findik (sonbahar), -sepet[kis], -iz (karda ayak izi), -mezar[kis], -kopek, -kavur (akşam ocağı)
static func doga(main, hs: String) -> void:
	var g = main.g
	g.tut = -1
	g.raiders = []
	g.wolves = []
	g.bears = []
	g.trader = null
	g.faith = "toprak"
	g.faith_ask = false
	g.event = null
	g.bodies = []
	g.seen.fill(1)
	var kis: bool = hs.ends_with("kis") or hs.contains("-iz")
	g.day = g.SDAYS * (3 if kis else 2) + 1
	g.snow = 1.0 if kis else 0.0
	g.t = (g.day + (0.9 if hs.contains("kavur") else 0.3)) * g.DAY
	var f: Dictionary = g.fire()
	var A: Array = g.vil.filter(func(v): return not v.child)
	for v in g.vil:
		v.job = null
		v.path = []
		v.carry = null
	var o := Vector2(f.i + 0.5, f.j + 0.5)
	var yak := 2.4
	if hs.contains("findik"):
		var L: Array = g.yemis.duplicate()
		L.sort_custom(func(a, b): return g.d2(a.i, a.j, f.i, f.j) < g.d2(b.i, b.j, f.i, f.j))
		for n in 6:   # yan yana dizilsin
			var e: Dictionary = L[n]
			for q in 200:
				var i: int = f.i + 5 + (n % 3) * 2 + q % 7
				var j: int = f.j - 2 + (n / 3) * 2 + q / 7
				if g.Sifa._uygun(g, i, j) and not g.yemis.any(func(w): return w.i == i and w.j == j):
					e.i = i
					e.j = j
					break
			e.k = [0, 1, 0, 2, 0, 1][n]
			e.r = 99 if n == 4 else 0
			if n < 4:
				A[n].role = "gather"
				A[n].x = e.i + 0.5
				A[n].y = e.j + 0.5
				A[n].job = {"type": "yemis", "o": e, "ph": "go"}
			o += (Vector2(e.i + 0.5, e.j + 0.5) - o) / (1.0 if n == 0 else n + 1.0)
	elif hs.contains("sepet"):
		var n := 0
		for r in range(3, 45):
			for q in 40:
				var a := TAU * q / 40.0
				var e: Dictionary = g.Bal.bul(g, f.i + int(cos(a) * r), f.j + int(sin(a) * r)) if n < 4 and g.inb(f.i + int(cos(a) * r), f.j + int(sin(a) * r)) else {}
				if e.is_empty() or (n > 0 and g.d2(e.i, e.j, o.x, o.y) > 90.0):
					continue
				var b: Dictionary = g.Bal.ekle(g, e, n != 3)
				b.bk = [6.0, 0.0, 5.0, 0.0][n]
				b.prog = 1.5
				if n == 0:
					o = Vector2(e.i, e.j)
				if n in [0, 2]:
					var k: Vector2i = g.Bal.kiyi(b)
					A[n].x = k.x + 0.5
					A[n].y = k.y + 0.5
					A[n].job = {"type": "sepet", "b": b, "ph": "go"}
				n += 1
	elif hs.contains("mezar"):
		var b = null
		for q in 300:
			var i: int = f.i + 4 + q % 9
			var j: int = f.j + 3 + q / 9
			if b == null and g.can_place(i, j, "grave"):
				b = g.add_bld("grave", i, j, true)
		b.gn = 4
		g.anma.c = [[int(b.i), int(b.j), g.day, 3, 1 if kis else 0]]
		A[0].x = b.i + 0.3
		A[0].y = b.j + 1.2
		A[0].job = {"type": "anma", "b": b, "ad": "Umay", "ph": "go"}
		o = Vector2(b.i + 0.5, b.j + 0.5)
		yak = 3.0
	elif hs.contains("kopek"):
		g.tech["kopek"] = 1
		for q in 2:
			g.dogs.append(g.Kpk.kur(g, g.kopek_yap(f.i + 2.5 + q, f.j + 2.5)))
			g.dogs[-1].ds = q
		g.Kpk.dogur(g, 2, g.dogs.duplicate())
		for q in 2:
			var c: Dictionary = g.add_vil(f.i + 1.5 + q, f.j + 3.0, true)
			c.age = 8.0
		main.view.sel = g.dogs[-1]
	elif hs.contains("iz"):
		g.spawn_herds(g.rng_from(5))
		var yn := 0
		g.wild = g.wild.filter(func(a): return a.t != "mammoth")
		for a in g.wild.slice(0, 5) + g.deer.slice(0, 5):
			a.x = o.x + 5.0 + (yn % 4) * 1.3
			a.y = o.y - 3.0 + (yn / 4) * 1.5
			yn += 1
		for n in A.size():
			A[n].x = o.x + 3.0
			A[n].y = o.y - 2.0 + n
			g.go_to(A[n], int(o.x) + 12, int(o.y) - 4 + n * 2)
			A[n].job = {"type": "goto", "ph": "go"}
		o += Vector2(6, 0)
	elif hs.contains("kavur"):
		g.st.fi = 60
		g.hearth_d = -1
	main.cam.position = Game_iso(o)
	main.cam.zoom = Vector2(yak, yak)
	(func(): g.speed = 1).call_deferred()

static func Game_iso(p: Vector2) -> Vector2:
	return Vector2((p.x - p.y) * 32.0, (p.x + p.y) * 16.0)
