extends "res://tests/foto_koylu.gd"
func dunya(e: Vector2) -> Vector2:
	return Vector2((e.x / 32.0 + e.y / 16.0) / 2.0, (e.y / 16.0 - e.x / 32.0) / 2.0)
func gir(su: int, sa: int, ge: float, yk: float) -> void:
	sutun = su; satir = sa; gen = ge; yuk = yk; idx = 0
func yaz(e: Vector2, ad: String) -> void:
	adlar.append([e + Vector2(-45, 9), ad])
func hayvan() -> void:
	gir(12, 11, 2000.0 / 2.3, 1200.0 / 2.3)
	for t in ["mammoth", "rhino", "bison", "horse", "rein", "mega", "boar", "ibex", "hare", "fox", "beaver", "ox", "goat", "sheep"]:
		var kac := 6 if t in ["ox", "goat", "sheep", "boar", "hare", "fox", "beaver", "ibex"] else 12
		for x in kac:
			var e := yeri() + orta; var w := dunya(e)
			var a: Dictionary = g._wild(t, w.x, w.y)
			a.face = -1 if x % 2 else 1
			if x % 6 < 3: a.tx = w.x + 3.0; a.ty = w.y; a.ad = x * 11.0
			elif x % 6 == 3: a.hit = 2.0 - 0.1 * x; a.hp -= 1; a.av = g.t
			if x == 5 and t in ["goat", "sheep"]: a.pk = 0.8
			g.wild.append(a)
			if x == 0: yaz(e, t)
func yirtici() -> void:
	gir(12, 8, 2000.0 / 2.6, 1200.0 / 2.6)
	for x in 12:
		var e := yeri() + orta; var w := dunya(e)
		g.wolves.append({"kind": "wolf", "x": w.x, "y": w.y, "hp": 3 - x % 3, "path": [Vector2(w.x + 3, w.y)] if x < 6 else [], "rt": 9.0, "bite": [0, 0, 0, 0, 0, 0, 0, 0.3, 0.6, 0.9, 1.2, 0.0][x], "an": x * 0.2, "face": 1 if x % 2 else -1, "leave": false, "tgt": null, "ag": 0.0, "ad": x * 5.0})
	yaz(orta + Vector2(-gen * 0.45, -yuk * 0.5 + 0.75 * yuk / satir), "kurt")
	for x in 12:
		var e := yeri() + orta; var w := dunya(e)
		g.bears.append({"kind": "bear", "x": w.x, "y": w.y, "hp": 6 - x % 3, "path": [Vector2(w.x + 3, w.y)] if x < 5 else [], "rt": 9.0, "bite": [0, 0, 0, 0, 0, 0, 1.6, 1.3, 1.7, 1.4, 0, 0][x], "an": 0.0, "ad": x * 9.0, "face": 1 if x % 2 else -1, "leave": false, "tgt": null, "life": 45.0})
	for x in 12:
		var e := yeri() + orta; var w := dunya(e)
		g.dogs.append({"x": w.x, "y": w.y, "path": [Vector2(w.x + 3, w.y)] if x < 5 else [], "rt": 9.0, "an": x * 0.7, "face": 1 if x % 2 else -1, "bite": 0.0, "run": x < 2, "ad": x * 6.0})
	for x in 12:
		var e := yeri() + orta; var w := dunya(e)
		var d: Dictionary = g._deer(w.x, w.y, 0)
		if x < 5: d.tx = w.x + 3; d.ty = w.y
		d.ad = x * 8.0; d.face = 1 if x % 2 else -1
		g.deer.append(d)
	for x in 24:
		var e := yeri() + orta; var w := dunya(e)
		var r := {"kind": "raider", "no": x, "x": w.x, "y": w.y, "hp": 6 if x % 4 else 3, "hpm": 6, "path": [Vector2(w.x + YON6[x % 7].x, w.y + YON6[x % 7].y)] if x < 14 else [], "rt": 9.0, "bite": 0.3, "an": x * 0.3, "face": 1 if x % 2 else -1, "leave": false, "tgt": null, "loot": null, "brk": 0.0, "fz": null, "life": 90.0, "af": x * 1.1, "chief": x in [3, 7, 10, 15, 19]}
		if x in [4, 5, 11]: r.loot = "f"
		if x >= 18: r.fz = {"i": int(w.x) + 1, "j": int(w.y)}
		g.raiders.append(r)
	for x in 4:
		var e := yeri() + orta; var w := dunya(e)
		g.caravans.append({"x": w.x, "y": w.y, "path": [Vector2(w.x + YON6[x].x, w.y + YON6[x].y)], "face": 1 if x % 2 else -1, "an": 0.3 * x, "wait": 0.0, "col": "e8a33c"})
		yeri()
	idx += 1
	var et := yeri() + orta; var wt := dunya(et)
	g.trader = {"x": wt.x, "y": wt.y, "until": g.day + 2, "offers": []}
func bitki() -> void:
	gir(12, 7, 2000.0 / 1.9, 1200.0 / 1.9)
	for t in [["tree", 0], ["tree", 1], ["rock", 0], ["bush", 0]]:
		for x in (24 if t[0] == "tree" else 12):
			var e := yeri() + orta; var w := dunya(e)
			var i := int(floor(w.x)); var j := int(floor(w.y))
			var o := {"k": t[0], "i": i, "j": j, "amt": 10, "max": 10, "pri": false, "sz": 0.85 + 0.35 * (x % 5) / 4.0, "v": t[1] if t[0] == "tree" else x % 2, "cl": 0, "rg": 0, "bad": 0.0}
			if t[0] == "tree":
				if x % 12 == 8: o.amt = 0
				if x % 12 == 9: o.amt = 0; o.fd = 1; o.rg = 4
				if x % 12 == 10: o.amt = 0; o.fd = 1; o.rg = 18
				if x % 12 == 11 and x > 12: o.burn = 1.0
				if x % 12 == 7 and x > 12: o.amt = 0; o.burnt = true
			elif t[0] == "rock":
				o.amt = [10, 8, 6, 4, 2, 0, 0, 10, 10, 10, 10, 5][x]
				if x in [7, 8, 9, 10]: g.T(i, j).hl = true
			else:
				o.amt = 0 if x % 4 == 3 else 10
				if x > 5: o.to = ["arpa", "bugday", "mercimek", "cavdar", "keten"][x % 5]
			g.res_at[j * g.N + i] = o
			g.res.append(o)
	yaz(orta + Vector2(-gen * 0.45, -yuk * 0.4), "çam/meşe")
func yerler() -> void:
	gir(7, 6, 2000.0 / 1.6, 1200.0 / 1.6)
	g.specs.clear(); g.marks.clear()
	for k in Game.SPECS.keys():
		var e := yeri() + orta; var w := dunya(e)
		g.specs.append({"spk": k, "i": int(w.x), "j": int(w.y), "done": false, "seen": true}); yaz(e, k)
	for k in ["halka", "kazik", "buz", "sal", "ocakizi", "kamp", "iz", "in", "elmagara", "filiz", "agilyeri", "araba", "haydut", "dag", "tasocak", "damar"]:
		var e := yeri() + orta; var w := dunya(e)
		g.marks.append({"i": int(w.x), "j": int(w.y), "hk": k}); yaz(e, k)
	for ev in 6:      # imece: tapınağın aşamaları, yavru köy
		var e := yeri() + orta; var w := dunya(e)
		var mk := {"i": int(w.x), "j": int(w.y), "hk": "tapinak", "ev": ev, "on": ev < 4, "p": 2000.0, "dur": false}
		if ev == 5:
			mk = {"i": int(w.x), "j": int(w.y), "hk": "yavru", "n": 22.0, "sv": 2, "ad": "Yenice", "kopuk": false, "bag": 60.0, "tip": "ova", "mal": 0}
		g.marks.append(mk); yaz(e, "%s%d" % [mk.hk, ev])
	for k in ["savas", "dost"]:
		var e := yeri() + orta; var w := dunya(e)
		g.tribes.append({"id": 0, "n": k, "i": int(w.x), "j": int(w.y), "pop": 30, "att": k, "rel": 0, "found": true, "cd": 0, "col": "4a90d9"})

func tara() -> void:
	await kur()
	for ad in OS.get_cmdline_user_args():
		var p := ad.split(",")
		adlar.clear(); g.vil.clear(); idx = 0; g.res.clear()
		for a in [g.wild, g.dogs, g.wolves, g.bears, g.deer, g.raiders, g.caravans, g.tribes, g.campers]: a.clear()
		g.trader = null
		temiz(c0.x, c0.y, 34)
		g.herds = [{"x": c0.x, "y": c0.y, "tm": 10.0}]
		g.age = int(p[1]); g.day = Game.SDAYS * int(p[2]) + (5 if p.size() < 5 else 1) + Game.SDAYS * 4
		g.t = (g.day + (0.95 if p[3] == "1" else 0.4)) * Game.DAY
		g.snow = 1.0 if int(p[2]) == 3 else 0.0
		g.bld.clear(); g.bld_at.fill(null)
		koy("fire", c0.x + 26, c0.y + 26)
		call(p[0])
		m.ground.refresh()
		m.cam.zoom = Vector2.ONE * 2000.0 / gen; m.cam.position = orta
		await bekle(6)
		m.cam.zoom = Vector2.ONE * 2000.0 / gen; m.cam.position = orta
		await cek(ad)
	quit()
