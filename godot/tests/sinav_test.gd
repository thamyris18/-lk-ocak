extends "res://tests/gec_test.gd"
## Orta oyun ölçümü: kayıtlı köyden sürdürür, üç oyuncu tipi: 0 dalgın (yalnız ev ve tarla), 1 olağan bot, 2 hazırlanan
## (sınav listesindeki eksikleri giderir). -- <gün sayısı> <kayıt.json> <tip> <zorluk>

var tip := 1

func want_list() -> Array:
	var w := super()
	if tip == 0:   # hiçbir şeyi köyle birlikte büyütmez
		w = w.filter(func(k): return k in ["hut", "field", "store"] or g.count(k) < 1)
	elif tip == 2:
		var s := Game.Sinav.simdi(g)
		if not s.is_empty():
			var e := {"Kuyu": "well", "Sulanan tarla": "well", "Şifacı kulübesi": "healer", "Şifalı ot": "otcu", "Boş yatak": "hut", "Depo": "store", "Köpek": "lodge", "Gözetleme kulesi": "tower", "Savaşçı": "lodge"}
			for q in Game.Sinav.isler(g, s.k):
				if q[0] == "Savaşçı" and g.slots("hunt") >= int(q[2]):
					continue
				if not Game.Sinav.tamam(q) and e.has(q[0]):
					w.push_front(e[q[0]])
	return w

func spot(k: String) -> Vector2i:
	if tip == 2 and k == "well" and Game.Sinav.simdi(g).get("k", "") == "kurak":   # kuyu susuz tarlanın yanına
		for b in g.bld:
			if b.k == "field" and b.done and not b.wet:
				for a in 25:
					var i: int = b.i + a % 5 - 2
					var j: int = b.j + a / 5 - 2
					if g.can_place(i, j, k):
						return Vector2i(i, j)
	return super(k)

func hazirlan() -> void:
	var s := Game.Sinav.simdi(g)
	var f := "denge"
	if not s.is_empty():
		var a := Game.Sinav.isler(g, s.k)
		for q in a:
			if Game.Sinav.tamam(q):
				continue
			if q[0] in ["Savaşçı", "Silahlı savaşçı"]:
				f = "savunma"
			elif q[0] in ["Kışlık yiyecek"]:
				f = "yiyecek"
			elif q[0] == "Ambar":
				for b in g.bld:
					if b.k == "store" and b.lv < 2 and not b.up and g.can_upgrade(b) == "ok":
						g.upgrade(b)
						break
	g.mgr.f = f

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	tip = int(a[2])
	seed(77 + tip)
	g = Game.new()
	g.load_data(JSON.parse_string(FileAccess.get_file_as_string(a[1])))
	g.diff = int(a[3])
	g.mgr = {"on": true, "f": "denge"}
	if tip == 0:   # iyi kurulmuş köyün kaydından başlıyor: dalgın oyuncunun köyünde her binadan bir tane olurdu
		for k in ["well", "healer", "otcu", "tower", "odunluk", "lodge"]:
			var a0 := g.bld.filter(func(b): return b.k == k)
			for q in range(1, a0.size()):
				g.remove_bld(a0[q])
		g.st.kc = mini(g.st.kc, g.vil.size() / 3)
	var bas := g.day
	var last := g.day
	var ad2 := "%s tip%d z%d" % [a[1].get_file().get_basename(), tip, g.diff]
	var top := 0.0
	var enaz := 100.0
	var gn := 0
	var dn0: int = g.stats.get("deaths", 0)
	var dc0: Dictionary = g.stats.get("dc", {}).duplicate()
	var krz0: int = g.stats.get("crises", 0)
	var pop0 := g.vil.size()
	g.toast.connect(func(m, _b):
		for k in ["Eksik:", "Zorlu kış:", "Büyük kuraklık:", "Salgın:", "Fare yılı:", "yıkamadı", "BÜYÜK AKIN", "ateş verdi", "yanıp kül"]:
			if k in m and not "3 gün" in m or "Eksik:" == k and k in m:
				print(ad2, " g", g.day, " k", g.vil.size(), " keyif", int(g.avg_hap()), " | ", m)
				break)
	while g.day < bas + int(a[0]) and not g.over:
		g.update(0.1)
		if g.event != null:
			g.resolve_event(2 if str(g.event.get("id", "")) == "gocmen" and not g.forecast().ok_food else (1 if tip == 2 and g.event.id == "sinav" and not g.event.ek.is_empty() else 0))
		if g.day == last:
			continue
		last = g.day
		player_day()
		gec_day()
		if tip == 2:
			hazirlan()
		if Game.Saga.git_neden(g) == "":
			Game.Saga.git(g)
		top += g.avg_hap()
		enaz = minf(enaz, g.avg_hap())
		gn += 1
	var dc := {}
	for k in g.stats.get("dc", {}):
		if g.stats.dc[k] > dc0.get(k, 0):
			dc[k] = g.stats.dc[k] - dc0.get(k, 0)
	if g.over:
		print("DAĞILDI")
	print("SONUÇ %s: gün %d→%d nüfus %d→%d çağ%d ölüm %d %s · keyif ort %.0f en az %.0f · kriz %d · sınav %d tam %d · yiyecek %d · dağıldı %s" % [ad2, bas, g.day, pop0, g.vil.size(), g.age, g.stats.get("deaths", 0) - dn0, dc, top / maxi(1, gn), enaz, g.stats.get("crises", 0) - krz0, g.sinav.n, g.sinav.tam, g.yiyecek(), g.over])
	quit()
