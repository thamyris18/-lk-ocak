extends SceneTree
## Hikâye zinciri denetimi: her hikâyeyi her seçim yoluyla baştan sona oynatır (yolculuklar gerçek simülasyonla).
## godot --headless --path godot -s tests/saga_test.gd [-- kardes]   (bir hikâye ya da "genel"; altı hikâye ayrı ayrı koşulursa hızlı biter)
const Saga := preload("res://scripts/saga.gd")
const Sahne := preload("res://scripts/sahne.gd")
var ok := []

func kur(tohum: int) -> Game:
	seed(tohum)
	var g := Game.new()
	g.seed_override = tohum
	g.fresh_game()
	g.tut = -1
	g.age = 4
	g.day = 100
	g.t = (100 + 0.1) * Game.DAY
	g.trader_next = 9999
	g.raid_at = 9999
	g.want = {}
	var f := g.fire()
	for k in 6:
		g.add_vil(f.i + 1.5, f.j + 1.5)
	for k in ["shaman", "lodge", "fish", "field"]:
		g.add_bld(k, f.i + 4, f.j + 4 + ["shaman", "lodge", "fish", "field"].find(k), true)
	return g

func bolluk(g: Game) -> void:
	for r in ["w", "s", "f"]:
		g.st[r] = 900
	g.st.wa = 100
	g.wolves = []
	g.bears = []
	g.raiders = []
	g.horde_at = -1
	for v in g.vil:
		v.hunger = 0.0
		v.sick = 0
		v.age = mini(v.age, 40)

## bir hikâyeyi verilen seçim yoluyla oynar; hata yazısı ya da "" döner
func oyna(k: String, yol: Array, g: Game, kayit := false) -> String:
	g.saga = Saga.bos()
	g.saga.done = Saga.SAGA.map(func(s): return s.k).filter(func(x): return x != k)
	g.saga.next = 1
	var n := 0
	for tur in 260:
		bolluk(g)
		g.event = null
		g.succ = false
		g.faith_ask = false
		g.last_event = g.day - 3
		Saga.gun(g)
		if Saga.sira(g):
			g.event = Saga.kart(g)
			var e: Dictionary = g.event
			if e.t == "" or e.d.contains("{") or not Sahne.S.has(e.sc) and not Sahne.ES.has(e.sc):
				return "kart bozuk %s %s" % [e.t, e.sc]
			if e.d.length() > 290:
				return "metin uzun: %s (%d)" % [e.t, e.d.length()]
			for o in e.o:
				if o.length() > 52:
					return "seçenek uzun: %s" % o
			var kac: int = yol[n] if n < yol.size() else 0
			n += 1
			if kayit:      # kart açıkken kaydet ve yükle
				var g2 := Game.new()
				g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
				g = g2
			g.resolve_event(mini(kac, e.o.size() - 1))
			if g.saga.k == "":
				var son: bool = g.saga.book.size() >= 5
				return "" if son or kac == 1 and n == 1 else "erken bitti"
		if g.saga.ph == "is":
			if kayit:
				var g3 := Game.new()
				g3.load_data(JSON.parse_string(JSON.stringify(g.ser())))
				g = g3
			var tk: Dictionary = g.saga.tk
			match str(tk.t):
				"c": g.qc_add(tk.c)
				"cult": g.cult += 20.0
				"b":
					for q in int(tk.n) + 1:
						g.add_bld(tk.b, g.fire().i - 6 - q, g.fire().j + 6 + tur % 5, true)
				"yer":
					var w: String = Saga.git(g)
					if w != "":
						return "kafile çıkamadı: %s (%s)" % [w, tk.ad]
					var c0: int = g.saga.c
					g.t = (g.day + 0.05) * Game.DAY
					for q in 1500:
						g.update(0.1)
						if g.saga.c != c0:
							break
					if g.saga.c == c0:
						return "kafile varamadı: %s" % str(g.saga.site)
			Saga.yokla(g)
		g.day += 1
		g.t = (g.day + 0.1) * Game.DAY
	return "bitmedi: bölüm %d %s %s" % [g.saga.c, g.saga.ph, g.saga.tk]

func _init():
	var t0 := Time.get_ticks_msec()
	var tohum := 5
	var a := OS.get_cmdline_user_args()
	var tek: String = a[0] if a.size() > 0 else ""
	for s in Saga.SAGA:
		tohum += 5
		if tek != "" and tek != s.k:
			tohum += 5
			continue
		for yol in [[0, 0, 0, 0, 0], [0, 1, 1, 1, 1], [0, 0, 1, 1, 0], [0, 1, 0, 0, 1], [1]]:
			var g := kur(tohum)
			tohum += 1
			var r := oyna(s.k, yol, g, yol == [0, 1, 1, 1, 1])
			ok.append(["%s %s %s (%.1f sn)" % [s.n, yol, r, (Time.get_ticks_msec() - t0) / 1000.0], r == ""])
			print(ok[-1])
	if tek == "" or tek == "genel":
		_genel()
	var bad := ok.filter(func(x): return not x[1])
	for x in bad:
		print("HATA " + x[0])
	print("sonuç: %d/%d · %.0f sn" % [ok.size() - bad.size(), ok.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	quit()

func _genel() -> void:
	# hiçbir şey yapmayan oyuncuda da takılmaz
	var gp := kur(77)
	gp.saga.next = 1
	var gun := 0
	while gp.saga.done.size() < 1 and gun < 700:
		bolluk(gp)
		for r in ["w", "s", "f"]:
			gp.st[r] = 0
		gp.last_event = gp.day - 3
		Saga.gun(gp)
		if gp.saga.ph == "kart" and Saga.sira(gp):
			gp.event = Saga.kart(gp)
			gp.resolve_event(0)
			gp.event = null
		gp.day += 1
		gun += 1
	ok.append(["işi yapmayan köyde hikâye takılmaz (%d gün)" % gun, gp.saga.done.size() == 1])
	# eski kayıt, yapı yasağı, çağ ve kip şartı
	var ge := kur(78)
	var d: Dictionary = JSON.parse_string(JSON.stringify(ge.ser()))
	d.erase("saga")
	d.erase("marks")
	var ge2 := Game.new()
	ge2.load_data(d)
	ok.append(["hikâyesiz eski kayıt açılır", ge2.saga.k == "" and ge2.marks.is_empty()])
	ge2.marks = [{"i": Game.N / 2 + 6, "j": Game.N / 2, "hk": "halka"}]
	ok.append(["hikâye yerine inşa edilmez", not ge2.can_place(Game.N / 2 + 7, Game.N / 2 + 1)])
	var gy := kur(79)
	gy.age = 0
	for q in 30:
		Saga.gun(gy)
		gy.day += 1
	ok.append(["ilk çağda hikâye yok", gy.saga.k == ""])
	gy.age = 1
	gy.scen = "kosu"
	for q in 30:
		Saga.gun(gy)
		gy.day += 1
	ok.append(["koşuda hikâye yok", gy.saga.k == ""])
