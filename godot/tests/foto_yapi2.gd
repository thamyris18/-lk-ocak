extends "res://tests/foto_yapi.gd"
## duvar, kapı, çit, yol, tarla evreleri, ekinler, bahçe, odunluk, köprü, iskele, çeşitler
func sil(a: Vector2i, w := 1, h := 1) -> void:
	pass
func yaz(p: Vector2i, s: String, dy := 26.0) -> void:
	adlar.append([Game.iso(p.x + 0.5, p.y + 0.5) + Vector2(-45, dy), s])
func su(r: Rect2i, akar := true) -> void:
	for j in range(r.position.y, r.end.y):
		for i in range(r.position.x, r.end.x):
			var t: Dictionary = g.tiles[j * g.N + i]
			t.t = "w"; t.rv = akar
			g.wd[j * g.N + i] = 1.5
func P(a: int, b: int) -> Vector2i:   # ekran sütunu (i-j), satırı (i+j)
	var N: int = g.N
	return Vector2i(N / 2 + (b + a) / 2, N / 2 + (b - a) / 2)
func duvarlar(done: bool) -> void:
	var c := 0
	for k in ["wall", "swall", "fence"]:
		# kare biçiminde sur, ortada geçen çizgi, tek parça
		var o := P(-16 + c * 14, -8)
		for x in 6:
			for y in 6:
				if x in [0, 5] or y in [0, 5]:
					var b := koy(k, o.x + x, o.y + y, done)
					if not done: b.prog = g.work_of(b) * 0.5
		if k != "fence":
			for q in [Vector2i(0, 2), Vector2i(5, 3), Vector2i(2, 0), Vector2i(3, 5)]:
				if Game.Kapi.donusur(g, o.x + q.x, o.y + q.y):
					var kb = Game.Kapi.kur(g, o.x + q.x, o.y + q.y)
					kb.done = done; kb.prog = kb.prog if not done else g.work_of(kb)
		var s := P(-16 + c * 14, 8)
		for x in 5: koy(k, s.x + x, s.y, done)
		koy(k, s.x - 3, s.y + 3, done)
		for q in 4: koy(k, s.x + q, s.y + 3 + q % 2, done)
		yaz(o, k, -40); c += 1
	for q in 9:
		koy("road", P(-18 + q * 4, 16).x, P(-18 + q * 4, 16).y, done)
	for q in 8:
		var r := P(0, 20); koy("road", r.x + q - 4, r.y, done)
func tarlalar() -> void:
	var y := 0
	for ek in Game.EKIN:
		var x := 0
		for ev in [["empty", 0.0], ["growing", 0.15], ["growing", 0.5], ["growing", 0.95], ["ripe", 1.0], ["dinlen", 0.0]]:
			var p := P(-20 + x * 8, -14 + y * 6)
			var b := g_tarla(p, ek, ev)
			if x == 0: yaz(p, ek, -8)
			x += 1
		y += 1
func g_tarla(p: Vector2i, ek: String, ev: Array) -> Dictionary:
	g._add_parcels(Rect2i(p.x, p.y, 2, 2), g.fg_next, true)
	var b: Dictionary = g.bld[-1]
	b.done = true; b.prog = g.work_of(b)
	b.cr = ek; b.ck = ek
	b.stage = ev[0] if ev[0] != "dinlen" else "empty"
	b.rest = ev[0] == "dinlen"
	b.g = Game.GROW * float(ev[1])
	return b
func bahceler() -> void:
	var gun := [0, Game.SDAYS * 3, Game.SDAYS * 5, Game.SDAYS * 5]
	for q in 4:
		var p := P(-18 + q * 6, -14); var b := koy("bahce", p.x, p.y); b.dk = g.day - gun[q]
		if q == 3: b.el = 9
		yaz(p, ["fidan", "genç", "büyük", "elmalı"][q])
	for q in 5:
		var p := P(6 + q * 5, -14 + (q % 2)*2 - 1 + 1); var b := koy("odunluk", p.x, p.y)
		yaz(p, "odunluk"); 
	for a in 5:
		for q in 6:
			var p := P(-20 + q * 5, -8 + a * 6)
			if posmod(p.x + p.y, 2) == 9: continue
			var b := koy("hut" if q < 4 else "store", p.x, p.y)
			if q in [2, 3, 5]: b.lv = 2
func sular() -> void:
	su(Rect2i(P(0, 0).x - 3, P(0, 0).y - 26, 3, 52))
	var c := P(0, 0)
	for q in 4:
		var y0: int = c.y - 15 + q * 6
		var k: Dictionary = Game.Kop.bul(g, c.x - 2, y0)
		if not k.is_empty():
			var b: Dictionary = Game.Kop.ekle(g, k.i, k.j, k.w, k.h, k.yon, q % 2 == 0)
			if q % 2: b.prog = g.work_of(b) * 0.5
	su(Rect2i(c.x + 6, c.y - 4, 12, 3))
	var kk: Dictionary = Game.Kop.bul(g, c.x + 9, c.y - 3)
	if not kk.is_empty(): Game.Kop.ekle(g, kk.i, kk.j, kk.w, kk.h, kk.yon, true)
	su(Rect2i(c.x + 4, c.y + 6, 10, 9), false)
	for q in [Vector2i(3, 9), Vector2i(14, 10), Vector2i(8, 5), Vector2i(9, 15)]:
		var ib: Dictionary = Game.Isk.bul(g, c.x + q.x, c.y + q.y)
		if not ib.is_empty(): Game.Isk.ekle(g, ib.i, ib.j, ib.w, ib.h, ib.yon, ib.ky, true)
		else: print("iskele olmadı ", q)
	for q in 3:
		var p := Vector2i(c.x - 6, c.y - 8 + q * 7); koy("fish", p.x, p.y)
func tara() -> void:
	await kur()
	for ad in OS.get_cmdline_user_args():
		var p := ad.split(",")   # sahne,çağ,mevsim,gece,tam
		g.bld.clear(); g.bld_at.fill(null); adlar.clear()
		g.age = int(p[1])
		g.day = Game.SDAYS * int(p[2]) + 4 + Game.SDAYS * 4
		g.t = (g.day + (0.95 if p[3] == "1" else 0.4)) * Game.DAY
		g.snow = 1.0 if int(p[2]) == 3 else 0.0
		g.st.yk = 500
		for k in ["tekerlek", "sal", "bakir_zirh"]: if not g.tech.has(k): g.tech[k] = 1
		temiz(g.N / 2, g.N / 2, 34)
		var f := koy("fire", P(24, 22).x, P(24, 22).y)
		match p[0]:
			"duvar": duvarlar(p[4] == "1")
			"tarla": tarlalar()
			"bahce": bahceler()
			"su": sular()
		g._onbellek_sil(); m.ground.refresh()
		m.view.set("_fver", -1)
		await bekle(14)
		m.cam.position = orta; m.cam.zoom = Vector2.ONE * 1.75
		await cek(ad)
	quit()
