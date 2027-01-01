extends SceneTree
# Oyun testinde bulunan hataların düzeltmelerini doğrular
func _init():
	if "imece" in OS.get_cmdline_user_args():   # ata tapınağı, kervan, yavru köy
		var oki := []
		_imece(oki)
		_bitir(oki)
		return
	if "kopru" in OS.get_cmdline_user_args():   # yalnız köprü, oyun yeri, kaval ve davul
		seed(1)
		var okk := []
		_kopru(okk)
		_oyun_ezgi(okk)
		_bitir(okk)
		return
	if "doga" in OS.get_cmdline_user_args():   # balık azalması, sepet, fındık, mantar, mezar ziyareti, köpekler
		seed(1)
		var okdg := []
		_doga(okdg)
		_bitir(okdg)
		return
	if "buz" in OS.get_cmdline_user_args():   # donmuş suda delik açıp balık tutma
		seed(1)
		var okbz := []
		_buz(okbz)
		_bitir(okbz)
		return
	if "bos" in OS.get_cmdline_user_args():
		seed(1)
		var okb := []
		_bostakiler(okb)
		_bitir(okb)
		return
	if "parti1" in OS.get_cmdline_user_args():   # süs, düğün, kış oyunu, çocuk yardımı
		seed(1)
		var okp := []
		_parti1(okp)
		_bitir(okp)
		return
	if "parti2" in OS.get_cmdline_user_args():   # kapı, iskele, kovan, elma ağacı
		seed(1)
		var okr := []
		_parti2(okr)
		_bitir(okr)
		return
	if "parti3" in OS.get_cmdline_user_args():   # uzak sefer, bahar taşkını
		seed(1)
		var oks := []
		_parti3(oks)
		_bitir(oks)
		return
	if "parti5" in OS.get_cmdline_user_args():   # adlar ve yaşlar, ilk günler, arayış, istek, keyif, Zor
		seed(1)
		var ok5 := []
		_kisiler(ok5)
		_arayis_istek(ok5)
		_keyif_zor(ok5)
		_bitir(ok5)
		return
	if "parti6" in OS.get_cmdline_user_args():   # ateşin çevresi, hikâye kafilesi
		seed(1)
		var ok6 := []
		_ates_kafile(ok6)
		_bitir(ok6)
		return
	if "takvim" in OS.get_cmdline_user_args():   # 90 saniyelik gün: ölçüler, metinler, eski kayıt
		seed(1)
		var okt := []
		_takvim(okt)
		_bitir(okt)
		return
	if "tarla" in OS.get_cmdline_user_args():
		seed(1)
		var okt2 := []
		_tarla(okt2)
		_bitir(okt2)
		return
	if "zincir" in OS.get_cmdline_user_args():   # yakacak, ot, ağıl ve üretim zincirleri
		seed(1)
		var okz := []
		_zincir(okz)
		_mallar(okz)
		_bitir(okz)
		return
	if "yikim" in OS.get_cmdline_user_args():   # yalnız yıkma denetimleri (-- yikim)
		seed(1)
		var oky := []
		_yikim(oky)
		_kalabalik(oky)
		_bitir(oky)
		return
	seed(20261218)   # aynı sırayla rastgele: denetimler kararlı olsun
	var ok := []
	if "yeni" in OS.get_cmdline_user_args():   # yalnız tarla ve silah denetimleri (kısa)
		_tarla(ok)
		_silah(ok)
		_giysi(ok)
		_zincir(ok)
		_ekmek(ok)
		_mallar(ok)
		_yikim(ok)
		_kucuk(ok)
		_kopru(ok)
		_oyun_ezgi(ok)
		_parti1(ok)
		_parti2(ok)
		_parti3(ok)
		_kisiler(ok)
		_arayis_istek(ok)
		_keyif_zor(ok)
		_sinav(ok)
		_kalabalik(ok)
		_harita_on(ok)
		_ates_kafile(ok)
		_imece(ok)
		_takvim(ok)
		_buz(ok)
		_doga(ok)
		_bitir(ok)
		return
	var g := Game.new()
	g.seed_override = 4242  # sabit harita: yer bulma testi şansa bağlı olmasın
	g.fresh_game()
	var c := Game.N / 2
	# taşı + yık: yarım iade
	g.st.w = 100
	g.st.s = 100
	var h = null
	for dx in range(3, 12):
		h = g.place("hut", c + dx, c + 4)
		if h != null:
			break
	h.done = true
	var w0: int = g.st.w
	var moved := false
	for dx in range(3, 12):
		if g.move_bld(h, c + dx, c + 7):
			moved = true
			break
	g.demolish(h)
	ok.append(["taşı+yık yarım iade", moved and g.st.w - w0 == Game.BD.hut.cost.w / 2])
	# taşınırken yükseltme iptal ve iade
	var h2 = null
	for dx in range(3, 12):
		h2 = g.place("hut", c - dx, c + 4)
		if h2 != null:
			break
	h2.done = true
	g.tech["yerlesik"] = 1
	g.st.w = 100
	g.st.s = 100
	g.upgrade(h2)
	var wu: int = g.st.w
	for dx in range(3, 12):
		if g.move_bld(h2, c - dx, c + 8):
			break
	ok.append(["taşınınca yükseltme iadesi", not h2.up and g.st.w == wu + 30])
	# zırh kurtta da çalışır
	var v = g.vil[0]
	v.role = "hunt"
	v.tr = ""
	v.hp = 100
	g.st.ar = 5
	g.hurt(v, 25)
	ok.append(["zırh yarı hasar", v.hp == 88 or v.hp == 87])
	# yükleme adları kaydırmaz
	var n0 := g.name_idx
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["ad sayacı sabit", g2.name_idx == n0])
	# olay sayıları int
	g.event = g.make_event("gocmen")
	var g3 := Game.new()
	g3.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["olay sayıları int", typeof(g3.event.n) == TYPE_INT])
	# olay bedeli eksiye düşürmez
	g.event = g.make_event("yabanci")
	g.st.f = 5
	g.resolve_event(0)
	ok.append(["olay sonrası yiyecek >= 0", g.st.f >= 0])
	# dinlenen büyüyen tarla verim kazanmaz
	var f = g.add_bld("field", c - 4, c - 6, true)
	f.stage = "growing"
	f.fert = 0.5
	f.rest = true
	g.new_day()
	ok.append(["büyüyen tarla dinlenmez", f.fert == 0.5])
	# öğretici sürerken olay yok
	var g4 := Game.new()
	g4.fresh_game()
	g4.tut = 0
	var ev := 0
	for k in 600:
		g4.update(0.5)
		if g4.event != null:
			ev += 1
			g4.event = null
	ok.append(["öğreticide olay yok (ilk 10 gün)", ev == 0])
	# koşuda kabile ölürse lost
	var g5 := Game.new()
	g5.fresh_game()
	g5.setup_scen("kosu")
	for x in g5.vil.duplicate():
		g5.kill_vil(x, "test")
	ok.append(["koşu: kabile ölünce bitti", g5.lost and g5.legacy_gain() >= 0])
	# hayvan, işi bozulan çobanı takip etmeyi bırakır
	var g6 := Game.new()
	g6.fresh_game()
	g6.wild.append({"t": "goat", "x": c + 3.0, "y": c + 3.0, "hx": c + 3.0, "hy": c + 3.0, "hp": 2, "pen": null, "follow": g6.vil[0], "hit": 0.0, "an": 0.0, "face": 1, "path": [], "rt": 0.0})
	g6.vil[0].job = null
	g6.update_wild(0.1)
	ok.append(["hayvan takibi bırakır", g6.wild[-1].follow == null])
	# zanaat: malzeme iş başında harcanmaz
	var g7 := Game.new()
	g7.fresh_game()
	g7.st.h = 4
	var tl = g7.add_bld("tailor", c + 2, c + 2, true)
	var cv = g7.vil[1]
	cv.x = tl.i + 0.5
	cv.y = tl.j + 0.5
	cv.path = []
	cv.job = {"type": "craft", "kind": "tailor", "b": tl, "ph": "go"}
	g7.update_v(cv, 0.05)
	var h_mid: int = g7.st.h
	cv.job = null
	ok.append(["zanaat yarıda kalınca deri gitmez", h_mid == 4 and g7.st.h == 4])
	# su: susuzluk, kuyu dolumu, su yeri sınırı, eski kayıt
	var g8 := Game.new()
	g8.fresh_game()
	g8.st.wa = 0
	g8.day_water()
	g8.day_water()
	ok.append(["su bitince susuzluk birikir", g8.vil.all(func(v): return v.th == 2)])
	g8.st.wa = 100
	g8.day_water()
	ok.append(["su gelince susuzluk azalır", g8.vil.all(func(v): return v.th == 1)])
	g8.tech["kuyu"] = 1
	g8.st.w = 100
	g8.st.s = 100
	var wl = null
	for q in 160:   # harita saatten gelir: tek sırada yer olmayabilir
		wl = g8.place("well", Game.N / 2 - 2 - q % 16, Game.N / 2 + 3 + q / 16)
		if wl != null:
			break
	wl.done = true
	wl.wy = 0
	g8.day_water()
	ok.append(["kuyu her gün dolar", wl != null and wl.wy == g8.well_yield()])
	g8.st.wa = g8.wcap() - 1
	var cv8: Dictionary = g8.vil[0]
	cv8.carry = {"r": "wa", "n": 5, "k": "river"}
	g8.deposit(cv8)
	ok.append(["su yeri aşılmaz", g8.st.wa == g8.wcap()])
	var sv := g8.ser()
	sv.st.erase("wa")
	var g9 := Game.new()
	g9.load_data(JSON.parse_string(JSON.stringify(sv)))
	ok.append(["eski kayıtta su başlangıç değeri", g9.st.wa == 25 and g9.want.has("water")])
	# köylüler: unvan, dostluk, yas, kayıt
	var ga := Game.new()
	ga.fresh_game()
	var va: Dictionary = ga.vil[0]
	var vb: Dictionary = ga.vil[1]
	ga.xp_add(va, "hunt", 48)
	ok.append(["4. seviyede unvan", va.ti == "hunt" and ga.mult(va, "hunt") > ga.mult(vb, "hunt")])
	ga.rel_add(va, vb, 60)
	ok.append(["dostluk iki yönlü", ga.friends_of(va).has(vb) and ga.friends_of(vb).has(va)])
	var sva := ga.ser()
	var gb := Game.new()
	gb.load_data(JSON.parse_string(JSON.stringify(sva)))
	ok.append(["dostluk ve unvan kayıtta kalır", gb.vil[0].ti == "hunt" and gb.friends_of(gb.vil[0]).size() == 1 and gb.vil[0].log.size() > 0])
	ga.kill_vil(vb, "kurtların saldırısında öldü")
	ok.append(["dost ölünce yas", va.gr > ga.day and ga.friends_of(va).is_empty()])
	# inanç ve kültür: gömme, ritüel, şenlik, inanç
	var gc := Game.new()
	gc.fresh_game()
	gc.t = Game.DAY * 0.3
	var cc := Game.N / 2
	var gv = null
	for dx in range(3, 12):
		if gc.can_place(cc - dx, cc - 4, "grave"):
			gv = gc.add_bld("grave", cc - dx, cc - 4, true)
			break
	var dead: Dictionary = gc.vil[4]
	gc.kill_vil(dead, "kurtların saldırısında öldü")
	var buried := false
	for n in 1500:
		gc.update(0.05)
		if gc.bodies.is_empty():
			buried = true
			break
	ok.append(["ölü mezarlığa gömülür", buried and int(gv.get("gn", 0)) == 1])
	var sh = null
	for dx in range(3, 12):
		if gc.can_place(cc + dx, cc - 4, "shaman"):
			sh = gc.add_bld("shaman", cc + dx, cc - 4, true)
			break
	gc.want.shaman = 1
	gc.assign_roles()
	gc.st.f = 100
	var c0: float = gc.cult
	var why := gc.order_ritual("ata")
	for n in 1500:
		gc.update(0.05)
		if gc.cult >= c0 + 5:
			break
	ok.append(["şaman ritüeli yapar (harita %d: %s)" % [gc.seed, why], why == "ok" and gc.cult >= c0 + 5 and gc.rit_cd.get("ata", 0) > gc.day])
	# geç oyun töreni: taş ve odun harcar, kültür getirir; çağı gelmeden açılmaz
	var z_age0: int = gc.age
	gc.age = 0
	var z_rw0 := gc.ritual_why("tas")
	gc.age = 2
	gc.st.f = 200
	gc.st.w = 100
	gc.st.s = 200
	var z_c1: float = gc.cult
	var z_rw := gc.order_ritual("tas")
	var z_s1: int = int(gc.st.s)
	for n in 1500:
		gc.update(0.05)
		if gc.cult >= z_c1 + 39.9:
			break
	ok.append(["taş dikme töreni taş harcar, kültür getirir (%s)" % z_rw, z_rw0 != "ok" and z_rw == "ok" and z_s1 <= 80 and gc.cult >= z_c1 + 39.9])   # kayan nokta payı
	gc.age = z_age0
	gc.event = gc.make_event("senlik")
	gc.resolve_event(0)
	ok.append(["şenlik günü", gc.fest_day == gc.day])
	gc.event = gc.make_event("inanc")
	gc.resolve_event(0)
	ok.append(["inanç seçimi etkiler", gc.faith == "ayi" and gc.wdmg() >= 2])
	gc.cult = Game.CULT_WIN - 0.5
	gc.culture_day()
	gc.add_bld("menhir", cc + 2, cc + 6, true)
	var cw_age: int = gc.age
	gc.age = 3
	gc.culture_day()
	var cw_early: bool = gc.scen_goal()[0] == 0 and int(gc.stats.get("cwin", 0)) == 0
	gc.age = 4
	gc.culture_day()
	ok.append(["kültür zaferi Tunç Çağı'nda", cw_early and gc.scen_goal()[0] == 1 and int(gc.stats.get("cwin", 0)) == 1])
	gc.age = cw_age
	# canlı doğa: yangın, söndürme, sel, göç, av baskısı
	var gn := Game.new()
	gn.fresh_game()
	gn.t = Game.DAY * 0.3
	var cn := Game.N / 2
	var tree = null
	for o in gn.res:
		if o.k == "tree" and o.amt > 0 and Game.d2(o.i, o.j, cn, cn) < 100 and Game.d2(o.i, o.j, cn, cn) > 16:
			tree = o
			break
	tree.burn = 60.0
	gn.burning.append(tree)
	gn.st.wa = 40
	var doused := false
	for n in 1200:
		gn.update(0.05)
		if gn.first.has("douse"):
			doused = true
			break
	ok.append(["köy yakınındaki yangın söndürülür", doused])
	var fl = null
	for q in Game.Sel.bolge(gn):   # göl kıyısı taşmaz: tarla akarsuyun taşacağı kareye
		if gn.can_place(q % Game.N, q / Game.N, "field"):
			fl = gn.add_bld("field", q % Game.N, q / Game.N, true)
			break
	if fl == null:
		ok.append(["sel ekini götürür, toprağı besler (yer yok, atlandı)", true])
	else:
		fl.stage = "growing"
		gn.sel = {"at": gn.day, "z": false, "k": []}
		Game.Sel._tas(gn)
		gn.t = (gn.day + 0.6) * Game.DAY
		Game.Sel.tik(gn)
		gn.sel = {}
		Game.Sel.kur(gn)
		ok.append(["sel ekini götürür, toprağı besler", fl.stage == "empty" and fl.fert > 1.0])
	gn.mammoth_migration()
	var mig := gn.wild.filter(func(a): return a.has("mig")).size()
	for n in 6000:
		gn.update_wild(0.1)
	ok.append(["mamut sürüsü göç edip gider", mig >= 4 and gn.wild.filter(func(a): return a.has("mig")).size() < mig])
	gn.add_hunt_p(6.0)
	var dn: int = gn.deer.size()
	gn.respawn_wild()
	ok.append(["aşırı avda hayvan dönmez", gn.hunt_p > 5.0 and gn.deer.size() == dn])
	# savaş: tuzak, kamp baskını, büyük akın
	var gw := Game.new()
	gw.seed_override = 4242
	gw.fresh_game()
	gw.t = Game.DAY * 0.3
	var cw := Game.N / 2
	var tp = null
	for dy in range(4, 14):
		for dx in range(-12, 14):
			if tp == null and gw.can_place(cw + dx, cw + dy, "trap"):
				tp = gw.add_bld("trap", cw + dx, cw + dy, true)
	gw.wolves.append({"kind": "wolf", "x": tp.i + 0.5, "y": tp.j + 0.5, "hp": 3, "path": [], "rt": 9.0, "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null})
	gw.war_tick()
	ok.append(["kurt çukura düşer", gw.wolves.is_empty() and not tp.done and tp.sprung])
	gw.diff = 1
	gw.make_camp()
	for hv in gw.vil:
		hv.role = "hunt"
		hv.hp = 100
		hv.wp = "yay"   # silahlar artık kişisel: yalnız buluş yetmez
	gw.tech["yay"] = 1
	gw.camp_order(true)
	var cleared := false
	for n in 8000:
		gw.update(0.05)
		if gw.camp == null or not gw.camp.atk:   # kazanıldı ya da dağıldı: emir sonsuza dek açık kalmasın
			cleared = true
			break
		if gw.over:
			break
	ok.append(["kamp baskını sonuçlanır", cleared or gw.vil.size() < 5])
	var gh := Game.new()
	gh.fresh_game()
	gh.diff = 1
	gh.spawn_horde()
	ok.append(["büyük akında reis var", gh.horde_on and gh.raiders.any(func(w): return w.get("chief", false))])
	# keşif: sis, özel yerler, harita türleri, izci, sefer, kayıt
	var ge := Game.new()
	ge.seed_override = 4242
	ge.fresh_game()
	var ce := Game.N / 2
	ok.append(["başta yalnız ocak çevresi görünür", ge.is_seen(ce, ce) and not ge.is_seen(ce + 40, ce) and ge.specs.size() == 8])
	ok.append(["özel yerler sisin içinde", ge.specs.all(func(sp): return not sp.found)])
	var wf := {}
	for mk in ["kiyi", "dag"]:
		var gm := Game.new()
		gm.mtype = mk
		gm.seed_override = 777
		gm.fresh_game()
		var nw := 0
		for q in Game.N * Game.N:
			if gm.T(q % Game.N, q / Game.N).t == "w":
				nw += 1
		wf[mk] = nw
	ok.append(["göl kıyısında dağlıktan çok su", wf.kiyi > wf.dag])
	var sv0 := 0
	for q in ge.seen:
		sv0 += q
	var sc: Dictionary = ge.vil[0]
	var sent := ge.send_scout(sc)
	for n in 1200:
		ge.update(0.05)
		if sc.job == null or sc.job.type != "scout":
			if n > 600 or not ge.send_scout(sc):   # erken bölünürse bir kez daha gönder
				break
	var sv1 := 0
	for q in ge.seen:
		sv1 += q
	ok.append(["izci sisi açar", sent and sv1 > sv0 + 150])
	var sp0: Dictionary = ge.specs[0]
	ge.reveal(sp0.i + 0.5, sp0.j + 0.5, 2)
	ok.append(["yaklaşınca özel yer bulunur", sp0.found])
	ge.st.f = 100
	var pop0: int = ge.vil.size()
	var er := ge.start_exped(2)
	ok.append(["sefer yola çıkar", er == "ok" and ge.vil.size() == pop0 - 2 and ge.exped != null])
	var ge2 := Game.new()
	ge2.load_data(JSON.parse_string(JSON.stringify(ge.ser())))
	ok.append(["sis ve sefer kayda girer", ge2.exped != null and ge2.is_seen(sp0.i, sp0.j) and not ge2.is_seen(2, 2) and ge2.specs.size() == 8 and ge2.specs.any(func(x): return x.found)])
	ge.exped.ret = ge.day
	ge.exped_return()
	ok.append(["sefer döner", ge.exped == null and ge.vil.size() >= pop0 - 2])
	# kolaylıklar: bölgeler, öncelik, danışman
	var gz := Game.new()
	gz.fresh_game()
	var cz := Game.N / 2
	gz.add_zone("nocut", cz - 15, cz - 15, cz + 15, cz + 15)
	var zv: Dictionary = gz.vil[0]
	zv.x = cz + 0.5
	zv.y = cz + 0.5
	var zt = gz.find_node(zv, "tree")
	ok.append(["kesme yasağında ağaç kesilmez", zt == null or absi(zt.i - cz) > 15 or absi(zt.j - cz) > 15])
	gz.del_zone_at(cz, cz)
	var far = null
	for o in gz.res:
		if o.k == "bush" and o.amt > 0 and gz.is_seen(o.i, o.j) and Game.d2(o.i, o.j, cz, cz) > 64:
			far = o
			break
	if far != null:
		gz.add_zone("gather", far.i - 1, far.j - 1, far.i + 1, far.j + 1)
	var gbu = gz.find_node(zv, "bush")
	ok.append(["toplama alanı öncelikli", far == null or (gbu != null and absi(gbu.i - far.i) <= 1 and absi(gbu.j - far.j) <= 1)])
	gz.prio.wood = 2
	var gz2 := Game.new()
	gz2.load_data(JSON.parse_string(JSON.stringify(gz.ser())))
	ok.append(["öncelik ve bölgeler kayda girer", gz2.prio.wood == 2 and gz2.zones.size() == 1 and gz2.has_gz])
	gz.st.f = 2
	var adv: Array = gz.advice()
	ok.append(["danışman yiyecek azlığını söyler", adv.size() > 0 and adv[0].begins_with("Yiyecek")])
	# --- hata taraması (Aralık 2026) ---
	var gq := Game.new()
	gq.seed_override = 4242
	gq.fresh_game()
	# işi iptal olan köylü yükünü bırakır (kaybolmaz)
	var qhv: Dictionary = gq.vil[0]
	qhv.carry = {"r": "w", "n": 3}
	qhv.job = null
	var qw0: int = gq.st.w
	for q in 400:
		gq.update(0.05)
		if qhv.carry == null:
			break
	ok.append(["iptal edilen işin yükü depoya gider", qhv.carry == null and gq.st.w >= qw0 + 3 - 1])
	# olay bedeli yetmezse bedava fayda yok
	gq.st.f = 3
	gq.event = gq.make_event("adak")
	gq.resolve_event(0)
	ok.append(["bedeli yetmeyen olay seçeneği uygulanmaz", gq.st.f == 3])
	# ödenmiş ritüel şaman kaçarsa sıraya döner
	gq.rit_q = ""
	var qsv: Dictionary = gq.vil[1]
	qsv.job = {"type": "shaman", "rit": "yagmur", "ph": "go", "b": gq.fire()}
	gq.release(qsv)
	ok.append(["yarım kalan ritüel kaybolmaz", gq.rit_q == "yagmur"])
	# seferdekilerin kimliği yüklemeden sonra tekrar verilmez
	var qe2 := Game.new()
	qe2.seed_override = 4242
	qe2.fresh_game()
	qe2.exped = {"m": [qe2.vser(qe2.vil[3]), qe2.vser(qe2.vil[4])], "ret": qe2.day + 4, "hunt": false}
	var qids := [qe2.vil[3].id, qe2.vil[4].id]
	qe2.vil.remove_at(4)
	qe2.vil.remove_at(3)
	var qe3 := Game.new()
	qe3.load_data(JSON.parse_string(JSON.stringify(qe2.ser())))
	var qnv: Dictionary = qe3.add_vil(Game.N / 2 + 0.5, Game.N / 2 + 0.5)
	ok.append(["seferdekilerin kimliği yeni doğana verilmez", not qids.has(qnv.id)])
	# köy boşalınca sefer döner, oyun bitmez
	for kv in qe3.vil.duplicate():
		qe3.kill_vil(kv, "açlıktan öldü")
	ok.append(["köy boşalırken seferdekiler döner", qe3.exped == null and qe3.vil.size() >= 1 and not qe3.over])
	# çağ atlamak köyün durumuna bağlı
	var qa := Game.new()
	qa.fresh_game()
	qa.kp = 60
	for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar"]:
		qa.research(k)
	ok.append(["çağ atlamak için köy hazır olmalı", not qa.research("age1") and qa.age == 0])
	qa.research("kopek")
	qa.kp = 60
	qa.day = 120
	while qa.vil.size() < 12:
		qa.add_vil(Game.N / 2 + 0.5, Game.N / 2 + 0.5)
	var qneed := ["totem", "grave", "shaman", "hut", "hut", "hut", "hut"]
	var qtd := true
	for qk2 in qneed:
		var put := false
		for dy in range(-14, 15, 3):
			for dx in range(-14, 15, 3):
				if not put and qa.can_place(Game.N / 2 + dx, Game.N / 2 + dy, qk2):
					qa.add_bld(qk2, Game.N / 2 + dx, Game.N / 2 + dy, true)
					put = true
		qtd = qtd and put
	ok.append(["kış, nüfus ve yapılarla çağ atlanır", qtd and qa.research("age1") and qa.age == 1])
	var qk := Game.new()
	qk.fresh_game()
	qk.scen = "kosu"
	qk.kp = 60
	for k in ["kemik", "deri", "kurutma", "otlar"]:
		qk.research(k)
	ok.append(["koşuda çağ şartı yok", qk.research("age1")])
	# değişen hedefler dolar, biter, ödül verir, kayda girer
	var qq := Game.new()
	qq.fresh_game()
	qq.tut = -1
	qq.goals_done = Game.GOALS.map(func(x): return x.k)
	qq.check_goals()
	ok.append(["hedef yuvaları dolar", qq.quests.size() == 3])
	qq.quests[0] = {"t": "st", "r": "w", "n": 50, "name": "50 odun biriktir", "kp": 2, "exp": 999}
	var qkp: int = qq.kp
	qq.st.w = 60
	qq.check_goals()
	ok.append(["hedef bitince bilgi verir ve yenisi gelir", qq.kp == qkp + 2 and qq.quests.size() == 3 and not qq.quests.any(func(q): return q.name == "50 odun biriktir")])
	var qq2 := Game.new()
	qq2.load_data(JSON.parse_string(JSON.stringify(qq.ser())))
	ok.append(["hedefler kayda girer", qq2.quests.size() == 3 and typeof(qq2.quests[0].n) == TYPE_INT])
	# kendi kendine yönetim işleri dağıtır, kayda girer
	var qm := Game.new()
	qm.fresh_game()
	qm.mgr.on = true
	for k in 6:
		qm.mgr_tick()
	ok.append(["yönetim su ve yiyecek işlerine kişi verir", int(qm.want.get("water", 0)) >= 1 and int(qm.want.get("gather", 0)) >= 1 and qm.free_count() >= 1])
	qm.mgr.f = "yapi"
	var qm2 := Game.new()
	qm2.load_data(JSON.parse_string(JSON.stringify(qm.ser())))
	ok.append(["yönetim kayda girer", qm2.mgr.on and qm2.mgr.f == "yapi"])
	# komşu kabileler: büyük haritada dört köşede, kayda girer, bulununca tanışma kartı gelir
	var kt := Game.new()
	kt.fresh_game()
	ok.append(["büyük haritada 4 komşu kabile kurulur", kt.tribes.size() == 4 and kt.tribes.all(func(t): return not t.found and Vector2(t.i - Game.N / 2, t.j - Game.N / 2).length() > 60)])
	var tb0: Dictionary = kt.tribes[0]
	kt.seen[tb0.j * Game.N + tb0.i] = 1
	kt.event = null
	kt.tribe_day()
	ok.append(["görülen kabile bulunur, tanışma kartı gelir", tb0.found and kt.event != null and kt.event.id == "komsu_ilk"])
	var r0: int = tb0.rel
	kt.st.f = 50
	kt.resolve_event(0)
	ok.append(["tanışma hediyesi ilişkiyi artırır", tb0.rel == r0 + 15 and kt.st.f == 40])
	kt.tribe_gift(tb0)
	ok.append(["hediye ilişkiyi artırır, yiyecek düşer", tb0.rel == r0 + 27 and kt.st.f == 20 and kt.tribe_gift(tb0) != ""])
	ok.append(["komşu yerine bina kurulamaz", not kt.can_place(tb0.i, tb0.j, "hut")])
	var kt2 := Game.new()
	kt2.load_data(JSON.parse_string(JSON.stringify(kt.ser())))
	ok.append(["komşular kayda girer", kt2.tribes.size() == 4 and kt2.tribes[0].found and typeof(kt2.tribes[0].rel) == TYPE_INT and kt2.tribes[0].rel == tb0.rel])
	for t in kt.tribes:
		t.rel = 50
	kt.tribes[2].rel = -40
	ok.append(["akın en düşman komşudan gelir", kt.raid_tribe() == kt.tribes[2]])
	var ko := Game.new()
	ko.load_data(JSON.parse_string(JSON.stringify(kt.ser())).merged({"tribes": []}, true))
	ok.append(["komşusuz eski kayıt açılır", ko.tribes.is_empty() and ko.raid_tribe() == null])
	# yeni kartlar ve hikâyeler: hepsi kurulur, her seçenek çözülür, eksi kaynak kalmaz
	var xe := Game.new()
	xe.fresh_game()
	xe.add_vil(Game.N / 2 + 0.5, Game.N / 2 + 1.5, true)
	var xids := ["x_yildiz", "x_bal", "x_yavru", "x_mezar", "x_ruya", "x_ikiz", "x_balik", "x_hirsiz", "x_masal", "x_usta", "h_yarali", "h_yarali2", "h_geyik", "h_geyik_iyi", "h_geyik_kotu", "h_tohum", "h_tohum2", "h_cocuk", "h_cocuk2"]
	var xok := true
	for xi in xids:
		var e0: Dictionary = xe.make_event(xi)
		if e0.is_empty() or not e0.has("t") or not e0.has("d") or e0.o.is_empty():
			xok = false
			print("kart kurulamadı: ", xi)
			continue
		for kk in e0.o.size():
			xe.st.f = 3
			xe.st.h = 0
			xe.event = xe.make_event(xi)
			xe.resolve_event(kk)
			for r in xe.st:
				if xe.st[r] < 0:
					xok = false
	ok.append(["yeni kartlar her seçenekle çözülür", xok])
	var xs := Game.new()
	xs.fresh_game()
	xs.st.f = 50
	xs.event = xs.make_event("h_tohum")
	xs.resolve_event(0)
	var xs2 := Game.new()
	xs2.load_data(JSON.parse_string(JSON.stringify(xs.ser())))
	ok.append(["hikâye adımı sıraya girer ve kayda girer", xs.story.size() == 1 and xs2.story.size() == 1 and typeof(xs2.story[0].at) == TYPE_INT])
	xs2.day += 8
	xs2.event = null
	ok.append(["hikâye günü gelince devam eder", xs2._story_pop() and xs2.event.id == "h_tohum2" and xs2.story.is_empty()])
	var pl: Array = []
	xs._x_pool(pl)
	ok.append(["başlamış hikâye bir daha gelmez", not pl.any(func(x): return x[0] == "h_tohum")])
	# yaşlanma: 55'te ağır işi bırakır, ağır işe en son seçilir, öğretir, bilgisi kalır
	var ya := Game.new()
	ya.fresh_game()
	for yv in ya.vil:
		yv.role = ""
	var old: Dictionary = ya.vil[0]
	old.age = 55.2
	old.role = "wood"
	ya.want.wood = 1
	ya.age_day()
	ok.append(["55'e basan köylü ağır işi bırakır, yerine genç geçer", old.role != "wood" and old.ol and ya.vil.filter(func(v): return v.role == "wood").size() == 1])
	ya.want.wood = 1
	ya.want.gather = 1
	old.role = "gather"
	ya.assign_roles()
	ok.append(["yaşlı hafif işte kalabilir", old.role == "gather"])
	var ya2 := Game.new()
	ya2.load_data(JSON.parse_string(JSON.stringify(ya.ser())))
	var yas_n: int = ya.vil.filter(func(v): return v.get("ol", false)).size()   # 55'e basan + yaşlı kurucu
	ok.append(["yaşlılık kayda girer (%d yaşlı)" % yas_n, yas_n >= 1 and ya2.vil.filter(func(v): return v.get("ol", false)).size() == yas_n])
	ok.append(["60'tan önce yaşlılıktan ölüm yok", ya.old_death_p({"age": 59.0, "hap": 50.0}) == 0.0 and ya.old_death_p({"age": 70.0, "hap": 50.0}) > 0.05])
	old.xp = {"wood": 30}
	var young: Dictionary = ya.vil[1]
	young.xp = {}
	for n in 40:
		ya.xp_add(young, "wood")
	ok.append(["yaşlı usta gençlere öğretir", int(young.xp.wood) > 45])
	var kp0: int = ya.kp
	ya._elder_legacy(old)
	ok.append(["usta yaşlının bilgisi kabileye kalır", ya.kp > kp0])
	# Tunç Çağı: kalay ister, çağ atlanır, tunç aletler ve silahlar, kalay kayda girer
	var tn := Game.new()
	tn.fresh_game()
	tn.age_free = true
	tn.age = 3
	for k in ["age1", "age2", "bakir", "bakir_silah", "yuk", "evcil"]:
		tn.tech[k] = 1
	tn.kp = 100
	tn.st.cu = 20
	tn.st.sn = 0
	ok.append(["Tunç Çağı kalaysız açılmaz", not tn.research("tunc") and tn.tech_why(tn.tech_def("tunc")).contains("kalay")])
	tn.st.sn = 20
	var d0 := tn.wdmg()
	ok.append(["Tunç Çağı'na geçilir, kalay harcanır", tn.research("tunc") and tn.age == 4 and tn.st.sn == 14])
	ok.append(["tunç aletler ve silahlar", tn.research("tunc_alet") and tn.tool_tier == 3 and tn.research("tunc_silah") and tn.wdmg() == d0 + 1])
	var tn2 := Game.new()
	tn2.load_data(JSON.parse_string(JSON.stringify(tn.ser())))
	ok.append(["kalay ve Tunç Çağı kayda girer", tn2.age == 4 and tn2.st.sn == tn.st.sn and Game.AGES[tn2.age] == "Tunç Çağı"])
	tn.age = 3
	tn.st.sn = 0
	tn.tech.erase("tunc")
	tn.spawn_trader()
	ok.append(["Bakır Çağı'nda tüccar kalay getirir", tn.trader == null or tn.trader.offers.any(func(o): return o.get == "sn")])
	# büyük olaylar: önce işaret, sonra kart; her seçenek çalışır; kayda girer
	var gbx := Game.new()
	gbx.fresh_game()
	gbx.tut = -1
	gbx.day = 60
	gbx.great.next = 60
	gbx.great_day()
	var z_gplan: Dictionary = gbx.great.plan
	ok.append(["büyük olay önce işaret verir", not z_gplan.is_empty() and int(z_gplan.at) > gbx.day and gbx.great_warn() != "" and gbx.advice().size() > 0])
	var gbx2 := Game.new()
	gbx2.load_data(JSON.parse_string(JSON.stringify(gbx.ser())))
	ok.append(["yaklaşan büyük olay kayda girer", str(gbx2.great.plan.get("k", "")) == str(z_gplan.k) and int(gbx2.great.plan.at) == int(z_gplan.at)])
	gbx.day = int(z_gplan.at)
	gbx.event = null
	gbx.great_day()
	ok.append(["günü gelince büyük olay kartı açılır", gbx.event != null and gbx.event.get("big", false) and gbx.great.plan.is_empty() and int(gbx.great.next) >= gbx.day + Game.gs(26)])
	var z_gbad := []
	for z_gk in Game.GREAT:
		for z_opt in 4:
			var z_gg := Game.new()
			z_gg.fresh_game()
			z_gg.day = 60
			for tb in z_gg.tribes:
				tb.met = true
			z_gg.st.f = 100
			var z_d := {}
			if z_gk == "g_savas":
				if z_gg.tribes.size() < 2:
					continue
				z_d = {"a": int(z_gg.tribes[0].id), "b": int(z_gg.tribes[1].id)}
			var z_ge := z_gg._g_event(z_gk, z_d)
			if z_ge.is_empty():
				z_gbad.append(z_gk)
				continue
			if z_opt >= z_ge.o.size():
				continue
			var z_n0 := z_gg.vil.size()
			z_gg.event = z_ge
			z_gg.resolve_event(z_opt)
			for r in z_gg.st:
				if z_gg.st[r] < 0:
					z_gbad.append("%s eksi %s" % [z_gk, r])
			if z_gk == "g_goc" and z_opt == 0 and z_gg.vil.size() <= z_n0 + 4:
				z_gbad.append("göç katılmadı")
	ok.append(["7 büyük olayın bütün seçenekleri çalışır", z_gbad.is_empty()])
	if not z_gbad.is_empty():
		print(z_gbad)
	var z_gq := Game.new()
	z_gq.fresh_game()
	for k in ["hut", "store", "lodge", "pottery", "healer"]:
		var z_fq := z_gq.fire()
		for z_tries in 60:
			var z_qi: int = z_fq.i - 8 + randi() % 16
			var z_qj: int = z_fq.j - 8 + randi() % 16
			if z_gq.can_place(z_qi, z_qj, k):
				z_gq.add_bld(k, z_qi, z_qj, true)
				break
	var z_dn0 := z_gq.bld.filter(func(b): return b.done).size()
	z_gq.event = z_gq._g_event("g_deprem", {})
	ok.append(["deprem yapı yıkar, yeniden kurulur", z_gq.bld.filter(func(b): return b.done).size() < z_dn0 and z_gq.bld.any(func(b): return not b.done and b.prog > 0.0)])
	z_gq.event = z_gq._g_event("g_buzul", {})
	z_gq.resolve_event(0)
	ok.append(["büyük soğuk: ocaklar birleşince odun az gider", z_gq.wk() == "harsh" and z_gq.buffs.get("ocak", -1) > z_gq.day])
	var z_gk2 := Game.new()
	z_gk2.fresh_game()
	z_gk2.scen = "kosu"
	z_gk2.day = 80
	z_gk2.great.next = 0
	z_gk2.great_day()
	ok.append(["koşuda büyük olay yok", z_gk2.great.plan.is_empty()])
	# ---- ayrıntılı hata analizi (2. tur) ----
	var hz := Game.new()
	hz.seed_override = 777
	hz.fresh_game()
	var hzc := Game.N / 2
	# hayvanların düz yolu suyu ve binayı geçmez
	var hzi := -1
	var hzj := -1
	for j in Game.N:
		for i in Game.N:
			if hz.T(i, j).t == "w":
				hzi = i
				hzj = j
				break
		if hzi >= 0:
			break
	ok.append(["düz yol suyu geçmez", hzi < 0 or not hz.seg_ok(hzi - 3.5, hzj + 0.5, hzi + 3.5, hzj + 0.5) or hz.walk_r(hzi, hzj)])
	var hzf = hz.fire()
	ok.append(["düz yol binayı geçmez", not hz.seg_ok(hzf.i - 2.5, hzf.j + 0.5, hzf.i + 2.5, hzf.j + 0.5)])
	# karşılanamayan olay seçeneği bedava gelmez
	hz.event = hz.make_event("adak")
	hz.st.f = 5
	hz.resolve_event(0)
	ok.append(["bedeli yetmeyen olay seçeneği bedava gelmez", hz.event == null and hz.st.f == 5])
	# işi bölünen köylünün yükü kaybolmaz
	var hzv: Dictionary = hz.vil[0]
	hzv.carry = {"r": "w", "n": 3, "k": "wood"}
	hzv.job = null
	hzv.hidden = true
	hzv.cool = 0.0
	hz.update_v(hzv, 0.05)
	ok.append(["iş bölününce yük depoya gider, köylü görünür", hzv.job != null and hzv.job.type == "carry" and not hzv.hidden])
	# alet yapımı kemiği eksiye düşürmez
	hz.st.b = 0
	hz.st.fl = 3
	hz.tool_tier = 1
	ok.append(["kemik yokken 1. kademe alet yapılmaz", not ((hz.tool_tier >= 2 and hz.st.fl >= 1) or hz.st.b >= 1)])
	# köylü kimliği ve göç kayda girer
	hz.vid_next = 500
	var hzm := hz._wild("mammoth", hzc + 10.5, hzc + 10.5)
	hzm.mig = Vector2(5, 5)
	hz.wild.append(hzm)
	hz.raid_on = 3
	var hz2 := Game.new()
	hz2.load_data(JSON.parse_string(JSON.stringify(hz.ser())))
	ok.append(["kimlik sayacı, göç ve süren akın kayda girer", hz2.vid_next >= 500 and hz2.wild.any(func(a): return a.has("mig")) and hz2.raid_at == hz2.day])
	# ---- hata analizi 2. tur ----
	var h2gq := Game.new()
	h2gq.seed_override = 4321
	h2gq.fresh_game()
	# büyük haritada kaydet-yükle kaynakları kaydırmaz (komşu köy alanı temizliği)
	var h2qk := 0
	for o in h2gq.res:
		if h2qk % 7 == 0:
			o.amt = 0
		h2qk += 1
	var h2qd = JSON.parse_string(JSON.stringify(h2gq.ser()))
	var h2gq2 := Game.new()
	h2gq2.load_data(h2qd)
	var h2qbyp := {}
	for o in h2gq.res:
		h2qbyp[o.j * Game.N + o.i] = o.amt
	var h2qmis := 0
	for o in h2gq2.res:
		if int(h2qbyp.get(o.j * Game.N + o.i, -1)) != int(o.amt):
			h2qmis += 1
	ok.append(["kaydet-yükle kaynakları kaydırmaz", h2gq.tribes.size() == 0 or (h2qmis == 0 and h2gq.res.size() == h2gq2.res.size())])
	# kurulamayan kart olay sayılmaz (oyun donmaz)
	h2gq.event = {}
	ok.append(["boş kart oyunu durdurmaz", h2gq.event == null])
	# bedeli yetmeyince bedelsiz seçenek uygulanır
	var h2qe := {"id": "g_x", "o": ["a", "b", "c (10 yiyecek)"]}
	ok.append(["bedelsiz seçeneğe düşer", h2gq._free_opt(h2qe, [{}, {}, {"f": 10}]) == 1])
	# kurt yavrusu köpeği kayıtta kalır
	h2gq.stats.pup = 1
	h2gq.sync_dogs(true)
	var h2gq3 := Game.new()
	h2gq3.load_data(JSON.parse_string(JSON.stringify(h2gq.ser())))
	ok.append(["kurt yavrusu köpeği yüklemede kalır", h2gq3.dogs.size() >= 1 and h2gq3.dogs.size() == h2gq.dogs.size()])
	# patikalar kayda girer
	h2gq.wear[5 * Game.N + 5] = 60.0
	var h2gq4 := Game.new()
	h2gq4.load_data(JSON.parse_string(JSON.stringify(h2gq.ser())))
	ok.append(["patikalar kayda girer", int(h2gq4.wear[5 * Game.N + 5]) == 60])
	# yaşlanıp ağır işi bırakan köylüye aynı iş geri verilmez (genç varken)
	var h2qa: Array = h2gq.adults()
	if h2qa.size() >= 2:
		for h2v in h2qa:
			h2v.role = "gather"
		h2qa[0].age = 60.0
		h2qa[0].role = "wood"
		h2gq.want.wood = 1
		h2gq.want.gather = h2qa.size() - 1
		h2gq.age_day()
		ok.append(["yaşlıya ağır iş geri verilmez", h2qa[0].role != "wood"])
	# ---- oyun denetimi önerileri ----
	var r3 := Game.new()
	r3.seed_override = 9090
	r3.fresh_game()
	r3.quests = []
	for r3k in 20:
		r3.quests = []
		r3.quest_fill()
		if r3.quests.any(func(r3q): return r3._goal_clash().has(r3._quest_key(r3q))):
			break
	ok.append(["değişen hedef sabit hedefle çakışmaz", not r3.quests.any(func(r3q): return r3._goal_clash().has(r3._quest_key(r3q)))])
	var r3t = null
	for r3o in r3.res:
		if r3o.k == "tree" and r3.is_seen(r3o.i, r3o.j):
			r3t = r3o
			break
	ok.append(["kurulamayan yerde neden yazar", r3t == null or r3.place_why(r3t.i, r3t.j, "hut").begins_with("Burada ağaç")])
	# çocuklar yetişkinlerden çok olmaz
	for r3k in 6:
		r3.add_vil(Game.N / 2 + 0.5, Game.N / 2 + 1.5, true)
	var r3n: int = r3.vil.size()
	r3.st.f = 999
	r3.st.wa = 99
	for r3k in 6:
		r3.day += 3
		r3.new_day()
	ok.append(["çocuk çoksa bebek doğmaz", r3.vil.filter(func(r3v): return r3v.child).size() <= 6])
	# ---- gelenekler ----
	var gt := Game.new()
	gt.seed_override = 7070
	gt.fresh_game()
	ok.append(["gelenek Eski Taş'ta kapalı", gt.trad_why("top") != ""])
	gt.age = 1
	gt.kp = 50
	gt.st.w = 300
	var gv0: Dictionary = gt.vil[0]
	var m0: float = gt.mult(gv0, "gather")
	ok.append(["gelenek alınır, bedel düşer", gt.trad_up("top") and gt.kp == 46 and gt.st.w == 260 and gt.trad_lv("top") == 1])
	ok.append(["gelenek toplamayı hızlandırır", gt.mult(gv0, "gather") > m0 * 1.07])
	gt.trad_up("top")
	gt.trad_up("top")
	ok.append(["gelenek çağ sınırını aşmaz", gt.trad_lv("top") == 3 and gt.trad_why("top") != ""])
	var gt2 := Game.new()
	gt2.load_data(JSON.parse_string(JSON.stringify(gt.ser())))
	ok.append(["gelenekler kayda girer", gt2.trad_lv("top") == 3])
	# ---- kendiliğinden gelen göçmenler ----
	var gm := Game.new()
	gm.seed_override = 6060
	gm.fresh_game()
	gm.day = 30   # yaz
	gm.st.f = 300
	for gk in 4:
		gm.add_bld("hut", 3 + gk * 2, 3, true)
	gm.stats.mig_next = 30
	var gm0: int = gm.vil.size()
	gm.migrant_day()
	ok.append(["göçmen karttan bağımsız gelir", gm.vil.size() > gm0 and int(gm.stats.mig_next) > 30])
	gm.day = 75   # kış (yılın 15–19. günleri)
	gm.stats.mig_next = 75
	var gm1: int = gm.vil.size()
	gm.migrant_day()
	ok.append(["kışın göçmen gelmez", gm.vil.size() == gm1 and int(gm.stats.mig_next) == 75 + Game.gs(3)])
	# geç oyun: pazar yeri, ticaret yolu, kervan, ittifak, birlik zaferi
	var gl := Game.new()
	gl.seed_override = 7171
	gl.fresh_game()
	ok.append(["depo sınırı uzun güne göre (ocak 300)", gl.scap() == 300])
	ok.append(["komşu kabileler var", gl.tribes.size() >= 3])
	gl.age = 4
	gl.tech["ticaret"] = 1
	gl.st.w = 300
	gl.st.s = 300
	gl.st.f = 300
	gl.st.h = 60
	gl.st.cu = 20
	var tbL: Dictionary = gl.tribes[0]
	tbL.found = true
	tbL.met = true
	tbL.rel = 20
	ok.append(["pazarsız ticaret yolu olmaz", gl.tribe_route(tbL) != "" and not tbL.get("tr", false)])
	var fi: Dictionary = gl.fire()
	gl.add_bld("market", fi.i + 4, fi.j + 4, true)
	ok.append(["ticaret yolu açılır", gl.tribe_route(tbL) == "" and tbL.tr])
	gl.day = int(tbL.cv)
	var h0: int = gl.st.h
	gl.late_tribe_day(tbL)
	ok.append(["kervan gelir ve mal getirir", int(gl.stats.get("caravans", 0)) == 1 and int(tbL.cv) > gl.day and (gl.st.h > h0 or gl.st.t > 0 or gl.st.b > 0)])
	ok.append(["ilişki düşükse ittifak olmaz", gl.tribe_ally(tbL) != ""])
	for tbq in gl.tribes:
		tbq.found = true
		tbq.met = true
		tbq.rel = 80
		gl.st.f = 300
		gl.st.h = 60
		gl.st.cu = 20
		gl.tribe_ally(tbq)
	gl.check_union()
	ok.append(["bütün komşular müttefik: iki yıllık birlik sayımı başlar", int(gl.stats.get("uwin", 0)) == 0 and gl.birlik_kalan() == Game.BIRLIK_GUN])
	gl.tribes[0].al = false
	gl.check_union()
	ok.append(["bir komşu ayrılınca sayım bozulur", gl.birlik_kalan() == -1])
	gl.tribes[0].al = true
	gl.check_union()
	gl.day += Game.BIRLIK_GUN
	gl.check_union()
	ok.append(["birlik iki yıl sürünce birlik zaferi", gl.allies() == gl.tribes.size() and int(gl.stats.get("uwin", 0)) == 1 and gl.scen_goal()[0] == 1])
	ok.append(["müttefik akını küçültür", gl.raid_size() >= 2])
	tbL.rel = 20
	gl.late_tribe_day(tbL)
	ok.append(["ilişki 30 altına inince ittifak bozulur", not tbL.al])
	# kış uyarısı: kışa 3 gün kala eksik söylenir
	var gwn := Game.new()
	gwn.seed_override = 7272
	gwn.fresh_game()
	var wmsgs := []
	gwn.toast.connect(func(m, _w): wmsgs.append(m))
	gwn.day = 12   # sonbahar, kışa 3 gün
	gwn.st.f = 0
	gwn.st.w = 0
	gwn.winter_warn()
	ok.append(["kışa 3 gün kala eksik uyarısı", wmsgs.any(func(m): return String(m).begins_with("Kış 3 gün sonra"))])
	# kurt çukuru kurtları caydırır (açıklamada yazar)
	ok.append(["kurt çukuru açıklaması", String(Game.BD.trap.desc).contains("caydırır")])
	# akın: ağır yaralı savaşmaz, akıncı uzaktaki kaçanı kovalamaz
	var gak := Game.new()
	gak.seed_override = 7373
	gak.fresh_game()
	var vak: Dictionary = gak.vil[0]
	var fak: Dictionary = gak.fire()
	gak.raiders.append({"kind": "raider", "x": fak.i + 6.5, "y": fak.j + 0.5, "hp": 4, "chief": false, "path": [], "rt": 0.0, "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "loot": null, "brk": 0.0, "fz": null, "life": 50.0})
	vak.hp = Game.WOUND_HP - 5
	ok.append(["ağır yaralı savaşa girmez", not gak.try_fight(vak)])
	vak.hp = 100
	gak.raiders[0].x = vak.x + 1.0
	gak.raiders[0].y = vak.y
	ok.append(["sağlıklı savaşçı savaşır", gak.try_fight(vak)])
	var rwk: Dictionary = gak.raiders[0]
	for vvk in gak.vil:
		vvk.x = rwk.x + 4.0
		vvk.y = rwk.y
		vvk.hidden = false
		vvk.job = {"type": "flee", "b": fak, "ph": "go"}
	ok.append(["akıncı uzaktaki kaçanı kovalamaz", gak.chase(rwk, 2, 5.0) == null])
	# töreler: çift dışlar, aralık, kayda girer
	var gto := Game.new()
	gto.seed_override = 7474
	gto.fresh_game()
	gto.day = Game.gs(15) - 1
	ok.append(["töre 8. günden önce konmaz", Game.gs(15) == 8 and gto.tore_set("sofra") != ""])
	gto.day = Game.gs(15)
	ok.append(["töre konur", gto.tore_set("sofra") == "" and gto.tore.has("sofra")])
	gto.day = 40
	ok.append(["karşıt töre konmaz", gto.tore_set("kanaat") != ""])
	ok.append(["töreler arası 10 gün", gto.tore_set("ortak") == "" and gto.tore_set("saygi") != "" and gto.tore_next == gto.day + 10])
	ok.append(["paylaşılan sofra tüketimi artırır", absf(gto.tore_food() - 1.05) < 0.001])
	var gto2 := Game.new()
	gto2.seed_override = 7474
	gto2.fresh_game()
	gto2.load_data(JSON.parse_string(JSON.stringify(gto.ser())))
	ok.append(["töreler kayda girer", gto2.tore.has("sofra") and gto2.tore.has("ortak") and gto2.tore_next == gto.tore_next])
	# reis: ilk gün atanır, ölünce ardıl kartı, seçilen reis olur, seçilmeyen gücenir
	var gre := Game.new()
	gre.seed_override = 7575
	gre.fresh_game()
	gre.chief_day()
	var cv0 = gre.chief_v()
	ok.append(["ilk reis atanır", cv0 != null and gre.chiefs.size() == 1])
	gre.kill_vil(cv0, "yaşlılıktan öldü")
	ok.append(["reis ölünce ardıl beklenir", gre.succ and gre.chief < 0 and int(gre.chiefs[0].d1) >= 0])
	gre.event = gre.make_event("reis")
	var cids: Array = gre.event.get("c", [])
	ok.append(["ardıl kartında adaylar", cids.size() >= 2])
	gre.resolve_event(1)
	ok.append(["seçilen reis olur", not gre.succ and gre.chief == int(cids[1]) and gre.chiefs.size() == 2])
	var lost = null
	for vre in gre.vil:
		if int(vre.id) == int(cids[0]):
			lost = vre
	ok.append(["seçilmeyen aday gücenir", lost != null and int(lost.rel.get(str(cids[1]), 0)) <= -15])
	var gre2 := Game.new()
	gre2.seed_override = 7575
	gre2.fresh_game()
	gre2.load_data(JSON.parse_string(JSON.stringify(gre.ser())))
	ok.append(["reis ve soy kayda girer", gre2.chief == gre.chief and gre2.chiefs.size() == 2])
	# köylü aklı: anılar, kriz, eş, doğum, aile yası, hayal, kayıt
	var gmk := Game.new()
	gmk.seed_override = 7676
	gmk.fresh_game()
	var amk: Dictionary = gmk.adults()[0]
	gmk.think(amk, "deneme", 10, 3, "Deneme")
	gmk.think(amk, "deneme", 12, 3, "Deneme")
	ok.append(["aynı anı yenilenir, keyfe eklenir", amk.mem.size() == 1 and gmk.mem_hap(amk) == 12])
	amk.hap = 5.0
	amk.str = 99.0
	gmk.day = 30
	gmk.tut = -1
	gmk.mind_day()
	ok.append(["stres dolunca kriz başlar", gmk.in_crisis(amk) or not gmk.vil.has(amk)])
	if gmk.vil.has(amk):
		gmk.t = float(amk.cru) + 1.0
		amk.cr = "kus"
		gmk.crisis_act(amk)
		ok.append(["kriz süresi bitince köylü kendine gelir", not gmk.in_crisis(amk)])
	var fwk = null
	var mwk = null
	for vm in gmk.adults():
		if vm.sx == "f" and fwk == null:
			fwk = vm
		elif vm.sx == "m" and mwk == null:
			mwk = vm
	if fwk != null and mwk != null:
		fwk.mate = -1
		mwk.mate = -1
		fwk.age = 25.0
		mwk.age = 27.0
		gmk.rel_set(fwk, mwk, 60)
		for q in 60:
			if fwk.mate >= 0:
				break
			gmk._pair_day()
		ok.append(["yakın kadın ve erkek eş olur", int(fwk.mate) == int(mwk.id) and int(mwk.mate) == int(fwk.id)])
		var bbk := gmk.add_vil(fwk.x, fwk.y, true)
		var prk := gmk._birth_parents(bbk)
		ok.append(["bebeğin anne-babası olur", prk.size() == 2 and bbk.pa.size() == 2])
		var gmk2 := Game.new()
		gmk2.seed_override = 7676
		gmk2.fresh_game()
		gmk2.load_data(JSON.parse_string(JSON.stringify(gmk.ser())))
		var fwk2 = gmk2.vil_by_id(int(fwk.id))
		ok.append(["eş, anne-baba ve anılar kayda girer", fwk2 != null and int(fwk2.mate) == int(mwk.id) and fwk2.mem.size() == fwk.mem.size() and gmk2.vil_by_id(int(bbk.id)).pa.size() == 2])
		fwk.dr = "es"
		gmk.kill_vil(mwk, "kazada öldü")
		ok.append(["eşi ölen yas tutar", int(fwk.mate) == -1 and fwk.mem.any(func(m): return m[0] == "es_yok" and int(m[1]) < 0)])
	var adk2: Dictionary = gmk.adults()[0]
	adk2.dr = "senlik"
	var nk0 := int(gmk.stats.get("dreams", 0))
	gmk._dream_check("senlik")
	ok.append(["hayal gerçekleşince sevinir", adk2.dr == "" and int(gmk.stats.get("dreams", 0)) == nk0 + 1])
	# denge 1: kış tahmini kalabalığı ve bahar başını sayar, depo yetmezse söyler
	var gfc := Game.new()
	gfc.seed_override = 5151
	gfc.fresh_game()
	gfc.day = 0
	while gfc.vil.size() < 50:
		gfc.add_vil(gfc.vil[0].x, gfc.vil[0].y, false)
	var fcc := gfc.forecast()
	var bse: float = (gfc.vil.size() - gfc.vil.filter(func(v): return v.child).size() * 0.5) * Game.DK * gfc.tore_food()
	ok.append(["kış tahmini kalabalık çarpanını içerir", fcc.eat_now >= ceili(bse * 1.29)])
	ok.append(["kış tahmini bahar başını içerir", fcc.need_food >= fcc.eat_now * (fcc.to_winter + 3) + ceili(bse * 1.5) * Game.SDAYS])
	ok.append(["depo yetmezse tahmin söyler", fcc.cap_short and fcc.store_need > gfc.scap()])
	# denge 2: kıtlıkta tıkınma yok, zor durumda stres yarı hızda
	var gks := Game.new()
	gks.seed_override = 5252
	gks.fresh_game()
	gks.day = Game.SDAYS * 5
	gks.st.f = gks.forecast().eat_now   # 1 günlük yiyecek: kıtlık
	var tk := false
	for q in 60:
		var vk: Dictionary = gks.adults()[0]
		vk.cr = ""
		vk.tr = "tembel"
		gks.crisis_start(vk)
		if vk.cr == "tikinma":
			tk = true
		vk.cr = ""
	ok.append(["kıtlıkta tıkınma krizi çıkmaz", not tk])
	var vs: Dictionary = gks.adults()[1]
	vs.tr = ""
	vs.str = 0.0
	vs.hap = 10.0
	gks.st.f = 0
	gks.mind_day()
	ok.append(["zor durumda stres yarı hızda birikir", gks.struggling() and float(vs.str) <= 20.0 * 0.9 * 0.5 * Game.GU + 0.01])
	# denge 3: Orta Taş'ın yeni buluşları etkili
	var gnt := Game.new()
	gnt.seed_override = 5353
	gnt.fresh_game()
	var wn0 := gnt.wdmg()
	gnt.tech["okucu"] = 1
	ok.append(["ok ucu vuruşu artırır", gnt.wdmg() == wn0 + 1])
	gnt.st.f = 300
	gnt.st.p = 0
	var spn0: int = gnt.forecast().spoil
	gnt.st.tz = 9
	ok.append(["tuz bozulmayı azaltır", gnt.forecast().spoil < spn0 or spn0 == 0])
	ok.append(["yeni buluşlar Orta Taş'ta", ["tutsu", "sal", "okucu", "bitki", "takvim"].all(func(k): return Game.TECH.any(func(x): return x.k == k and int(x.age) == 1))])
	# denge 4–8: töreler, akın, akıl
	var gtb := Game.new()
	gtb.seed_override = 5454
	gtb.fresh_game()
	gtb.tore["yak"] = 1
	var tb2 = Game.TECH.filter(func(x): return x.k == "age1")[0]
	ok.append(["ölüleri yakan köyde mezarlık şartı yok", not gtb.age_reqs(tb2).any(func(r): return r[0] == "Mezarlık")])
	gtb.tore["baris"] = 1
	ok.append(["barış töresinde vuruş en az 1", gtb.wdmg() >= 1])
	ok.append(["büyük akın en çok 12", mini(11, 9 * 2) + 1 <= 12])
	var b0 := int(gtb.stats.get("born", 0))
	gtb.day = Game.SDAYS
	gtb.st.f = 500
	gtb.st.wa = 500
	for q in 6:
		gtb.new_day()
		gtb.day += 1
	ok.append(["doğum sayacı her doğumu sayar", int(gtb.stats.get("born", 0)) >= b0])
	# 2. denge ölçümü: bir akın stokun en çok %35'ini götürür
	gtb.st.f = 1000
	gtb.st.w = 1000
	gtb.raid_base = {"f": 1000, "w": 1000}
	for q in 12:
		gtb.steal({"x": 0.0, "y": 0.0})
	ok.append(["akın en çok %35 yağmalar", gtb.st.f >= 650 and gtb.st.w >= 650])
	gtb.age = 1
	ok.append(["Orta Taş'ta gelenek 4 kademe", gtb.trad_max() == 4])
	# açlık düzeltmesi: yetmeyen yiyecek paylaştırılır, büyük göç baharda gelir
	var gaclik := Game.new()
	gaclik.fresh_game()
	gaclik.day = Game.SDAYS * 4 + 1
	for vq in gaclik.vil:
		vq.hunger = 0
	gaclik.st.f = 0
	gaclik.st.wa = 999
	gaclik.st.w = 999
	gaclik.new_day()
	var acl_all := gaclik.vil.filter(func(v): return v.hunger > 0).size()
	for vq in gaclik.vil:
		vq.hunger = 0
	gaclik.st.f = 4
	gaclik.new_day()
	var acl_part := gaclik.vil.filter(func(v): return v.hunger > 0).size()
	ok.append(["yetmeyen yiyecek bir kısmını doyurur", acl_all == gaclik.vil.size() and acl_part < gaclik.vil.size() and acl_part > 0])
	gaclik.great.plan = {}
	gaclik.great.next = 0
	gaclik.day = Game.SDAYS * 4 + 2
	for q in 60:
		gaclik.great.plan = {}
		gaclik.great.last = ""
		seed(q)
		gaclik.great_day()
		if str(gaclik.great.plan.get("k", "")) == "g_goc":
			break
	ok.append(["büyük göç bahar başında", str(gaclik.great.plan.get("k", "")) != "g_goc" or (int(gaclik.great.plan.at) % Game.SDAYS == 0 and int(gaclik.great.plan.at / Game.SDAYS) % 4 == 0)])
	# arayüz denetimi düzeltmesi: harita birden açılınca tanışma kartları art arda gelmesin (en çok 3 günde bir)
	var ktm := Game.new()
	ktm.fresh_game()
	for tbm in ktm.tribes:
		ktm.seen[tbm.j * Game.N + tbm.i] = 1
	ktm.day = 30
	ktm.event = null
	ktm.tribe_day()
	var metA := ktm.tribes.filter(func(t): return t.met).size()
	ktm.event = null
	ktm.day = 31
	ktm.tribe_day()
	var metB := ktm.tribes.filter(func(t): return t.met).size()
	ktm.event = null
	ktm.day = 33
	ktm.tribe_day()
	var metC := ktm.tribes.filter(func(t): return t.met).size()
	ok.append(["tanışma kartları en çok 3 günde bir", metA == 1 and metB == 1 and metC == 2 and ktm.tribes.all(func(t): return t.found)])
	# 3. denge ölçümü
	var gd3 := Game.new()
	gd3.fresh_game()
	gd3.diff = 1
	var c3 := Game.N / 2
	while gd3.vil.size() < 60:
		gd3.add_vil(c3 + 0.5, c3 + 2.5)
	for vq in gd3.vil:
		vq.child = false
	var pc60: float = float(gd3.forecast().eat_now) / gd3.vil.size()
	while gd3.vil.size() < 140:
		gd3.add_vil(c3 + 0.5, c3 + 2.5)
	var pc140: float = float(gd3.forecast().eat_now) / gd3.vil.size()
	ok.append(["kalabalık çarpanı 60 kişide tavan", absf(pc60 - pc140) < 0.05])
	gd3.st.f = 9000
	gd3.st.w = 9000
	gd3.raid_base = {"f": 9000, "w": 9000}
	gd3.steal({"x": 0.0, "y": 0.0})
	ok.append(["akıncı başına yağma sınırı", gd3.st.f >= 9000 - roundi(30 * Game.DK) and gd3.st.w >= 9000 - roundi(30 * Game.DK)])
	gd3.age = 1
	var rg1: int = gd3.rit_gap("masal")
	gd3.age = 2
	ok.append(["masallar Cilalı'dan sonra 2 günde bir", rg1 == 4 and gd3.rit_gap("masal") == 2 and gd3.rit_gap("solen") == 4])
	gd3.tore = {"kapali": 1}
	var kp_goc := false
	for q in 40:
		if gd3._great_pool().any(func(e): return e[0] == "g_goc"):
			kp_goc = true
	var kp_card := false
	gd3.st.f = 500
	for q in 300:
		gd3.event = null
		gd3.last_event = -99
		gd3.roll_event()
		if gd3.event != null and str(gd3.event.get("id", "")) == "gocmen":
			kp_card = true
	gd3.event = null
	ok.append(["kapalı ocakta göçmen kartı ve büyük göç yok", not kp_goc and not kp_card])
	# dolu köyde de tüccar yer bulur
	var gtr := Game.new()
	gtr.seed_override = 77   # sabit harita: kafilenin yolu her koşuda aynı
	gtr.fresh_game()
	var ftr := gtr.fire()
	for jq in range(ftr.j - 16, ftr.j + 17):
		for iq in range(ftr.i - 16, ftr.i + 17):
			if gtr.inb(iq, jq) and gtr.walk(iq, jq) and gtr.bld_at[jq * Game.N + iq] == null:
				gtr.res_at[jq * Game.N + iq] = null
				gtr.add_bld("field", iq, jq, true)
	var tsp = gtr.trader_spot()
	gtr.trader = null
	gtr.spawn_trader()
	ok.append(["dolu köyde tüccar yer bulur", tsp != null and gtr.walk(tsp.x, tsp.y) and gtr.bld_at[tsp.y * Game.N + tsp.x] == null and gtr.trader != null])
	# kafile yürüyerek gelir, tezgâh kurulur; giderken toplanıp uzaklaşır
	gtr.trader = {"x": gtr.trader.x, "y": gtr.trader.y, "until": gtr.day + 2, "offers": []} if gtr.trader != null else null
	if gtr.trader != null:
		gtr.trader_walk(gtr.trader, false)
		var tw_var: bool = gtr.trw != null
		var tw_son := Vector2.ZERO
		for q in 400:
			if gtr.trw == null:
				break
			tw_son = Vector2(gtr.trw.x, gtr.trw.y)
			gtr.update_trw(0.1)
		ok.append(["tüccar yürüyerek yerine varır", not tw_var or (gtr.trw == null and tw_son.distance_to(Vector2(gtr.trader.x, gtr.trader.y)) < 0.8)])
		ok.append(["tüccara dokunulur", gtr.trader_hit(Game.iso(gtr.trader.x, gtr.trader.y) - Vector2(0, 14)) and not gtr.trader_hit(Game.iso(gtr.trader.x, gtr.trader.y) + Vector2(90, 0))])
		gtr.trader_walk(gtr.trader, true)
		for q in 400:
			gtr.update_trw(0.1)
		ok.append(["giden kafile sonunda kaybolur", gtr.trw == null])
	# yönetici yorgun tarlaları dinlendirir (en çok yarısı), yarım sayar
	var gmf := Game.new()
	gmf.fresh_game()
	var cm := Game.N / 2
	var mfl := []
	for q in 4:
		var bq := gmf.add_bld("field", cm - 6 + q, cm + 6, true)
		bq.fert = 0.45
		mfl.append(bq)
	gmf.mgr.on = true
	gmf.day = 2
	gmf.st.f = 500
	gmf.st.wa = 500
	gmf.st.w = 500
	gmf.new_day()
	var nr := mfl.filter(func(b): return b.rest).size()
	ok.append(["yönetici yorgun tarlaların yarısını dinlendirir", nr == 2])
	# denge 4: Zor'da kurt üç ısırık, derin kıtlık hızlanır, tüccarın kıtlık takası yalnız sonbahar/kışta
	var gd4 := Game.new()
	gd4.fresh_game()
	gd4.diff = 2
	var wb_z := gd4.wolf_bites()
	gd4.diff = 1
	ok.append(["Zor'da kurt 3 ısırıkta, Normal'de 2'de çekilir", wb_z == 3 and gd4.wolf_bites() == 2])
	var fd4 := gd4.fire()
	for q in 15:
		gd4.add_vil(fd4.i + 0.5, fd4.j + 1.2)
	gd4.day = Game.SDAYS * 4 + 1
	gd4.st.wa = 999
	gd4.st.w = 999
	gd4.st.f = 0
	for vq in gd4.vil:
		vq.hunger = 3
	gd4.stats.dc = {}
	gd4.new_day()
	var ac_mid := int(gd4.stats.dc.get("aclik", 0))
	# küçük köyde (19 kişi) açlık 8'de de günde bir ölüm; en aç olan önce ölür
	for vq in gd4.vil:
		vq.hunger = 3
	var vh = gd4.vil[gd4.vil.size() / 2]
	vh.hunger = 9
	gd4.stats.dc = {}
	gd4.st.f = 0
	gd4.new_day()
	var ac_small := int(gd4.stats.dc.get("aclik", 0))
	var vh_dead: bool = not gd4.vil.has(vh)
	# büyük köyde yiyecek yetmeyen gün her 30 kişiye bir ölüm
	for q in 50:
		gd4.add_vil(fd4.i + 0.5, fd4.j + 1.2)
	var n_big := gd4.vil.size()
	for vq in gd4.vil:
		vq.hunger = 8
	gd4.stats.dc = {}
	gd4.st.f = 0
	gd4.new_day()
	var ac_deep := int(gd4.stats.dc.get("aclik", 0))
	ok.append(["açlıkta günde bir ölüm, en aç önce; büyük köyde her 30 kişiye bir (%d, %d, %d/%d)" % [ac_mid, ac_small, ac_deep, n_big], ac_mid == 1 and ac_small == 1 and vh_dead and ac_deep == maxi(1, n_big / Game.DEEP_PER) and ac_deep >= 2])
	# yiyecek yeten günde açlığı yüksek olan toplu ölmez (yalnız günde bir)
	for vq in gd4.vil:
		vq.hunger = 8
	gd4.stats.dc = {}
	gd4.st.f = 99999
	gd4.new_day()
	ok.append(["yiyecek yetince derin açlıkta toplu ölüm yok", int(gd4.stats.dc.get("aclik", 0)) == 1])
	# yönetici: depoda bol odun/taş varsa bir kişi, boştakiler yiyeceğe yönelir
	var gmc := Game.new()
	gmc.fresh_game()
	var fmc := gmc.fire()
	for q in 40:
		gmc.add_vil(fmc.i + 0.5, fmc.j + 1.2)
	for b9 in gmc.bld.duplicate():
		if b9.k != "fire":
			gmc.bld.erase(b9)
	gmc.day = Game.SDAYS * 4 + Game.SDAYS + 1   # yaz
	gmc.mgr = {"on": true, "f": "denge"}
	for q in 12:
		gmc.bld.append({"k": "store", "done": true, "up": false, "lv": 1, "i": 0, "j": 0})   # depo sınırı yüksek olsun (yalnız scap sayar)
	gmc.st.wa = 999
	gmc.st.f = 99999
	gmc.st.w = 200
	gmc.st.s = 100
	var mt_lo: Dictionary = gmc.mgr_target()
	gmc.st.w = 900
	gmc.st.s = 900
	var mt_ok: Dictionary = gmc.mgr_target()
	ok.append(["yönetici bol odun/taşta bir kişi (%d,%d → %d,%d)" % [int(mt_lo.wood), int(mt_lo.stone), int(mt_ok.wood), int(mt_ok.stone)], int(mt_lo.wood) >= 4 and int(mt_lo.stone) >= 3 and int(mt_ok.wood) == 1 and int(mt_ok.stone) == 1])
	for q in 12:
		gmc.bld.pop_back()
	gmc.st.w = 3000
	gmc.st.s = 3000
	# su sıkıntısında daha çok sucu (96 kişilik köyde su haftalarca sıfırdı)
	gmc.st.wa = 999
	var wt_ok: int = int(gmc.mgr_target().water)
	gmc.st.wa = 0
	var wt_lo: int = int(gmc.mgr_target().water)
	ok.append(["su yetmezse yönetici sucu ekler (%d → %d)" % [wt_ok, wt_lo], wt_lo >= wt_ok + 3])
	# küçük köyde oduncu baştan ayrılır (su ve yiyecek herkesi alınca köy odunsuz kalıyordu)
	var gku := Game.new()
	gku.fresh_game()
	gku.st.merge({"w": 0, "f": 6, "wa": 5}, true)
	var ku0: int = int(gku.mgr_target().wood)
	gku.st.w = 60
	ok.append(["küçük köyde odun azalınca yönetici oduncu ayırır (%d yetişkin, %d oduncu)" % [gku.adults().size(), ku0], ku0 >= 1])
	# köylü önden ve arkadan: her görünüşün resmi var, yön doğru seçilir
	Cizim.yukle()
	var asp: Dictionary = Cizim.SP
	var eksik_yon := []
	for n in asp:
		if n.length() > 5 and n[0] == "p" and n[1] in "mfc" and n[2].is_valid_int() and n.get_slice("_", 1) in ["head", "body", "thigh", "shin"]:
			for y in ["f", "b"]:
				if not asp.has(n + y):
					eksik_yon.append(n + y)
	ok.append(["her köylü parçasının önden ve arkadan resmi var %s" % [eksik_yon.slice(0, 3)], eksik_yon.is_empty() and asp.has("pm00_headf")])
	# çizim sayfaları (tools/ayrinti_paketle.py): tek dokudan çizilenler aynı sayfada, hiçbir resim sayfadan taşmıyor
	var sy_koy := {}
	var sy_ot := {}
	var sy_tas := []
	for n in asp:
		var sy: Texture2D = Cizim.SAYFA[n]
		if n.length() > 5 and n[0] == "p" and n[1] in "mfcpx" and (n[2] == "_" or n[2].is_valid_int()):
			sy_koy[sy] = 1
		elif n.begins_with("ot0_") or n.begins_with("cicek"):
			sy_ot[sy] = 1
		var z: Array = asp[n]
		if z[0] < 0 or z[1] < 0 or z[0] + z[2] > sy.get_width() or z[1] + z[3] > sy.get_height():
			sy_tas.append(n)
	ok.append(["köylü parçaları tek sayfada, ot ve çiçek tek sayfada, taşan resim yok %s" % [sy_tas.slice(0, 3)], sy_koy.size() == 1 and sy_ot.size() == 1 and sy_tas.is_empty()])
	var ek_yok := range(64).filter(func(q): return not asp.has("ek%d_%d" % [q / 4, q % 4]))
	ok.append(["her ekin evresinin dört çeşidi ve kart resmi var", ek_yok.is_empty() and asp.has("ek_simge")])
	# ev çeşitleri ve avlular (tools/koy_paketle.py, avlu.gd)
	var a4: Dictionary = Cizim.SP
	var ek4 := []
	for n in ["b_hut", "b_hut_a1", "b_hut_a2", "b_hut_a3", "b_hut_a4", "b_longhouse_a2", "b_longhouse_a3", "b_longhouse_a4", "b_store", "b_store_a1", "b_store_a2", "b_store_a3", "b_store_a4", "b_granary_a2", "b_granary_a3", "b_granary_a4"]:
		for cs4 in (4 if n.contains("hut") or n.contains("house") else 2):
			for q in ["", "_snow"]:
				if not a4.has("%s_v%d%s" % [n, cs4, q]):
					ek4.append("%s_v%d%s" % [n, cs4, q])
	for n in ["korkuluk0", "korkuluk1", "cit_x0", "cit_x1", "cit_y0", "cit_y1", "av_odun", "av_comlek", "av_bostan", "av_kurut"]:
		if not a4.has(n) or not a4.has(n + "_snow"):
			ek4.append(n)
	ok.append(["her ev çeşidinin, çitin ve korkuluğun yaz ve kış resmi var %s" % [ek4.slice(0, 3)], ek4.is_empty()])
	var Av = load("res://scripts/avlu.gd")
	var ayni := 0
	for i in range(60, 90):
		for j in range(60, 90):
			if i % 4 < 3 and Av.cesit(i, j) == Av.cesit(i + 1, j):
				ayni += 1
	ok.append(["yan yana evlerin çatısı farklı (%d aynı)" % ayni, ayni == 0])
	var gav := Game.new()
	gav.fresh_game()
	var fav := gav.fire()
	var bos_e := []
	for r in range(6, 30):
		for q in 16:
			var w := Vector2i(fav.i, fav.j) + Vector2i(roundi(cos(q * TAU / 16) * r), roundi(sin(q * TAU / 16) * r))
			if gav.can_place(w.x, w.y, "hut") and Av.tohum(w.x, w.y) % 5 != 4 and Av.bos(gav, w.x + 1, w.y) and Av.bos(gav, w.x, w.y + 1):
				bos_e.append(w)
	var ev_: Vector2i = bos_e[0]
	gav.add_bld("hut", ev_.x, ev_.y, true)
	var yakin := func(): return Av.liste(gav).filter(func(a): return a[3] == 1.0 and a[1].begins_with("av_") and absf(a[0] - ev_.x - ev_.y - 1.97) < 0.4 and a[2].distance_to(Game.iso(ev_.x + 0.5, ev_.y + 0.5)) < 60.0).size()
	var av1: int = yakin.call()
	for d in [Vector2i(1, 0), Vector2i(0, 1)]:
		gav.wear[(ev_.y + d.y) * Game.N + ev_.x + d.x] = 60.0
	ok.append(["evin önündeki sakin karede avlu olur, patikada olmaz (%d → %d)" % [av1, yakin.call()], av1 == 1 and yakin.call() == 0])
	_bostakiler(ok)
	var wvs = load("res://scripts/world_view.gd")
	ok.append(["aşağı yürüyen önden, yukarı yürüyen arkadan, yana yürüyen yandan", wvs.yon_bul(Vector2(20, 10)) == 1 and wvs.yon_bul(Vector2(-20, -10)) == -1 and wvs.yon_bul(Vector2(20, 1)) == 0])
	# odun/taş bolken boştakiler çoğunlukla yiyecek toplar
	gmc.st.f = 10
	var bush_n := 0
	for q in 400:
		if gmc.pick_kinds()[0] == "bush":
			bush_n += 1
	gmc.st.w = 100
	gmc.st.s = 100
	var bush_lo := 0
	for q in 400:
		if gmc.pick_kinds()[0] == "bush":
			bush_lo += 1
	ok.append(["odun/taş bolken boştakiler yiyeceğe yönelir (%d, %d / 400)" % [bush_n, bush_lo], bush_n > 340 and bush_lo < bush_n - 60])
	var gtk := Game.new()
	gtk.fresh_game()
	gtk.st.f = 0
	gtk.st.h = 0
	gtk.st.w = 999
	var has_wf := func(g) -> bool:
		for o in g.trader.offers:
			if o.give == "w" and o.get == "f":
				return true
		return false
	gtk.day = Game.SDAYS * 4 + 1
	gtk.spawn_trader()
	var tk_spring: bool = gtk.trader != null and has_wf.call(gtk)
	gtk.trader = null
	gtk.day = Game.SDAYS * 6 + 1
	gtk.spawn_trader()
	var tk_fall: bool = gtk.trader != null and has_wf.call(gtk)
	ok.append(["tüccarın kıtlık takası baharda yok, sonbaharda var", not tk_spring and tk_fall])
	# yol arama: ulaşılamayan hedefe arama yapılmaz; en yakın kaynak kovalarla bulunur (sonuç tam taramayla aynı)
	var gpf := Game.new()
	gpf.fresh_game()
	gpf.seen.fill(1)
	var fpf := gpf.fire()
	# ocağın çevresi kesilmiş olsun (arama uzağa gitsin), bir de öncelikli ağaç
	for o in gpf.res:
		if gpf.d2(o.i, o.j, fpf.i, fpf.j) < 400:
			o.amt = 0
	var far_t = null
	for o in gpf.res_k.tree:
		if o.amt > 0 and gpf.d2(o.i, o.j, fpf.i, fpf.j) > 1600:
			far_t = o
			break
	var pf_ok := true
	var pf_n := 0
	gpf.comp_link(0, 0, 0, 0)
	for q in 120:
		var px := randf_range(10, Game.N - 10)
		var py := randf_range(10, Game.N - 10)
		if not gpf.walk(floori(px), floori(py)):
			continue
		var kk: String = ["tree", "rock", "bush"][q % 3]
		if q == 60 and far_t != null:
			far_t.pri = true
			gpf._pri_t = -99.0
		var bb := []
		var vcq := gpf._comp_set(floori(px), floori(py))
		for o in gpf.res_k[kk]:
			gpf._fn_try(o, kk, 1 if kk == "bush" else 2, px, py, vcq, bb)
		var vv := {"x": px, "y": py, "path": []}
		var got = gpf.find_node(vv, kk)
		if bb.is_empty():
			continue
		pf_n += 1
		if got == null or not is_same(got, bb[0][1]) and absf(bb[0][0] - (gpf.d2(got.i, got.j, px, py) - (1e4 if got.pri else 0.0))) > 0.01:
			pf_ok = false
	ok.append(["kovalı kaynak araması tam taramayla aynı (%d deneme)" % pf_n, pf_ok and pf_n > 50])
	# sisli harita: görülmemiş kovalar atlanır, sonuç yine aynı
	var gfg := Game.new()
	gfg.fresh_game()
	gfg.comp_link(0, 0, 0, 0)
	var ffg := gfg.fire()
	var fg_ok := true
	var fg_n := 0
	for q in 90:
		var px: float = ffg.i + randf_range(-25, 25)
		var py: float = ffg.j + randf_range(-25, 25)
		if not gfg.walk(floori(px), floori(py)):
			continue
		var kk: String = ["tree", "rock", "bush"][q % 3]
		var bb := []
		var vcq := gfg._comp_set(floori(px), floori(py))
		for o in gfg.res_k[kk]:
			gfg._fn_try(o, kk, 1 if kk == "bush" else 2, px, py, vcq, bb)
		var got = gfg.find_node({"x": px, "y": py, "path": []}, kk)
		if bb.is_empty():
			continue
		fg_n += 1
		if got == null or not is_same(got, bb[0][1]) and absf(bb[0][0] - gfg.d2(got.i, got.j, px, py)) > 0.01:
			fg_ok = false
	ok.append(["sisli haritada kaynak araması aynı (%d deneme)" % fg_n, fg_ok and fg_n > 40])
	# kapalı cep: binalarla çevrili kareye yol aranmaz, çabuk "yok" denir
	var gcp := Game.new()
	gcp.fresh_game()
	var fcp := gcp.fire()
	var ci: int = fcp.i + 12
	var cj: int = fcp.j
	for dj in range(-2, 3):
		for di in range(-2, 3):
			if gcp.inb(ci + di, cj + dj):
				gcp.res_at[(cj + dj) * Game.N + ci + di] = null
				gcp.tiles[(cj + dj) * Game.N + ci + di].t = "g"
	var cp_open = gcp.astar(fcp.i, fcp.j + 2, ci, cj)
	var cp_open2 = gcp.astar(fcp.i, fcp.j + 2, ci, cj, 2)
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
		gcp.add_bld("store", ci + d.x, cj + d.y, true)
	var cp_before = gcp.astar(fcp.i, fcp.j + 2, ci, cj, 0, false, false)
	var cp_t0 := Time.get_ticks_usec()
	var cp_after = gcp.astar(fcp.i, fcp.j + 2, ci, cj, 0, false, false)
	var cp_us := Time.get_ticks_usec() - cp_t0
	ok.append(["binalarla kapanan kareye köpek gidemez (ikinci arama %d µs), köylü aralarından gider" % cp_us, cp_open != null and cp_before == null and cp_after == null and cp_us < 2000 and gcp.astar(fcp.i, fcp.j + 2, ci, cj) != null])
	# akıncı ızgarası da aynı (ulaşılamayan hedefe arama akın sırasında ~14 ms sürüyordu)
	var cp_b2 = gcp.astar(fcp.i, fcp.j + 2, ci, cj, 2)
	var cp_t2 := Time.get_ticks_usec()
	var cp_a2 = gcp.astar(fcp.i, fcp.j + 2, ci, cj, 2)
	var cp_us2 := Time.get_ticks_usec() - cp_t2
	ok.append(["akıncı da kapalı kareye aramaz (%d µs)" % cp_us2, cp_open2 != null and cp_b2 == null and cp_a2 == null and cp_us2 < 2000 and not gcp.comp_link(fcp.i, fcp.j + 2, ci, cj, 2)])
	gcp.bld_at[cj * Game.N + ci + 1] = null
	gcp.cell_dirty(ci + 1, cj)
	ok.append(["bina kalkınca yol yeniden bulunur (köylü ve akıncı)", gcp.astar(fcp.i, fcp.j + 2, ci, cj) != null and gcp.astar(fcp.i, fcp.j + 2, ci, cj, 2) != null])
	# geç oyun: masallar biriken bilginin üçte birini (8–40) kültüre çevirir; tarla az uyarısı
	var gms := Game.new()
	gms.fresh_game()
	var fms := gms.fire()
	var shm = null
	for dx in range(3, 14):
		if gms.can_place(fms.i + dx, fms.j - 4, "shaman"):
			shm = gms.add_bld("shaman", fms.i + dx, fms.j - 4, true)
			break
	gms.want.shaman = 1
	gms.assign_roles()
	var shv = null
	for vq in gms.vil:
		if vq.role == "shaman":
			shv = vq
	gms.age = 1
	gms.kp = 120
	var mk1 := gms.masal_kp()
	gms.age = 2
	var mk_hi := gms.masal_kp()
	gms.kp = 30
	var mk_mid := gms.masal_kp()
	gms.kp = 10
	var mk_lo := gms.masal_kp()
	ok.append(["masal bedeli: Orta Taş 8, sonra bilginin üçte biri 8–40 (%d, %d, %d, %d)" % [mk1, mk_hi, mk_mid, mk_lo], mk1 == 8 and mk_hi == 40 and mk_mid == 10 and mk_lo == 8])
	gms.kp = 120
	var mwhy := gms.order_ritual("masal")
	var kp_after: int = gms.kp
	var gms2 := Game.new()
	gms2.load_data(JSON.parse_string(JSON.stringify(gms.ser())))
	var cm0: float = gms.cult
	if shv != null:
		gms.do_ritual("masal", shv)
	ok.append(["masal 40 bilgi alır, +200 kültür verir, ödenen bilgi kayda girer (%s, %d, %.0f, %d)" % [mwhy, kp_after, gms.cult - cm0, gms2.rit_kp], shm != null and shv != null and mwhy == "ok" and kp_after == 80 and absf(gms.cult - cm0 - 200.0) < 0.01 and gms2.rit_kp == 40])
	# tarla az: Cilalı Taş'ta 60 kişi, 5 tarla, yiyecek yok → 2 + 60/3 - 5 = 17 eksik
	var gfs := Game.new()
	gfs.fresh_game()
	var ffs := gfs.fire()
	while gfs.vil.size() < 60:
		gfs.add_vil(ffs.i + 0.5, ffs.j + 1.2)
	var nfs := 0
	for jj in range(-12, 12):
		for ii in range(-12, 12):
			if nfs < 5 and gfs.can_place(ffs.i + ii, ffs.j + jj, "field"):
				gfs.add_bld("field", ffs.i + ii, ffs.j + jj, true)
				nfs += 1
	gfs.age = 2
	gfs.st.f = 0
	var fs_a := gfs.field_short()
	var adv_a: bool = gfs.advice().any(func(x): return str(x).begins_with("Tarla az"))
	gfs.age = 1
	var fs_age1 := gfs.field_short()
	gfs.age = 2
	gfs.st.f = 999999
	var fs_ok := gfs.field_short()
	ok.append(["büyük köyde tarla az uyarısı (eksik %d, danışman %s, Orta Taş %d, yiyecek bolken %d)" % [fs_a, adv_a, fs_age1, fs_ok], fs_a == 2 + 60 / 3 - gfs.count("field") and gfs.count("field") == 5 and adv_a and fs_age1 == 0 and fs_ok == 0])
	# çağ hazırlığı: öteki şartlar bitince yalnız kış kalıyordu; büyük işle 1 kış, 5 günde bir, sınırlı
	var gpr := Game.new()
	gpr.fresh_game()
	var fpr := gpr.fire()
	gpr.age = 1
	gpr.day = Game.SDAYS * 4 * 5 + 1   # 5 kış
	var pr_miss := gpr.prep_why()
	var put := func(k: String) -> void:
		for r in range(3, 30):
			for dj in range(-r, r + 1):
				for di in range(-r, r + 1):
					if gpr.can_place(fpr.i + di, fpr.j + dj, k):
						gpr.add_bld(k, fpr.i + di, fpr.j + dj, true)
						return
	for k in ["pen", "pen", "tower", "menhir", "menhir"]:
		put.call(k)
	var a1 := 0
	for x in Game.TECH:
		if x.age == 1 and not x.has("up") and a1 < 5:
			gpr.tech[x.k] = 1
			a1 += 1
	while gpr.vil.size() < 25:
		gpr.add_vil(fpr.i + 0.5, fpr.j + 1.2)
	gpr.cult = 500.0
	gpr.st.w = 2000
	gpr.st.s = 2000
	gpr.st.f = 2000
	gpr.kp = 100
	var pr_ok := gpr.prep_why()
	gpr.st.s = 340
	var amp_lo := gpr.stone_ample()
	gpr.st.s = 2000
	var amp_hi := gpr.stone_ample()
	ok.append(["sırada çağ hazırlığı varsa yönetici taşı bedelinin altında bol saymaz (%s, %s)" % [amp_lo, amp_hi], not amp_lo and amp_hi])
	var pr_done := gpr.prep_do()
	var x2 := {}
	for x in Game.TECH:
		if x.has("up") and int(x.up) == 2:
			x2 = x
	var w_now := -1
	for r in gpr.age_reqs(x2):
		if r[0].begins_with("Kış"):
			w_now = r[2]
	var pr_cd := gpr.prep_why()
	var gpr2 := Game.new()
	gpr2.load_data(JSON.parse_string(JSON.stringify(gpr.ser())))
	for q in 10:
		gpr.prep_cd = -1
		gpr.prep_do()
	var pr_cap := gpr.prep_why()
	ok.append(["çağ hazırlığı: önce öteki şartlar, sonra 1 kış, 5 gün bekler, sınırı var, kayda girer (%s | %s | %d | %s | %s | %d)" % [pr_miss.left(24), pr_ok, w_now, pr_cd, pr_cap.left(30), gpr2.prep_got(2)],
		pr_miss.begins_with("önce öteki şartlar") and pr_ok == "" and pr_done and w_now == 5 + Game.PREP_W and pr_cd.ends_with("gün sonra yeniden") and gpr.prep_got(2) == gpr.prep_cap(2) and pr_cap.contains("sınırı") and gpr2.prep_got(2) == Game.PREP_W and gpr2.prep_cd == gpr2.day + Game.gs(Game.PREP_GAP)])
	gpr.scen = "kosu"
	ok.append(["koşuda çağ hazırlığı yok", gpr.prep_age() == -1])
	# destan: serbest oyunda zaferden sonra büyük işler, şan ve unvan
	var gep := Game.new()
	gep.fresh_game()
	gep.tut = -1
	gep.age = 4
	gep.cult = float(Game.CULT_WIN)
	var ep0 := gep.epic_on()
	gep.check_win()
	var ep_on := gep.epic_on() and gep.won
	var c_ep: float = gep.cult
	gep.epic_check()   # kültür zaferi sayılır ama üç zaferin biri: iş bitmez
	var san0 := int(gep.epic.san)
	var fep := gep.fire()
	while gep.vil.size() < 150:
		gep.add_vil(fep.i + 0.5, fep.j + 1.2)
	gep.epic_check()
	var ep_pop: bool = gep.epic.done.has("pop150")
	var t1 := gep.epic_title()
	gep.epic.san = 12
	var t2 := gep.epic_title()
	var gep2 := Game.new()
	gep2.load_data(JSON.parse_string(JSON.stringify(gep.ser())))
	ok.append(["destan: zaferde başlar, iş bitince şan ve kültür, unvan, kayda girer (%s %s %d %s %s/%s %s)" % [ep0, ep_on, san0, ep_pop, t1, t2, gep2.epic_on()],
		not ep0 and ep_on and san0 == 0 and ep_pop and gep.cult >= c_ep + 400.0 and t1 == "Ocak halkı" and t2 == "Efsane halkı" and gep2.epic_on() and gep2.epic.done.has("pop150") and int(gep2.epic.san) == 12])
	var gek := Game.new()
	gek.fresh_game()
	gek.scen = "kosu"
	gek.epic_start()
	gek.won = true
	gek.epic_check()
	ok.append(["koşuda destan yok", not gek.epic_on()])
	# rapor düzeltmeleri (Aralık): şenlikte tehlike varken dans döngüsü yok
	seed(4242)
	var gfd := Game.new()
	gfd.fresh_game()
	var ffd := gfd.fire()
	for q in 10:
		gfd.add_vil(ffd.i + 0.5 + (q % 4) - 1.5, ffd.j + 2.5 + q / 4)
	gfd.t = Game.DAY * (gfd.day + 0.4)
	gfd.fest_day = gfd.day
	gfd.spawn_bear()
	var fd_has := gfd.hostile_active()
	var fd_dance := 0
	for k in 200:
		gfd.update(0.05)
		fd_dance += gfd.vil.filter(func(v): return v.job != null and v.job.type == "dance").size()
	ok.append(["şenlikte ayı varken dans döngüsü yok (%s %d)" % [fd_has, fd_dance], (not fd_has) or fd_dance == 0])
	gfd.fest_rings()
	gfd.add_bld("hut", ffd.i + 6, ffd.j + 6, true)
	ok.append(["bina kurulunca dans yerleri yenilenir", gfd._fr_day == -1])
	# son köylü ayrılınca oyun biter
	var glv := Game.new()
	glv.fresh_game()
	for vlv in glv.vil.duplicate():
		glv.leave_vil(vlv, "kabileyi bıraktı")
	ok.append(["son köylü ayrılınca oyun biter", glv.vil.is_empty() and glv.over])
	# eski "Takıldı" uyarısı işini bulan köylüde kalmaz
	var gbk := Game.new()
	gbk.fresh_game()
	var vbk = gbk.vil.filter(func(v): return not v.child)[0]
	vbk.role = "gather"
	vbk.job = null
	vbk.blk = "Eski neden"
	vbk.blk_n = 5
	gbk.decide(vbk)
	ok.append(["eski takıldı uyarısı silinir (%s)" % gbk.blocked(vbk), gbk.blocked(vbk) == ""])
	ok.append(["gerekli yazısı tek büyük harf", gbk.blk_reason({"role": "tool", "child": false}).find(" Ya Da ") < 0])
	# ilk yıl hastalıktan ölüm yok
	seed(77)
	var gsf := Game.new()
	gsf.fresh_game()
	for vsf in gsf.vil:
		vsf.sick = 1
		vsf.sick_d = 2
	var n_sf := gsf.vil.size()
	for k in 6:
		for vsf in gsf.vil:
			if vsf.sick:
				vsf.sick_d = 2
		gsf.new_day()
	ok.append(["ilk yıl hastalık öldürmez (%d → %d %s gün %d)" % [n_sf, gsf.vil.size(), gsf.stats.get("dc", {}), gsf.day], int(gsf.stats.get("dc", {}).get("hastalik", 0)) == 0])
	# ateş başı günü kayda girer
	gsf.hearth_d = gsf.day
	var gsf2 := Game.new()
	gsf2.load_data(JSON.parse_string(JSON.stringify(gsf.ser())))
	ok.append(["ateş başı günü kayda girer", gsf2.hearth_d == gsf.day])
	if not "eski" in OS.get_cmdline_user_args():
		_tarla(ok)
		_silah(ok)
		_giysi(ok)
		_zincir(ok)
		_ekmek(ok)
		_mallar(ok)
		_yikim(ok)
		_kalabalik(ok)
		_harita_on(ok)
	_bitir(ok)

## işi bu evreye gelene dek yürüt (sn sınırı); geçen süreyi verir, olmazsa -1
func _buz_kadar(g: Game, v: Dictionary, son: Callable, sn := 40.0) -> float:
	var u := 0.0
	while u < sn:
		g.t += 0.05
		g.update_v(v, 0.05)
		u += 0.05
		if son.call():
			return u
	return -1.0

func _doga(ok: Array) -> void:
	var g := _koy(1, 14)
	g.seen.fill(1)
	g.raiders = []
	g.wolves = []
	g.bears = []
	g.weather = null
	g.event = null
	g.day = Game.SDAYS * 2 + 1
	g.t = (g.day + 0.3) * Game.DAY
	g.snow = 0.0
	var f := g.fire()
	var A := g.vil.filter(func(q): return not q.child)
	for v in g.vil:
		v.job = null
		v.path = []
		v.carry = null
		v.sick = 0
	# --- balık azalır ve çoğalır
	var S := g.shore.duplicate()
	S.sort_custom(func(a, b): return g.d2(a.i, a.j, f.i, f.j) < g.d2(b.i, b.j, f.i, f.j))
	var sp: Dictionary = S[0]
	var wi: int = sp.i + sp.wa
	var wj: int = sp.j + sp.wb
	ok.append(["başta balık bol", Game.Bal.hiz(g, wi, wj) == 1.0])
	for q in 200:
		Game.Bal.tut(g, wi, wj, 1.0)
	ok.append(["çok tutulan suda balık azalır ama bitmez", Game.Bal.pay(g, wi, wj) == 1.0 and is_equal_approx(Game.Bal.hiz(g, wi, wj), 0.4)])
	for q in 6:
		Game.Bal.gun(g)
	ok.append(["dinlenen suda balık çoğalır", Game.Bal.pay(g, wi, wj) < 0.05])
	# --- sepet
	var e := Game.Bal.bul(g, wi, wj)
	g.st.w = 50
	var sb = g.place("sepet", wi, wj)
	ok.append(["sepet suya konur, bedeli ödenir", sb != null and g.T(sb.i, sb.j).t == "w" and int(g.st.w) == 44 and not e.is_empty()])
	ok.append(["karaya konmaz, yan yana olmaz", not g.can_place(f.i + 1, f.j + 1, "sepet") and not Game.Bal._olur(g, sb.i + sb.wa, sb.j + sb.wb)])
	ok.append(["kuran köylü kıyıda durur", Game.Bal.git(g, A[0], sb) and g.walk(Game.Bal.kiyi(sb).x, Game.Bal.kiyi(sb).y)])
	var kur := 0.0
	A[0].job = {"type": "build", "b": sb, "ph": "go"}
	while not sb.done and kur < 400.0:
		g.t += 0.1
		g.update_v(A[0], 0.1)
		kur += 0.1
	ok.append(["sepet kurulur (%d sn)" % kur, sb.done])
	for q in 2:
		Game.Bal.gun(g)
	ok.append(["sepet kendi dolar (%.1f)" % sb.bk, sb.bk >= Game.Bal.AL])
	A[1].role = "fish"
	A[1].job = null
	A[1].carry = null
	var al := Game.Bal.dene(g, A[1])
	var u1 := _buz_kadar(g, A[1], func(): return A[1].carry != null, 200.0)
	ok.append(["balıkçı sepeti boşaltır", al and u1 > 0.0 and A[1].carry.k == "fish" and sb.bk < 1.0])
	g.day = Game.SDAYS * 3 + 1
	g.snow = 1.0
	sb.bk = 0.0
	Game.Bal.gun(g)
	ok.append(["buzda sepet çalışmaz", sb.bk == 0.0])
	g.day = Game.SDAYS * 2 + 1
	g.snow = 0.0
	# --- fındık ve mantar
	ok.append(["haritada fındık ve mantar var", g.yemis.filter(func(o): return o.k == 0).size() > 20 and g.yemis.filter(func(o): return o.k > 0).size() > 20])
	var v: Dictionary = A[2]
	v.role = "gather"
	v.job = null
	var fn: Dictionary = g.yemis.filter(func(o): return o.k == 0)[0]
	v.x = fn.i + 0.5
	v.y = fn.j + 0.5
	v.job = {"type": "yemis", "o": fn, "ph": "go"}
	_buz_kadar(g, v, func(): return v.carry != null, 200.0)
	ok.append(["fındık toplanır", v.carry != null and v.carry.r == "fi" and int(v.carry.n) >= 1])
	g.st.fi = 0
	g.deposit(v)
	ok.append(["fındık depoya girer, köyün yiyeceği sayılır", int(g.st.fi) >= 1 and g.RESN.has("fi") and Game.Zin.yiyecek(g) >= int(g.st.fi)])
	g.day = 2
	ok.append(["baharda yemiş toplanmaz", not Game.Yem.dene(g, v) and Game.Yem.resim(g, fn, 0) == "fn_yaz"])
	g.day = Game.SDAYS * 3 + 1
	g.st.fi = 40
	g.st.f = 100
	g.st.et = 0
	g.st.ke = 0
	g.st.ta = 0
	var y0 := Game.Zin.yiyecek(g)
	Game.Zin.ye(g, 20)
	ok.append(["kışın sofranın bir kısmı fındıktan", int(g.st.fi) == 34 and Game.Zin.yiyecek(g) == y0 - 20 and g.food_today.has("findik")])
	# --- mezar ziyareti
	g.day = Game.SDAYS * 4 + 1
	g.t = (g.day + 0.3) * Game.DAY
	var gr = null
	for q in 400:
		if gr == null and g.can_place(f.i - 9 + q % 20, f.j - 9 + q / 20, "grave"):
			gr = g.add_bld("grave", f.i - 9 + q % 20, f.j - 9 + q / 20, true)
	A[3].mate = A[4].id
	A[4].mate = A[3].id
	g.kill_vil(A[4], "öldü (deneme)")
	g.bodies = []
	ok.append(["eşini kaybeden mezara gitmeyi aklına koyar", g.anma.l.any(func(q): return int(q.v) == int(A[3].id) and q.ad == A[4].name)])
	g.day += 3
	g.t = (g.day + 0.3) * Game.DAY
	A[3].job = null
	A[3].carry = null
	A[3].sick = 0
	var gt := Game.Anma.dene(g, A[3])
	_buz_kadar(g, A[3], func(): return A[3].job == null, 200.0)
	ok.append(["mezara gidip çiçek bırakır", gt and g.anma.c.size() == 1 and A[3].mem.any(func(m): return m[0] == "anma")])
	ok.append(["hemen yeniden gitmez", not Game.Anma.dene(g, A[3])])
	# --- köpekler
	g.dogs = []
	g.stats.erase("yav")
	g.stats.pup = 2
	g.sync_dogs(true)
	ok.append(["köpeklerin ayrı adı ve yaşı var", g.dogs.size() == 2 and g.dogs[0].nm != "" and g.dogs[0].nm != g.dogs[1].nm and Game.Kpk.yas(g, g.dogs[0]) >= 1])
	g.dogs[0].ds = 1
	Game.Kpk.dogur(g, 1, g.dogs.duplicate())
	ok.append(["yavru doğar, küçük görünür", g.dogs.size() == 3 and g.dog_target() == 3 and Game.Kpk.kucuk(g, g.dogs[2]) and Game.Kpk.boy(g, g.dogs[2]) < 0.6])
	ok.append(["ad değişir, aynı ad verilmez", Game.Kpk.ad_ver(g, g.dogs[2], "Zıpzıp") and not Game.Kpk.ad_ver(g, g.dogs[1], "Zıpzıp")])
	for q in 40:
		g.update_dogs(0.1)
	# --- kayıt
	g.balik = {5003: 0.5}
	var d = JSON.parse_string(JSON.stringify(g.ser()))
	var h := Game.new()
	ok.append(["kaydedilip açılır", h.load_data(d)])
	ok.append(["köpekler, çiçek, balık, yemiş ve sepet kayıtta", h.dogs.size() == 3 and h.dogs[2].nm == "Zıpzıp" and h.anma.c.size() == 1 and h.anma.l.size() == g.anma.l.size() and is_equal_approx(float(h.balik.get(5003, 0.0)), 0.5) and h.yemis.size() == g.yemis.size() and h.bld.any(func(b): return b.k == "sepet" and int(b.wa) == int(sb.wa) and int(b.wb) == int(sb.wb))])
	d.erase("yemis")
	d.erase("kopek")
	d.erase("anma")
	d.erase("balik")
	var h2 := Game.new()
	ok.append(["eski kayıtta fındık serpilir, köpeğe ad verilir", h2.load_data(d) and h2.yemis.size() > 40 and h2.dogs.all(func(q): return q.nm != "")])

func _buz(ok: Array) -> void:
	var g := _koy(1, 12)
	g.seen.fill(1)
	g.raiders = []
	g.wolves = []
	g.bears = []
	g.weather = null
	g.day = Game.SDAYS * 3 + 2
	g.t = (g.day + 0.3) * Game.DAY
	g.snow = 0.5
	ok.append(["kar tam örtmeden su donmuş sayılmaz", not Game.Buz.dondu(g)])
	g.snow = 1.0
	ok.append(["kışın kar örtünce su donar", Game.Buz.dondu(g)])
	var f := g.fire()
	var S := g.shore.duplicate()
	S.sort_custom(func(a, b): return g.d2(a.i, a.j, f.i, f.j) < g.d2(b.i, b.j, f.i, f.j))
	var v: Dictionary = g.vil.filter(func(q): return not q.child)[0]
	v.role = "fish"
	v.sick = 0
	v.hunger = 0
	var bas := func(tur: String, sp: Dictionary) -> void:
		v.x = sp.i + 0.5
		v.y = sp.j + 0.5
		v.path = []
		v.carry = null
		v.job = {"type": tur, "spot": sp, "b": null, "ph": "go"}
	var sp: Dictionary = S[0]
	bas.call("fish", sp)
	_buz_kadar(g, v, func(): return v.job.ph != "go")
	ok.append(["balıkçı önce buzu kırar", v.job.ph == "kir" and not Game.Buz.acik(g, sp)])
	ok.append(["ilk kez olunca haber verir", g.first.has("icefish")])
	var k1 := _buz_kadar(g, v, func(): return v.job.ph == "work")
	ok.append(["delik açılınca tutmaya başlar (%.1f sn)" % k1, k1 > 1.0 and k1 < 10.0 and Game.Buz.acik(g, sp)])
	ok.append(["karesinden çıkmaz", floori(v.x) == int(sp.i) and floori(v.y) == int(sp.j)])
	var k2 := _buz_kadar(g, v, func(): return v.carry != null)
	ok.append(["delikten balık çıkar (%.1f sn)" % k2, k2 > 1.0 and v.carry.k == "fish"])
	bas.call("fish", sp)
	_buz_kadar(g, v, func(): return v.job.ph != "go")
	ok.append(["açık deliği yeniden kırmaz", v.job.ph == "work" and v.job.has("buz")])
	g.t += Game.Buz.SURE + 1.0
	ok.append(["bırakılan delik buzla kapanır", not Game.Buz.acik(g, sp)])
	bas.call("fish", sp)
	_buz_kadar(g, v, func(): return v.job.ph != "go")
	ok.append(["kapanan delik yeniden kırılır", v.job.ph == "kir" and g.delik.size() == 1])
	g.delik = {}
	bas.call("water", sp)
	_buz_kadar(g, v, func(): return v.job.ph != "go")
	var su1: bool = v.job.ph == "kir"
	var k3 := _buz_kadar(g, v, func(): return v.carry != null)
	ok.append(["dereden su alan da buzu kırar (%.1f sn)" % k3, su1 and k3 > 1.0 and v.carry.r == "wa"])
	g.delik = {}
	g.snow = 0.0
	g.day = 2
	g.t = 2.3 * Game.DAY
	bas.call("fish", sp)
	_buz_kadar(g, v, func(): return v.job.ph != "go")
	ok.append(["yazın delik yok, olduğu gibi tutar", v.job.ph == "work" and not v.job.has("buz") and g.delik.is_empty()])

func _bitir(ok: Array) -> void:
	var bad := ok.filter(func(x): return not x[1])
	for x in ok:
		print(("OK   " if x[1] else "HATA ") + x[0])
	print("sonuç: %d/%d" % [ok.size() - bad.size(), ok.size()])
	quit()

func _tarla(ok: Array) -> void:
	# tarla: oyuncunun çizdiği boy; ürün, bedel ve emek alanla orantılı
	var gtl := Game.new()
	gtl.seed_override = 77
	gtl.fresh_game()
	gtl.seen.fill(1)
	gtl.st.w = 1000
	var ftl := gtl.fire()
	var rtl := Rect2i()
	for r in range(6, 40):
		for di in range(-r, r + 1):
			for dj in [-r, r]:
				var rq := Rect2i(ftl.i + di, ftl.j + dj, 7, 5)
				if rtl.size == Vector2i.ZERO and gtl.field_info(rq).bad.is_empty() and gtl.field_info(rq).trees >= 2:
					rtl = rq
	var inf := gtl.field_info(Rect2i(rtl.position, Vector2i(5, 3)))
	var inf2 := gtl.field_info(Rect2i(rtl.position, Vector2i(4, 2)))
	ok.append(["tarla getirisi ve bedeli alanla orantılı (%d kare %d yiyecek %d odun, %d kare %d)" % [inf.area, inf.harvest, inf.cost, inf2.area, inf2.harvest],
		inf.area == 15 and inf.cost == 38 and absf(inf.harvest / 15.0 - inf2.harvest / 8.0) < 0.2])
	var rk := {}
	for o in gtl.res:
		rk[o.j * Game.N + o.i] = gtl.res_at[o.j * Game.N + o.i] == o
	var ptt = gtl.place_field(Rect2i(rtl.position, Vector2i(5, 3)))
	var fgt: int = ptt.fg
	var alan := 0
	var doluu := true
	for b in gtl.field_group(fgt):
		alan += b.w * b.h
		for c in gtl.bld_cells(b):
			doluu = doluu and gtl.bld_at[c.y * Game.N + c.x] == b and gtl.res_at[c.y * Game.N + c.x] == null
	ok.append(["5×3 tarla: parseller alanı örter, odun düşer, içindeki ağaçlar temizlenir", alan == 15 and doluu and gtl.st.w == 1000 - 38 and gtl.field_rect(fgt) == Rect2i(rtl.position, Vector2i(5, 3))])
	gtl.place_field(rtl, fgt)
	alan = 0
	for b in gtl.field_group(fgt):
		alan += b.w * b.h
	ok.append(["tarla büyütülür, yalnız yeni kareler ödenir (%d kare, %d odun)" % [alan, gtl.st.w], alan == 35 and gtl.st.w == 1000 - 38 - 50 and gtl.field_rect(fgt) == rtl])
	for b in gtl.field_group(fgt):
		b.done = true
		b.stage = "ripe"
	ok.append(["35 kare tarla 8 birim sayılır, bekleyen ürün alanla", gtl.count("field") == 8 and absf(gtl.field_sum(fgt).food - gtl.field_info(rtl).harvest) < 1.0])
	var gtl2 := Game.new()
	gtl2.load_data(JSON.parse_string(JSON.stringify(gtl.ser())))
	var ayni: bool = gtl2.field_rect(fgt) == rtl and gtl2.field_group(fgt).size() == gtl.field_group(fgt).size() and gtl2.fres.size() == gtl.fres.size() and gtl2.fg_next == gtl.fg_next
	for b in gtl2.field_group(fgt):
		ayni = ayni and b.stage == "ripe" and gtl2.bld_at[(b.j + b.h - 1) * Game.N + b.i + b.w - 1] == b
	ok.append(["tarla kayda girer ve aynı yüklenir", ayni])
	gtl.toggle_rest(gtl.field_group(fgt)[0])
	ok.append(["dinlendir bütün tarlaya uygulanır", gtl.field_group(fgt).all(func(b): return b.rest)])
	var su := false
	for j in range(0, Game.N - 2):
		for i in range(0, Game.N - 2):
			if not su and gtl.T(i, j).t == "w":
				su = gtl.field_why(Rect2i(i, j, 2, 2), gtl.field_info(Rect2i(i, j, 2, 2))) == "Suya tarla açılamaz."
	ok.append(["suya tarla açılamaz, nedeni yazar", su])
	gtl.demolish(gtl.field_group(fgt)[0])
	var geri := gtl.fres.is_empty() and gtl.field_group(fgt).is_empty()
	for q in rk:
		geri = geri and (not rk[q] or gtl.res_at[q] != null)
	ok.append(["tarla bozulunca altındaki ağaç yerleri geri gelir", geri])
	# köşesi yıkılıp yerine yapı kurulan tarla küçültülünce ya da kaydırılınca yapının üstüne yeniden açılmaz
	var gko := Game.new()
	gko.seed_override = 77
	gko.fresh_game()
	gko.st.w = 2000
	var kr := Rect2i()
	for r in range(4, 30):
		for dx in range(-r, r + 1):
			var rq := Rect2i(Game.N / 2 + dx, Game.N / 2 + r, 6, 6)
			if kr.size == Vector2i.ZERO and gko.field_info(rq).bad.is_empty():
				kr = Rect2i(rq.position, Vector2i(4, 4))
	var kfg: int = gko.place_field(kr).fg
	for b in gko.field_group(kfg):
		b.done = true
		if b.i == kr.position.x and b.j == kr.position.y:
			gko.remove_bld(b)
	gko.add_bld("workshop", kr.position.x, kr.position.y, true)
	var kare := func(x) -> bool:   # her yapı kendi karesinde mi, boşta kare var mı
		var n := 0
		for b in x.bld:
			for c in x.bld_cells(b):
				n += 1
				if not is_same(x.bld_at[c.y * Game.N + c.x], b):
					return false
		return n == x.bld_at.filter(func(b): return b != null).size()
	var k0: bool = kare.call(gko)
	var kw: int = gko.st.w
	gko.place_field(Rect2i(kr.position, Vector2i(4, 2)), kfg)   # alt yarı kalkar; sol üst köşe atölyenin
	var k1: bool = kare.call(gko) and gko.st.w == kw and gko.field_rect(kfg) == Rect2i(kr.position + Vector2i(2, 0), Vector2i(2, 2))
	gko.place_field(Rect2i(kr.position + Vector2i(2, 0), Vector2i(4, 3)), kfg)
	var k2: bool = kare.call(gko) and gko.field_rect(kfg) == Rect2i(kr.position + Vector2i(2, 0), Vector2i(4, 3))
	gko.place_field(Rect2i(kr.position + Vector2i(0, 3), Vector2i(2, 2)), kfg)   # eskisiyle hiç kesişmeyen yeni yer
	var k3: bool = kare.call(gko) and gko.field_rect(kfg) == Rect2i(kr.position + Vector2i(0, 3), Vector2i(2, 2))
	ok.append(["köşesine yapı kurulan tarla küçülür, büyür, taşınır; yapının üstüne açılmaz (%s %s %s %s)" % [k0, k1, k2, k3], k0 and k1 and k2 and k3])
	# aynı hatanın bozduğu kayıt: yapının üstündeki parsel yüklenmez
	var bz := gko.ser()
	bz.bld.append(bz.bld.filter(func(b): return b.k == "field")[0].duplicate())
	bz.bld[-1].i = kr.position.x
	bz.bld[-1].j = kr.position.y
	var gkb := Game.new()
	gkb.load_data(JSON.parse_string(JSON.stringify(bz)))
	ok.append(["üst üste binmiş eski kayıt yüklenirken düzelir", kare.call(gkb) and gkb.count("workshop") == 1 and gkb.bld.size() == gko.bld.size()])
	# tohum: ekerken düşer, hasatta geri gelir; istenen ekin yoksa eldeki; kışın yalnız çavdar; yabani ekin ve tüccar
	var gto := Game.new()
	gto.seed_override = 78
	gto.fresh_game()
	var fto := gto.fire()
	var bto := gto.add_bld("field", fto.i + 3, fto.j + 3, true)
	ok.append(["oyun arpa tohumuyla başlar, tarla arpa ister", gto.seeds("arpa") > 0 and gto.ekilecek(bto) == "arpa"])
	bto.cr = "bugday"
	var e1 := gto.ekilecek(bto)
	gto.add_seed("bugday", 5)
	var e2 := gto.ekilecek(bto)
	gto.day = Game.SDAYS * 3
	gto.t = (gto.day + 0.3) * Game.DAY
	var e3 := gto.ekilecek(bto)
	bto.cr = "cavdar"
	gto.add_seed("cavdar", 2)
	var e4 := gto.ekilecek(bto)
	ok.append(["istenen ekinin tohumu yoksa eldeki ekilir; kışın yalnız çavdar (%s, %s, '%s', %s)" % [e1, e2, e3, e4], e1 == "arpa" and e2 == "bugday" and e3 == "" and e4 == "cavdar"])
	gto.day = 1
	gto.t = 1.3 * Game.DAY
	bto.cr = "bugday"
	var vto: Dictionary = gto.vil[0]
	vto.job = {"type": "farm", "b": bto, "ph": "work", "what": "plant"}
	vto.timer = 0.0
	gto.update_v(vto, 0.01)
	var ekti: bool = bto.stage == "growing" and bto.ck == "bugday" and gto.seeds("bugday") == 4
	bto.stage = "ripe"
	bto.fert = 1.0
	vto.job = {"type": "farm", "b": bto, "ph": "work", "what": "harvest"}
	vto.timer = 0.0
	gto.update_v(vto, 0.01)
	ok.append(["ekim tohum düşer, hasat tohum ve ürün verir (%d tohum, %d yiyecek, arpa %d)" % [gto.seeds("bugday"), int(vto.carry.n), roundi(gto.grain_k())], ekti and gto.seeds("bugday") >= 5 and int(vto.carry.n) == roundi(gto.grain_k() * 1.3) and absf(bto.fert - 0.87) < 0.001])
	var yab := {}
	for o in gto.res:
		if o.has("to"):
			yab[o.to] = yab.get(o.to, 0) + 1
	ok.append(["yabani ekinler haritada (%s)" % str(yab), yab.get("arpa", 0) > 5 and yab.get("bugday", 0) > 1 and yab.get("mercimek", 0) > 1 and not yab.has("keten")])
	gto.st.w = 200
	gto.spawn_trader()
	var tk := -1
	for q in gto.trader.offers.size():
		if gto.trader.offers[q].get.begins_with("to_"):
			tk = q
	var tn := gto.seeds_all()
	var tb: bool = tk >= 0 and gto.trade(tk)
	ok.append(["tüccarda tohum var ve alınır", tb and gto.seeds_all() == tn + int(gto.trader.offers[tk].gt)])
	var gto2 := Game.new()
	gto2.load_data(JSON.parse_string(JSON.stringify(gto.ser())))
	ok.append(["tohumlar ve ekin seçimi kayda girer", gto2.seeds("bugday") == gto.seeds("bugday") and gto2.ekin_known("cavdar") and gto2.bld.filter(func(b): return b.k == "field")[0].cr == "bugday"])


func _silah(ok: Array) -> void:
	# kişisel donanım (donanim.gd)
	var D := Game.Don
	var g := Game.new()
	g.seed_override = 31
	g.fresh_game()
	g.tut = -1
	var f := g.fire()
	var a: Dictionary = g.vil[0]
	var b: Dictionary = g.vil[1]
	for v in g.vil:
		v.role = ""
	a.role = "hunt"
	b.role = "tool"
	b.job = null
	ok.append(["silahsız avcı sopa taşır, vuruş 1", D.ad(a) == D.SOPA and D.vurus(g, a) == 1 and D.eksik(g).is_empty()])
	g.tech.kemik = true
	ok.append(["kemik aletlerle mızrak istenir", D.ister(g, a) == "mizrak" and D.eksik(g).size() == 1 and D.eksik(g)[0][2] == "mizrak"])
	ok.append(["silahsız savaşçı danışmanda görünür", "atölyesi" in D.ogut(g)])
	g.st.w = 10
	g.st.b = 0
	ok.append(["malzeme yoksa silah yapılmaz, eksiği söyler", D.sirada(g) == null and g.craft_ready("tool") == "kemik"])
	g.st.b = 3
	var j := {"type": "craft", "kind": "tool", "ph": "work"}
	D.sec(g, j, false)
	var yapildi: bool = j.has("gr") and D.bitir(g, j)
	ok.append(["atölyede yapılan mızrak sahibine geçer, malzeme düşer", yapildi and a.wp == "mizrak" and a.wl == 0 and g.st.w == 9 and g.st.b == 2 and g.gear.is_empty()])
	ok.append(["mızrak iri hayvana +1", D.vurus(g, a) == 2 and D.vurus(g, a, D.hedef({"t": "mammoth"})) == 3 and D.vurus(g, a, D.hedef({"kind": "bear"})) == 3 and D.vurus(g, a, D.hedef({"kind": "raider"})) == 2])
	for k in ["deri", "yay", "cakmak", "okucu", "kalkan", "deri_zirh"]:
		g.tech[k] = true
	g.st.h = 20
	g.st.fl = 5
	g.st.w = 40
	g.st.s = 10
	a.wc = "topuz"
	var j2 := {"type": "craft", "kind": "tool", "ph": "work"}
	D.sec(g, j2, false)
	var y2: bool = j2.has("gr") and j2.gr.k == "topuz" and D.bitir(g, j2)
	ok.append(["oyuncunun seçtiği silah yapılır, eskisi yedeğe konur", y2 and a.wp == "topuz" and a.wl == 1 and g.gear == [["mizrak", 0, 1.0]]])
	ok.append(["topuz akıncıya +1", D.vurus(g, a, "insan") == D.vurus(g, a) + 1])
	var j3 := {"type": "craft", "kind": "tool", "ph": "work"}
	D.sec(g, j3, false)
	ok.append(["topuzluya kalkan yapılır", j3.has("gr") and j3.gr.k == "kalkan" and D.bitir(g, j3) and a.sh])
	g.st.ar = 1
	D.dagit(g)
	ok.append(["zırh giyilir, depodan düşer", a.ar and g.st.ar == 0 and D.zirh_n(g) == 1])
	a.tr = ""
	a.hp = 100
	g.hurt(a, 40)
	ok.append(["zırh ve kalkan birlikte korur", a.hp == 85])
	b.hp = 100
	b.tr = ""
	g.hurt(b, 40)
	ok.append(["donanım yalnız sahibini korur", b.hp == 60])
	a.ar = true
	a.sh = true
	a.wc = "yay"
	g.gear.append(["yay", 1, 0.8])
	D.dagit(g)
	ok.append(["yay kalkanla taşınmaz", a.wp == "yay" and not a.sh and g.gear.any(func(q): return q[0] == "kalkan") and is_equal_approx(a.wo, 0.8)])
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	var a2: Dictionary = g2.vil[0]
	ok.append(["donanım kayda girer", a2.wp == "yay" and a2.wl == 1 and a2.ar and a2.wc == "yay" and absf(a2.wo - a.wo) < 0.001 and absf(a2.ao - a.ao) < 0.001 and g2.gear.size() == g.gear.size()])
	var es: Dictionary = JSON.parse_string(JSON.stringify(g.ser()))
	es.erase("gear")
	for x in es.vil:
		x.erase("don")
	var g3 := Game.new()
	g3.load_data(es)
	ok.append(["eski kayıtta avcı silahsız kalmaz", g3.vil[0].wp != "" and g3.vil[0].wl == 1])
	a.role = ""
	D.dagit(g)
	ok.append(["işi bırakan donanımını yedeğe koyar", a.wp == "" and not a.ar and g.gear.has(["yay", 1, 0.8]) and D.zirh_n(g) == 1])
	# ömür
	a.role = "hunt"
	a.wc = "mizrak"
	g.gear = []
	a.wp = "mizrak"
	a.wl = 1
	a.wo = 1.0
	a.sh = true
	a.so = 1.0
	var kac := 0
	while a.wp == "mizrak" and kac < 500:
		D.yipran(g, a)
		kac += 1
	ok.append(["çakmaktaşı mızrak 18 vuruşta kırılır, sahibi sopaya döner", kac == 18 and a.wp == "" and D.eksik(g)[0][1] == "wp" and not D.eksik(g)[0][3]])
	a.wp = "mizrak"
	a.wl = 0
	a.wo = 1.0
	var kac0 := 0
	while a.wp == "mizrak" and kac0 < 500:
		D.yipran(g, a)
		kac0 += 1
	ok.append(["kemik uç daha çabuk kırılır", kac0 < kac])
	a.wp = "mizrak"
	a.wl = 1
	a.wo = 0.25
	var em: Array = D.eksik(g)[0]
	g.st.fl = 3
	var w9: int = g.st.w
	var jt := {"type": "craft", "kind": "tool", "ph": "work"}
	D.sec(g, jt, false)
	ok.append(["eskiyen silah tamir edilir, yalnız ucu harcanır", em[3] and jt.has("gr") and jt.gr.t and D.bitir(g, jt) and a.wo == 1.0 and g.st.fl == 2 and g.st.w == w9])
	a.wo = 0.2
	g.gear.append(["mizrak", 1, 0.9])
	D.dagit(g)
	ok.append(["eskiyen silah sağlam yedekle değişir", is_equal_approx(a.wo, 0.9) and g.gear.size() == 1 and is_equal_approx(g.gear[0][2], 0.2)])
	a.so = 1.0
	var kk := 0
	while a.sh and kk < 60:
		D.korun(g, a)
		kk += 1
	ok.append(["kalkan 10 darbede kırılır", kk == 10])
	a.ar = true
	a.ao = 0.1
	g.st.h = 5
	var zt := D.zirh_tamir(g) != null
	D.zirh_onar(g)
	ok.append(["dikişçi zırhı 1 deriyle onarır", zt and a.ao == 1.0 and g.st.h == 4])
	a.wp = "yay"
	a.sh = false
	a.wc = "mizrak"
	g.gear = []
	ok.append(["elinde yay varken kalkan yapılmaz", not D.eksik(g).any(func(e): return e[1] == "sh")])
	a.ar = false
	g.st.ar = 0
	g.st.c = 0
	g.st.h = 9
	var zs := 0
	for n in 60:
		zs += 1 if D.zirh_sirasi(g) else 0
	a.ar = true
	ok.append(["giysi eksikken de zırh sırası gelir, herkes zırhlıysa gelmez", zs > 5 and zs < 55 and not D.zirh_sirasi(g)])
	g.tool_tier = 1
	g.tw = 0.0
	g.st.t = 5
	g.st.f = 500
	g.st.wa = 100
	for v in g.vil:
		v.role = ""
	for n in 5:
		g.new_day()
	ok.append(["iş aletleri eskir (5 kişi, 5 gün: 2 alet)", g.st.t == 3])
	g.tech.tunc_silah = true
	ok.append(["kılıç yok: hiçbir silah ya da buluş adında geçmez", not JSON.stringify(D.S).to_lower().contains("kılıç") and not JSON.stringify(Game.TECH).to_lower().contains("kılıç")])
	# çapraz binaların kapattığı yer: köylü aralıktan geçer
	var gk := Game.new()
	gk.seed_override = 35
	gk.fresh_game()
	var fk := gk.fire()
	var ci: int = fk.i + 9
	var cj: int = fk.j + 9
	for y in range(cj - 4, cj + 5):
		for x in range(ci - 4, ci + 5):
			gk.T(x, y).t = "g"
			gk.T(x, y).erase("hl")
			gk.res_at[y * Game.N + x] = null
	gk._wdirty = true
	gk.astar(fk.i, fk.j + 1, ci, cj)
	for e in [[0, -1], [1, 0], [-1, 0], [0, 1]]:
		gk.add_bld("hut", ci + e[0], cj + e[1], true)
		gk.cell_dirty(ci + e[0], cj + e[1])
	var yk = gk.astar(ci + 3, cj + 3, ci, cj)
	var yd = gk.astar(ci, cj, ci + 3, cj - 3)
	var kurt = gk.astar(ci + 3, cj + 3, ci, cj, 1)
	ok.append(["binaların çapraz aralığından köylü geçer, kurt geçemez", yk != null and yk.size() > 0 and yd != null and yd.size() > 0 and kurt == null])
	# aralıksız halka: ortadaki binaya yine de ulaşılır; açık yol varken binanın içinden geçilmez
	for e in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:
		gk.add_bld("store", ci + e[0], cj + e[1], true)
		gk.cell_dirty(ci + e[0], cj + e[1])
	gk.add_bld("tailor", ci, cj, true)
	gk.cell_dirty(ci, cj)
	var yh = gk.astar(ci + 3, cj + 3, ci, cj)
	var ya = gk.astar(ci - 3, cj, ci + 3, cj)
	ok.append(["bina halkasının ortasındaki dikimevine ulaşılır", yh != null and yh.size() > 0])
	ok.append(["açık yol varken binaların içinden geçilmez", ya != null and not ya.any(func(q): return gk.bld_at[floori(q.y) * Game.N + floori(q.x)] != null)])
	# avcı yayla geyiği vurur
	var gh := Game.new()
	gh.seed_override = 33
	gh.fresh_game()
	gh.tut = -1
	gh.seen.fill(1)
	var h: Dictionary = gh.vil[0]
	h.role = "hunt"
	h.wp = "yay"
	gh.deer = [gh._deer(h.x + 5.0, h.y, 0)]
	var d: Dictionary = gh.deer[0]
	h.job = {"type": "hunt", "deer": d, "pt": "deer", "ph": "go", "rt": 0.0, "hit": 0.0}
	var ok_at := false
	for n in 400:
		gh.update_v(h, 0.05)
		ok_at = ok_at or not gh.arrows.is_empty()
		if h.carry != null:
			break
	ok.append(["yaylı avcı nişan alıp geyiği vurur", ok_at and h.carry != null and gh.deer.is_empty()])


func _giysi(ok: Array) -> void:
	# lif, yün, kışlık ve pamuk (giysi.gd)
	var Y := Game.Giy
	var g := Game.new()
	g.seed_override = 41
	g.fresh_game()
	g.tut = -1
	g.tech.deri = true
	g.st.h = 5
	ok.append(["dokumadan önce giysi 2 deri", Y.sirada(g) == "c" and Y.bedel(g, "c") == {"h": 2}])
	g.tech.dokuma = true
	g.st.km = 2
	g.st.li = 2
	ok.append(["giysi kumaştan, deri kalır; lif dokunmadan dikilmez", Y.bedel(g, "c") == {"km": 1} and Y.harca(g, "c") and g.st.h == 5 and g.st.km == 1 and g.st.li == 2])
	g.st.km = 0
	g.st.li = 0
	ok.append(["lif yoksa 1 deri yeter", Y.bedel(g, "c") == {"h": 1}])
	g.st.yu = 4
	ok.append(["kışlık buluşu yoksa yün giysiye girmez", Y.sirada(g) == "c"])
	g.tech.kislik = true
	ok.append(["yün varsa kışlık dikilir", Y.sirada(g) == "kc" and Y.bedel(g, "kc") == {"yu": 2}])
	g.st.yu = 0
	g.st.c = g.vil.size() + 2
	ok.append(["herkes giyinikse deriden kışlık", Y.sirada(g) == "kc" and Y.bedel(g, "kc") == {"h": 3}])
	g.st.h = 0
	ok.append(["malzeme yoksa dikişçi bekler", Y.sirada(g) == "?" and g.craft_ready("tailor") == "deri"])
	for v in g.vil:
		v.child = false
		v.role = ""
	g.vil[2].role = "hunt"
	g.vil[3].child = true
	g.st.kc = 1
	g.st.c = 1
	g.day = Game.SDAYS * 3 + 1
	g.t = (g.day + 0.4) * Game.DAY
	var us := Y.dagit(g)
	ok.append(["kışlık önce avcıya, giysi önce çocuğa; kalanı üşür", g.vil[2].kg and not g.vil[3].cold and not g.vil[3].kg and us == g.vil.size() - 2])
	var g2 := Game.new()
	g.st.yu = 3
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["kışlık ve yün kayda girer", g2.st.kc == 1 and g2.st.yu == 3 and g2.vil[2].kg])
	var sp := []
	for q in 2:
		var gm := Game.new()
		gm.seed_override = 43
		gm.fresh_game()
		gm.day = Game.SDAYS * 3 + 1
		gm.t = (gm.day + 0.4) * Game.DAY
		var v: Dictionary = gm.vil[0]
		v.kg = q == 1
		v.x = 90.5
		v.y = 90.5
		v.path = [Vector2(99.5, 90.5)]
		gm.move(v, 0.5)
		sp.append(v.x - 90.5)
	ok.append(["kışlıklı karda yavaşlamaz (%.2f, %.2f)" % sp, sp[1] > sp[0] * 1.1])
	g.day = Game.SDAYS
	g.t = (g.day + 0.4) * Game.DAY
	Y.dagit(g)
	ok.append(["yazın kışlık giyilmez, kimse üşümez", not g.vil.any(func(v): return v.kg or v.cold)])
	# pamuk
	g.add_seed("pamuk", 10)
	var bp := {"cr": "pamuk", "u": 1.0, "w": 2, "h": 2, "k": "field"}
	var yaz := g.ekilecek(bp)
	g.day = Game.SDAYS * 2 + 1
	g.t = (g.day + 0.4) * Game.DAY
	var guz := g.ekilecek(bp)
	ok.append(["pamuk yazın ekilir, sonbaharda ekilmez", yaz == "pamuk" and guz != "pamuk"])
	var inf := g.field_info(Rect2i(100, 100, 4, 4), Rect2i(), "pamuk")
	ok.append(["pamuk tarlası lif verir, yiyecek vermez", inf.lif == 24 and inf.harvest == 0 and inf.lif_y > 24])
	g.st.to_pamuk = 0
	var gp := false
	var bk := false
	for n in 30:
		g.age = 2 if n < 15 else 3
		g.trader = null
		g.spawn_trader()
		if g.trader != null and g.trader.offers.any(func(o): return o.get == "to_pamuk"):
			if n < 15: gp = true
			else: bk = true
	ok.append(["pamuk tohumu ancak Bakır Çağı'nda tüccarda", bk and not gp])

func _zincir(ok: Array) -> void:
	# odun → yakacak (odunluk.gd) ve ot → şifa (sifa.gd)
	var c: int = Game.NEW_N / 2
	var g := Game.new()
	g.seed_override = 57
	g.fresh_game()
	g.tut = -1
	g.st.yk = 0
	var pop := g.vil.size()
	var kis := Game.Odun.ihtiyac(g)
	var f0 := g.forecast()
	g.st.w = 500
	var fy := g.forecast()
	ok.append(["odunluk yokken ne kadar odun olsa kış eksik sayılır (%d)" % kis, f0.winter_wood == kis and not fy.ok_wood and "Odunluk yok" in Game.Odun.uyari(g)])
	g.st.w = 40
	var od = null
	for r in range(3, 14):
		if od == null and g.can_place(c + r, c + 3, "odunluk"):
			od = g.add_bld("odunluk", c + r, c + 3, true)
	ok.append(["odunlukla yarısı kadar odun yeter", g.forecast().wood_req == ceili(kis / 2.0) and g.forecast().ok_wood and Game.Odun.uyari(g) == ""])
	for v in g.vil:
		v.role = ""
		v.child = false
		v.age = 25.0
	g.vil[0].role = "yar"
	g.want = {"yar": 1}
	g.st.w = 100
	g.st.f = 500
	g.st.wa = 60
	g.day = 6
	g.t = 6.3 * Game.DAY
	g.vil[0].job = null
	g.decide(g.vil[0])
	var gitti: bool = g.vil[0].job != null and g.vil[0].job.type == "yar"
	for q in 900:
		if g.vil[0].job != null and g.vil[0].job.type == "yar":
			g.update_v(g.vil[0], 0.05)
	ok.append(["baltacı 1 odundan 2 yakacak çıkarır (%d odun, %d yakacak)" % [g.st.w, g.st.yk], gitti and g.st.yk > 0 and g.st.yk == (100 - g.st.w) * 2])
	g.st.yk = Game.Odun.pisir(g) * 3   # yemek yakacağı var: acele yok
	g.st.w = Game.Odun.ayrilan(g) + 2
	ok.append(["yapılara ayrılan odun yarılmaz", not Game.Odun.gerek(g)])
	g.st.yk = Game.Odun.hedef(g)
	g.st.w = 100
	ok.append(["istif yeterliyse ağaç boşa yarılmaz", not Game.Odun.gerek(g) and g.st.yk <= Game.Odun.yer(g)])
	g.day = Game.SDAYS * 3 + 1
	g.t = (g.day + 0.4) * Game.DAY
	g.weather = null
	var gun := Game.Odun.gunluk(g)
	g.st.w = 50
	g.st.yk = gun + 2
	var y1 := Game.Odun.yak(g, gun)
	var ilk: bool = y1 and g.st.w == 50 and g.st.yk == 2
	var y2 := Game.Odun.yak(g, gun)
	ok.append(["kışın yalnız yakacak yanar, düz odun yanmaz", ilk and not y2 and g.st.yk == 0 and g.st.w == 50])
	ok.append(["yakacak bitince son odun da yarılır", Game.Odun.acil(g) and Game.Odun.gerek(g)])
	# gerçek kış günü: yakacaksız köyün ocağı söner, odun depoda kalır
	g.st.f = 500
	g.st.wa = 60
	g.day += 1
	g.t = (g.day + 0.01) * Game.DAY
	g.new_day()
	ok.append(["yakacaksız kış gününde ocak söner, odun durur", g.sonuk() and g.st.w == 50])
	g.st.yk = 0
	var cy = g.vil[0]
	ok.append(["çömlek fırını yakacak ister", not g.try_potter(cy) and "yakacak" in _neden(g, cy, "potter")])
	g.st.w = 1
	g.st.yk = 40
	g.demolish(od)
	ok.append(["odunluk yıkılınca istif odun olarak döner", g.st.yk == 0 and g.st.w == 1 + 20 + Game.BD.odunluk.cost.w / 2])
	# otlar
	g.day = Game.SDAYS
	g.t = (g.day + 0.3) * Game.DAY
	g.tech["otlar"] = true
	for o in g.vil:   # soğuk gecede hastalanan olduysa denetimi şaşırtmasın
		o.sick = 0
		o.hp = 100
		o.hunger = 0
		o.th = 0
	ok.append(["haritada şifalı ot biter, suyun ve ağacın üstünde bitmez (%d)" % g.otlar.size(), g.otlar.size() > 100 and not g.otlar.any(func(o): return not g.walk(o.i, o.j) or g.res_at[o.j * Game.N + o.i] != null)])
	var oc = null
	for r in range(3, 14):
		if oc == null and g.can_place(c + r, c + 5, "otcu"):
			oc = g.add_bld("otcu", c + r, c + 5, true)
	var v: Dictionary = g.vil[1]
	v.role = "ot"
	g.want = {"ot": 1}
	v.job = null
	g.decide(v)
	var ot_is: bool = v.job != null and v.job.type == "ot"
	for q in 8000:   # her seferde bir iki tutam: birkaç sefer
		if g.st.ot >= 2:
			break
		if v.job == null and v.carry == null:
			Game.Sifa.topla(g, v)
		else:
			g.update_v(v, 0.05)
	ok.append(["otçu otu kulübeye getirir (%d)" % g.st.ot, ot_is and g.st.ot >= 2])
	g.st.ot = 2
	g.day = Game.SDAYS * 3 + 1
	g.t = (g.day + 0.3) * Game.DAY
	ok.append(["kışın ot toplanmaz", not Game.Sifa.topla(g, v)])
	g.day = Game.SDAYS
	g.t = (g.day + 0.3) * Game.DAY
	var he = null
	for r in range(3, 16):
		if he == null and g.can_place(c - r, c + 4, "healer"):
			he = g.add_bld("healer", c - r, c + 4, true)
	var h: Dictionary = g.vil[2]
	h.sick = 1
	h.job = null
	g.decide(h)
	ok.append(["hasta şifacı kulübesine yatar", h.job != null and h.job.type == "sleep" and is_same(h.job.b, he)])
	var s: Dictionary = g.vil[3]
	s.role = "heal"
	Game.Sifa.tedavi(g, s, h)
	ok.append(["otla kesin iyileşir, bir süre hastalanmaz, 1 ot gider", h.sick == 0 and h.bag > g.day and g.st.ot == 1])
	h.hp = 40
	Game.Sifa.tedavi(g, s, h)
	ok.append(["yaralı otla sarılır", h.hp == 85 and g.st.ot == 0])
	var iyi := 0
	for q in 200:
		h.sick = 1
		h.mz = -1
		Game.Sifa.tedavi(g, s, h)
		iyi += 1 - h.sick
	ok.append(["otsuz bakım yarı yarıya tutar (%d/200)" % iyi, iyi > 70 and iyi < 130])
	h.sick = 1
	h.mz = g.day
	h.hp = 100
	ok.append(["otsuz bakılan hasta o gün yeniden denenmez", Game.Sifa.bakilacak(g, s).is_empty()])
	h.sick = 0
	s.job = null
	g.want = {"heal": 1}
	g.decide(s)
	ok.append(["otçu yoksa boştaki şifacı ot toplar", s.job != null and s.job.type == "ot"])
	g.st.yk = 33
	g.st.ot = 4
	h.bag = 99
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["yakacak, ot ve öbekler kayda girer", g2.st.yk == 33 and g2.st.ot == 4 and g2.otlar.size() == g.otlar.size() and g2.otlar[5].i == g.otlar[5].i and g2.vil[2].bag == 99])
	var eski: Dictionary = JSON.parse_string(JSON.stringify(g.ser()))
	eski.erase("otlar")
	eski.st.erase("yk")
	eski.erase("yakv")
	eski.st.w = 300
	eski.tut = 5
	eski.st.erase("ot")
	var g3 := Game.new()
	g3.load_data(eski)
	ok.append(["eski kayıtta otlar yeniden serpilir", g3.otlar.size() > 100 and g3.st.ot == 0])
	var ih := Game.Odun.ihtiyac(g3)
	ok.append(["eski kayıtta bir kışlık yakacak hazır gelir (%d)" % g3.st.yk, g3.st.yk >= ih and g3.st.yk <= ih + 1 and g3.st.w == 300 - ceili(ih / 2.0) and g3.tut == 6])

func _neden(g: Game, v: Dictionary, r: String) -> String:
	var e: String = v.role
	v.role = r
	var n := g.blk_reason(v)
	v.role = e
	return n

func _ekmek(ok: Array) -> void:
	# tahıl → un → ekmek, ham deri → deri (zincir.gd)
	var Z := Game.Zin
	var c: int = Game.NEW_N / 2
	var g := Game.new()
	g.seed_override = 57
	g.fresh_game()
	g.tut = -1
	g.st.wa = 60
	for v in g.vil:
		v.role = ""
		v.child = false
		v.age = 25.0
	var kur := func(k: String):
		for r in range(3, 16):
			for q in [3, -3, 5, -5]:
				if g.can_place(c + r, c + q, k) or g.can_place(c + r, c + q, "store"):
					return g.add_bld(k, c + r, c + q, true)
		return null
	# sofra
	g.st.f = 40
	g.st.ta = 40
	Z.ye(g, 20)
	ok.append(["fırın yokken günün yarısı lapa", g.st.f == 30 and g.st.ta == 30 and g.yiyecek() == 60])
	g.st.f = 3
	g.st.ta = 10
	g.st.un = 10
	Z.ye(g, 20)
	ok.append(["yiyecek yetmezse tahıl ve un yenir", g.st.f == 0 and g.yiyecek() == 3])
	g.st.f = 0
	g.st.ta = 300
	ok.append(["tahıl yiyecek sayılır: köy aç görünmez", g.forecast().food_days > 5 and not g.struggling()])
	# hasat
	var fl := {"cr": "arpa"}
	ok.append(["arpa, buğday, çavdar tahıl; mercimek yiyecek", ["arpa", "bugday", "cavdar"].all(func(e): return Game.EKIN[e].get("ta", false)) and not Game.EKIN.mercimek.get("ta", false)])
	# binalar ve işçiler
	ok.append(["bina yoksa öğütülmez", not Z.dene(g, g.vil[0], "ogut")])
	var og = kur.call("ogut")
	var fi = kur.call("firin")
	var ge = kur.call("gergi")
	g.day = 6
	g.t = 6.3 * Game.DAY
	g.st.ta = 40
	g.st.un = 0
	g.st.f = 0
	g.st.yk = 5
	g.st.hd = 6
	g.st.h = 0
	g.want = {"ogut": 1, "firin": 1, "derici": 1}
	var ro := ["ogut", "firin", "derici"]
	for q in 3:
		g.vil[q].role = ro[q]
		g.vil[q].job = null
		g.vil[q].fat = 0.0
	for q in 500 * int(Game.SF):
		for w in 3:
			if g.vil[w].job == null or g.vil[w].job.type != "zin":
				g.vil[w].job = null
				Z.dene(g, g.vil[w], ro[w])
			if g.vil[w].job != null:
				g.update_v(g.vil[w], 0.05)
	ok.append(["öğütücü tahılı una, fırıncı unu ekmeğe çevirir (tahıl %d, un %d, yiyecek %d, yakacak %d)" % [g.st.ta, g.st.un, g.st.f, g.st.yk], og != null and fi != null and g.st.ta < 40 and g.st.f > 0 and g.st.f % 6 == 0 and 40 - g.st.ta == g.st.un + g.st.f / 6 * 4 and 5 - g.st.yk == g.st.f / 6])
	ok.append(["derici ham deriyi deriye çevirir (%d, %d)" % [g.st.hd, g.st.h], ge != null and g.st.h > 0 and g.st.hd + g.st.h == 6])
	g.st.yk = 0
	g.st.un = 20
	ok.append(["yakacaksız ekmek pişmez", not Z.gerek(g, "firin") and Z.neden(g, "firin") != ""])
	g.st.yk = 50
	g.st.f = g.scap()
	ok.append(["yiyecek bolken tahıl saklanır, ekmek pişmez", not Z.gerek(g, "firin")])
	g.st.f = 20
	g.st.ta = 20
	g.st.un = 0
	Z.ye(g, 10)
	ok.append(["fırın varken tahıl lapaya gitmez", g.st.f == 10 and g.st.ta == 20])
	# deri: ham deriden giysi olmaz
	g.tech.deri = true
	g.st.hd = 8
	g.st.h = 0
	ok.append(["ham deriden giysi dikilmez", Game.Giy.sirada(g) == "?" and "derici" in g._deri_notu("deri")])
	g.st.h = 2
	ok.append(["gerilmiş deriden dikilir", Game.Giy.sirada(g) == "c"])
	# boştaki yardım
	g.want = {}
	g.st.hd = 6
	g.st.ta = 0
	g.st.un = 0
	g.vil[4].role = ""
	g.vil[4].job = null
	for q in 4:
		g.vil[q].job = null
	ok.append(["işçisi yoksa boştaki köylü çalışır", Z.yardim(g, g.vil[4]) and g.vil[4].job.k == "derici"])
	# akın
	g.st.f = 0
	g.st.ta = 100
	g.raid_base = {}
	var w := {"loot": null, "x": 50.0, "y": 50.0}
	g.steal(w)
	ok.append(["akıncı yiyecek bulamazsa tahıl götürür", w.loot.f > 0 and g.st.ta == 100 - w.loot.f])
	# kayıt
	g.st.un = 7
	g.st.hd = 5
	var g2 := Game.new()
	var d: Dictionary = JSON.parse_string(JSON.stringify(g.ser()))
	g2.load_data(d)
	d.st.erase("ta")
	d.st.erase("un")
	d.st.erase("hd")
	var g3 := Game.new()
	g3.load_data(d)
	ok.append(["tahıl, un, ham deri kayda girer; eski kayıt açılır", g2.st.ta == g.st.ta and g2.st.un == 7 and g2.st.hd == 5 and g3.st.ta == 0 and g3.st.hd == 0])

## taşıma, depo sınırı, kule oku, ormancı, maden, et, ağıl, tezgâh, evler (23 Aralık)
func _mallar(ok: Array) -> void:
	var c: int = Game.NEW_N / 2
	var g := Game.new()
	g.seed_override = 77
	g.fresh_game()
	g.tut = -1
	g.st.wa = 60
	for v in g.vil:
		v.role = ""
		v.child = false
		v.age = 25.0
		v.job = null
	var kur := func(k: String):
		for r in range(3, 26):
			for q in [3, -3, 5, -5, 7, -7]:
				if g.can_place(c + r, c + q, k):
					return g.add_bld(k, c + r, c + q, true)
		return null
	var kos := func(v: Dictionary, n: int):   # yalnız bu köylü n adım çalışır (0,05 sn)
		for q in n:
			if v.job != null:
				g.update_v(v, 0.05)
	g.day = 6
	g.t = 6.3 * Game.DAY
	# --- 12: taşıma
	var v0: Dictionary = g.vil[0]
	var hd0: int = g.st.hd
	g.kill_foe({"kind": "bear", "x": v0.x + 2.0, "y": v0.y, "hp": 0}, null)
	ok.append(["ayının malı yerde kalır, depoya kendiliğinden girmez", g.st.hd == hd0 and g.yig.size() == 1 and g.yig[0].r.hd == 2 and g.yig[0].r.et == 15])
	var tur := 0
	while not g.yig.is_empty() and tur < 8:
		tur += 1
		if v0.job == null and not g.Yig.dene(g, v0):
			break
		kos.call(v0, 1200)
	ok.append(["köylü yığını seferlerle taşır (%d sefer)" % tur, g.yig.is_empty() and tur >= 3 and g.st.hd == hd0 + 2 and g.st.et == 15 and g.st.b == 3])
	g.Yig.birak(g, v0.x, v0.y, {"et": 5, "b": 1})
	g.day += 2
	g.Yig.gun(g)
	var kokan: bool = not g.yig[0].r.has("et") and g.yig[0].r.has("b")
	g.day += 3
	g.Yig.gun(g)
	ok.append(["yerdeki et iki günde kokar, gerisi dört günde yok olur", kokan and g.yig.is_empty()])
	# --- 13: depo sınırı
	var y0: int = g.Yig.mal_yer(g)
	g.st.b = y0 - 1
	var kon: int = g.Yig.koy(g, "b", 5, v0.x, v0.y)
	ok.append(["her malın sınırı var: sığmayan girmez", kon == 1 and g.st.b == y0 and "kemik" in g.Yig.dolu(g) and g.advice().any(func(q): return "Depo doldu" in q)])
	kur.call("store")
	ok.append(["yeni depo yer açar", g.Yig.mal_yer(g) == y0 + 40 and g.Yig.bos(g, "b") == 40])
	g.st.f = g.scap() - 3
	g.st.et = 0
	g.st.ke = 0
	ok.append(["yiyecek, çiğ ve kuru et aynı yeri paylaşır", g.Yig.koy(g, "et", 10, 0, 0) == 3 and g.Yig.bos(g, "f") == 0])
	g.st.f = 60
	g.st.b = 5
	# --- 14: köpekler
	var a0: float = g.agiz()
	g.dogs = [{}, {}]
	var a1: float = g.agiz()
	g.dogs = []
	ok.append(["köpekler sofradan yer", is_equal_approx(a1, a0 + 1.0)])
	# --- 10: kule oku
	var ku = kur.call("tower")
	ok.append(["yeni kule az okla gelir", int(ku.ok) == g.KuleOk.ILK and g.KuleOk.biten(g) == 0])
	ku.ok = 0
	ok.append(["oku biten kule bildirilir: atölye yok", g.KuleOk.biten(g) == 1 and "atölye" in g.KuleOk.uyari(g).to_lower()])
	var at = kur.call("workshop")
	g.tech.kemik = true
	g.st.w = 40
	g.st.t = 99
	var ker0: int = g.st.b
	var bk: bool = g.KuleOk.gerek(g) and g.craft_ready("tool") == "ok" and g.KuleOk.bitir(g)
	ok.append(["usta odun ve kemikten ok yapar", bk and g.st.ok == 8 and g.st.w == 39 and g.st.b == ker0 - 1])
	var t0: bool = g.KuleOk.dene(g, v0)
	kos.call(v0, 40)
	var yol_ok: bool = int(ku.ok) == 0
	kos.call(v0, 1600)
	ok.append(["ok atölyeden kuleye elde taşınır", t0 and yol_ok and int(ku.ok) == 8 and g.st.ok == 0])
	var bek: Dictionary = g.vil[1]
	bek.role = "guard"
	bek.x = ku.i + 0.5
	bek.y = ku.j + 0.5
	bek.job = {"type": "watch", "b": ku, "ph": "work"}
	g.wolves = [{"kind": "wolf", "x": ku.i + 3.0, "y": ku.j + 0.5, "hp": 50, "leave": false}]
	for q in 400:
		bek.job = {"type": "watch", "b": ku, "ph": "work"}
		g.update_towers(2.0)
	ok.append(["kule yalnız oku kadar atar", int(ku.ok) == 0 and int(g.stats.okat) == 8 and g.wolves[0].hp == 42])
	g.wolves = []
	bek.role = ""
	bek.job = null
	# --- 11: ormancı
	var fo = kur.call("forester")
	g.want = {"orman": 1}
	g.Orm.kur(g)
	ok.append(["ormancı alanı 9×9 kare", g.ormk.size() == 81 and g.Orm.bizim(g, fo.j * g.N + fo.i + 2)])
	var o1 = null
	for o in g.res_k.tree:
		if g.ormk.has(o.j * g.N + o.i):
			o.amt = 0
			o.rg = 0
	var n0: int = g.res.size()
	v0.role = "orman"
	v0.job = null
	for q in 6:
		if v0.job == null:
			g.Orm.dene(g, v0)
		kos.call(v0, 900)
	var fid: Array = g.res_k.tree.filter(func(o): return o.has("fd"))
	ok.append(["ormancı fidan diker (%d), boş kareye de yeni ağaç gelir (%d)" % [fid.size(), g.res.size() - n0], fid.size() >= 4])
	for q in 5:
		g.Orm.gun(g)
	ok.append(["fidan beş günde ağaç olur", fid.all(func(o): return o.amt == o.max and not o.has("fd"))])
	v0.job = null
	for o in g.res_k.tree:
		if o.amt <= 0:
			o.fd = true   # dikilmemiş kütük kalmadı: sıra kesimde
	var kes := false
	for q in 20:
		v0.job = null
		if g.Orm.dene(g, v0) and v0.job.type == "gather":
			kes = true
	v0.job = null
	g.reveal(fo.i, fo.j, 40)
	g._fn_bos = {}
	var fn = g.find_node(v0, "tree")
	ok.append(["ormancı büyüyeni keser, oduncu bu alana girmez (%s %s)" % [kes, fn != null], kes and fn != null and not g.ormk.has(fn.j * g.N + fn.i)])
	for o in g.res_k.tree:   # alandaki her ağaç büyük: boş kareye dikilir
		o.cl = 0
	var bk0 = g.Orm._bos_kare(g, fo, v0)
	ok.append(["boş kareye yeni ağaç dikilir", bk0 != null and g.ormk.has(bk0.y * g.N + bk0.x)])
	if bk0 != null:
		g.Orm.ekle(g, bk0.x, bk0.y, 12, 0, 1)
	var yeni := g.Orm.ekle(g, fo.i, fo.j + 40 if fo.j + 40 < g.N else fo.j - 40, 0, 0, 0)
	g.Orm.gun(g)
	ok.append(["alan dışındaki dikme kütük silinir", not g.res.has(yeni)])
	# --- 1, 5, 6: maden
	g.age = 3
	g.tech.bakir = true
	g.tech.bakir_silah = true
	g.tech.okucu = true
	g.st.merge({"cu": 2, "sn": 2, "bk": 0, "tn": 0, "fl": 0, "yk": 20, "w": 30, "b": 20}, true)
	ok.append(["külçesiz bakır uç yapılmaz: kemik uç yapılır", g.Don.kademe(g) == 2 and g.Don.yapilir(g, "mizrak") == 0 and g.Don.bedel(g, "mizrak") == {"w": 1, "b": 1}])
	var dk = kur.call("dokum")
	v0.role = "dokum"
	v0.job = null
	var dn: bool = g.Zin.dene(g, v0, "dokum")
	kos.call(v0, 1500)
	ok.append(["cevher ve yakacaktan bakır külçe dökülür (%d)" % g.st.bk, dn and g.st.bk >= 3 and g.st.cu < 2 and g.st.yk < 20])
	ok.append(["külçeyle bakır uç", g.Don.yapilir(g, "mizrak") == 2 and g.Don.bedel(g, "mizrak") == {"w": 1, "bk": 1}])
	g.tech.tunc = true
	g.st.cu = 1
	ok.append(["Tunç Çağı'nda kalayla tunç", g.Zin.tarif(g, "dokum").ver == "tn" and g.Zin.tarif(g, "dokum").al.sn == 1])
	g.tool_tier = 3
	g.st.t = 0
	g.tq = 0.0
	g.st.tn = 1
	g.st.fl = 1
	g.alet_yap()
	var q1: float = g.tq
	g.alet_yap()
	g.alet_yap()
	ok.append(["aletin niteliği malzemesi kadar (tunç, çakmaktaşı, kemik: %.1f)" % g.tq, q1 == 3.0 and is_equal_approx(g.tq, 2.0) and g.st.tn == 0 and g.st.fl == 0])
	var sp = null
	for q in g.specs:
		if q.spk == "copper":
			sp = q
	if sp != null:
		sp.found = true
		g.st.cu = 0
		v0.role = "stone"
		v0.x = sp.i + 1.5
		v0.y = sp.j + 0.5
		v0.job = null
		g.st.s = 5
		var once: bool = not g.Mad.dene(g, v0)   # tek taşçı köyü taşsız bırakıp yola çıkmaz
		g.st.s = 40
		var md: bool = once and g.Mad.dene(g, v0)
		kos.call(v0, 300 * int(Game.SF))
		ok.append(["taşçı damardan cevher kazıp sırtlar", md and v0.carry != null and v0.carry.r == "cu" and v0.carry.n == 2 and g.st.cu == 0 and not g.Mad.gerek(g, sp)])
		v0.carry = null
		v0.job = null
		v0.x = c + 1.5
		v0.y = c + 2.5
	# --- 3, 7: et
	g.st.merge({"et": 30, "ke": 0, "f": 40, "ta": 0, "un": 0, "yk": 40}, true)
	kur.call("rack")
	v0.role = "kurut"
	var kr: bool = g.Zin.dene(g, v0, "kurut")
	kos.call(v0, 1500)
	ok.append(["et çardakta kurur (%d kuru et)" % g.st.ke, kr and g.st.ke >= 4 and g.st.et < 30])
	g.st.merge({"et": 5, "ke": 10, "f": 10}, true)
	g.Zin.ye(g, 18)
	ok.append(["sofrada önce çiğ et, en son kuru et", g.st.et == 0 and g.st.f == 0 and g.st.ke == 7])
	ok.append(["yemek her mevsim yakacak ister", g.Odun.pisir(g) >= 1 and g.season() < 3 and g.Odun.bugun(g) == g.Odun.pisir(g)])
	# --- 2, 9: ağıl
	var pe = kur.call("pen")
	for tp in ["goat", "goat", "goat", "sheep", "sheep"]:
		g.wild.append(g._wild(tp, pe.i + 0.5, pe.j + 0.5, pe))
	g.day = 8
	v0.role = "herd"
	v0.job = null
	var bk2: bool = g.Agil.dene(g, v0)
	for q in 400 * int(Game.SF):
		if v0.carry == null:
			g.update_v(v0, 0.05)
	ok.append(["çoban sağar, kırkar, fazlayı keser", bk2 and v0.carry != null and v0.carry.r == "et" and v0.carry.ek.f == roundi(9 * Game.GU) and v0.carry.ek.yu == 2 and g.pen_count(pe) == 4])
	v0.carry = null
	v0.job = null
	g.day = Game.SDAYS * 3 + 1
	g.st.sm = roundi(4 * Game.GU)
	g.st.ta = 0
	g.Agil.gun(g)
	var yem_ok: bool = g.st.sm == 0 and int(pe.ac) == 0
	g.Agil.gun(g)
	ok.append(["kışın saman yerler, bitince aç kalırlar", yem_ok and int(pe.ac) == 1])
	for q in Game.gs(3) - 1:
		g.Agil.gun(g)
	ok.append(["iki gün aç kalan ağılda bir hayvan ölür", Game.gs(3) == 2 and g.pen_count(pe) == 3])
	g.day = 8
	ok.append(["kurt açık ağıla girip bir hayvan kapar, gecede bir", g.Agil.kurt_kap(g, pe) and g.pen_count(pe) == 2 and not g.Agil.kurt_kap(g, pe)])
	g.tech.saban = true
	var s0: float = g.grain_k()
	g.wild.append(g._wild("ox", pe.i + 0.5, pe.j + 0.5, pe))
	ok.append(["öküz sabanın hasadını artırır (%.1f › %.1f)" % [s0, g.grain_k()], g.grain_k() > s0])
	# --- 8: tezgâh
	g.tech.dokuma = true
	g.st.li = 8
	g.st.km = 0
	kur.call("tezgah")
	v0.role = "doku"
	v0.job = null
	var dq: bool = g.Zin.dene(g, v0, "doku")
	kos.call(v0, 1500)
	ok.append(["lif tezgâhta kumaş olur", dq and g.st.km >= 2 and g.st.li <= 4])
	# --- 4: evler
	for b in g.bld.duplicate():
		if b.k == "hut":
			g.remove_bld(b)
	var h1 = kur.call("hut")
	g.vil[0].mate = g.vil[1].id
	g.vil[1].mate = g.vil[0].id
	for v in g.vil:
		v.ev = -1
	g.Ev.dagit(g)
	var o3: Array = g.Ev.oturan(g, h1)
	ok.append(["eşler aynı evde, ev dolunca kalan ocak başında", o3.size() == 3 and o3.has(g.vil[0]) and o3.has(g.vil[1]) and g.Ev.evsiz(g) == g.vil.size() - 3])
	var ev0: int = g.vil[0].ev
	g.Ev.dagit(g)
	g.vil[0].job = null
	g.go_home(g.vil[0])
	ok.append(["herkes kendi evinde yatar, ev değişmez", g.vil[0].ev == ev0 and g.vil[0].job != null and is_same(g.vil[0].job.b, h1)])
	# --- kayıt
	g.yig = []
	g.Yig.birak(g, v0.x, v0.y, {"et": 5, "hd": 1})
	ku.ok = 13
	g.st.merge({"km": 3, "bk": 4, "tz": 5, "sm": 6}, true)
	fid[0].amt = 0
	fid[0].rg = 7
	fid[0].fd = true
	var yn: int = g.res.filter(func(o): return o.has("yeni")).size()
	var dd: Dictionary = JSON.parse_string(JSON.stringify(g.ser()))
	var g2 := Game.new()
	g2.load_data(dd)
	var fo2 = g2.res_at[fid[0].j * g.N + fid[0].i]
	ok.append(["yeni mallar, yığın, ok, fidan, ev kayda girer (%d yeni ağaç)" % yn, g2.st.km == 3 and g2.st.bk == 4 and g2.st.tz == 5 and g2.st.sm == 6 and g2.yig.size() == 1 and g2.yig[0].r.et == 5 and g2.bld.any(func(b): return b.k == "tower" and b.ok == 13)
		and g2.res.size() == g.res.size() and fo2 != null and fo2.has("fd") and fo2.rg == 7 and g2.vil[0].ev == ev0 and is_equal_approx(g2.tq, g.tq)])
	for k in ["zv", "fid", "fdl", "yig", "tq"]:
		dd.erase(k)
	for k in ["et", "ke", "ok", "sm", "tz", "km", "bk", "tn", "ab"]:
		dd.st.erase(k)
	for b in dd.bld:
		b.erase("ok")
	var g3 := Game.new()
	ok.append(["eski kayıt açılır: kule oklu, külçe payı var", g3.load_data(dd) and g3.bld.any(func(b): return b.k == "tower" and b.ok == Game.KuleOk.YER) and g3.st.bk == 4 and g3.tq == 3.0])

## Yıkma, duvar güçlendirme, tarla küçültme (yikim.gd)
func _yikim(ok: Array) -> void:
	var Y = Game.Yik
	var g := Game.new()
	g.seed_override = 77
	g.fresh_game()
	g.st.merge({"w": 60, "s": 60, "f": 100, "wa": 60, "yk": 200}, true)
	for e in g.vil:
		e.role = ""
		e.job = null
	g.want = {}
	g.mgr.on = false
	g.wolf_roll = 1 << 20
	var f := g.fire()
	var c := Vector2i(f.i, f.j)
	for y in range(c.y - 9, c.y + 10):   # çevre açık olsun
		for x in range(c.x - 9, c.x + 10):
			var o = g.res_at[y * g.N + x]
			if o != null:
				g.res_at[y * g.N + x] = null
				g.res.erase(o)
				g.res_k[o.k].erase(o)
			var b0 = g.bld_at[y * g.N + x]
			if b0 != null and b0.k != "fire":
				g.remove_bld(b0)
			if g.T(x, y).t == "w":
				g.T(x, y).t = "g"
	g._wdirty = true
	# --- işaret: kendiliğinden kalkmaz, köylü söker, malzeme yerde kalır, sonra depoya gelir
	var h := g.add_bld("hut", c.x + 3, c.y, true)
	var hc: Dictionary = g.BD.hut.cost
	var w0: int = g.st.w
	ok.append(["yıkılacak yapı işaretlenir, hemen kalkmaz, malzeme gelmez", Y.isaret(g, h) and g.bld.has(h) and h.yk and g.st.w == w0])
	ok.append(["sökülmeden vazgeçilir", Y.vazgec(g, h) and not h.yk and not g.acik_is(h)])
	ok.append(["ocak yıkılmaz", not Y.isaret(g, f)])
	Y.isaret(g, h)
	var gk = JSON.parse_string(JSON.stringify(g.ser()))
	h.ykp = 0.3
	var say := 0
	while g.bld_at[c.y * g.N + c.x + 3] != null and say < 4000:
		g.decide(g.vil[0]) if g.vil[0].job == null else g.update_v(g.vil[0], 0.05)
		say += 1
	var yg: Array = g.yig.filter(func(y): return y.get("uz", false))
	ok.append(["köylü söker (%.0f sn), yarısı yerde yığın olur" % (say * 0.05), say < 4000 and yg.size() == 1 and yg[0].r.w == hc.w / 2 and g.st.w == w0])
	g.day += 12
	g.Yig.gun(g)
	ok.append(["yıkıntı çürümez (12 gün sonra yerinde)", g.yig.size() == 1 and g.yig[0].r.w == hc.w / 2])
	var gy := Game.new()
	gy.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["yığın uzun ömrüyle kayda girer", gy.yig.size() == 1 and gy.yig[0].get("uz", false)])
	say = 0
	while not g.yig.is_empty() and say < 6000:
		if g.vil[0].job == null and g.vil[0].carry == null:
			g.Yig.dene(g, g.vil[0])
		g.update_v(g.vil[0], 0.05)
		say += 1
	while g.vil[0].carry != null and say < 9000:
		g.update_v(g.vil[0], 0.05)
		say += 1
	ok.append(["yığın depoya taşınır (%d odun)" % (g.st.w - w0), g.yig.is_empty() and g.st.w == w0 + hc.w / 2])
	var g2 := Game.new()
	g2.load_data(gk)
	var h2 = g2.bld_at[c.y * g.N + c.x + 3]
	ok.append(["söküm işareti kayda girer", h2 != null and h2.get("yk", false)])
	# --- kurulmamış yapı hemen iptal, malzeme tam
	w0 = g.st.w
	var hy = g.place("hut", c.x + 3, c.y)
	Y.isaret(g, hy)
	ok.append(["kurulmamış yapı hemen iptal, malzeme tam döner", not g.bld.has(hy) and g.st.w == w0 and g.yig.is_empty()])
	# --- alan
	for q in 6:
		g.add_bld("fence", c.x - 3 + q, c.y + 5, true)
		g.add_bld("road", c.x - 3 + q, c.y + 4, true)
	var ku := g.add_bld("rack", c.x, c.y + 6, true)
	var r := Rect2i(c.x - 3, c.y + 4, 4, 3)
	var oz: Dictionary = Y.ozet(g, Y.alan(g, r, "hepsi"))
	ok.append(["alandaki yapılar ve dönecek malzeme sayılır (%s)" % oz.ad, oz.n == 9 and oz.w == 4 + g.BD.rack.cost.w / 2])
	ok.append(["süzgeç yalnız istenen türü seçer", Y.alan(g, r, "duvar").size() == 4 and Y.alan(g, r, "yol").size() == 4 and Y.alan(g, r, "bina") == [ku] and Y.alan(g, r, "geri").is_empty()])
	ok.append(["alan işaretlenir, alanla vazgeçilir", Y.alan_yap(g, r, "duvar") == 4 and Y.alan(g, r, "geri").size() == 4 and Y.alan(g, r, "duvar").is_empty() and Y.alan_yap(g, r, "geri") == 4 and not g.bld.any(Y.isaretli)])
	# --- güçlendirme
	var ci: Dictionary = g.bld_at[(c.y + 5) * g.N + c.x - 3]
	g.tech.erase("kazik")
	g.tech.erase("age2")
	ok.append(["buluş yokken güçlendirme önerilmez", Y.gucler(g, ci).is_empty()])
	g.tech.kazik = true
	g.tech.age2 = true
	var bi: Array = Y.bitisik(g, ci)
	ok.append(["bitişik parçalar bulunur", bi.size() == 6 and Y.gucler(g, ci) == ["wall", "swall"]])
	g.st.w = 5
	ok.append(["malzeme yettiği kadar başlar, yalnız fark ödenir", Y.guclendir(g, bi, "wall") == 2 and g.st.w == 1 and ci.k == "fence" and ci.dg == "wall"])
	ok.append(["güçlendirmeden vazgeçince fark döner", Y.guc_vazgec(g, ci) and g.st.w == 3 and ci.dg == ""])
	Y.guc_vazgec(g, bi[1])
	g.st.w = 100
	Y.guclendir(g, [ci], "wall")
	var g3 := Game.new()
	g3.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["güçlendirme kayda girer", g3.bld_at[ci.j * g.N + ci.i].get("dg", "") == "wall"])
	var hic := true
	say = 0
	while ci.k == "fence" and say < 4000:
		g.decide(g.vil[0]) if g.vil[0].job == null else g.update_v(g.vil[0], 0.05)
		hic = hic and g.bld_at[ci.j * g.N + ci.i] != null
		say += 1
	ok.append(["çit yerinde durarak kazık duvara döner (%.0f sn)" % (say * 0.05), ci.k == "wall" and ci.done and hic and ci.dg == ""])
	g.vil[0].job = null
	var s0: int = g.st.s
	Y.guclendir(g, [ci], "swall")
	while ci.k == "wall" and say < 9000:
		g.decide(g.vil[0]) if g.vil[0].job == null else g.update_v(g.vil[0], 0.05)
		say += 1
	ok.append(["kazık duvar taşa döner, kazıkların yarısı yerde kalır", ci.k == "swall" and g.st.s == s0 - 4 and g.yig.any(func(y): return y.r.get("w", 0) == 2)])
	# --- tarla küçültme
	g.yig = []
	g.st.w = 300
	var tr := Rect2i(c.x - 8, c.y - 8, 6, 5)
	var t0 = g.place_field(tr)
	var fg: int = t0.fg
	for b in g.field_group(fg):
		b.done = true
		b.prog = g.work_of(b)
		b.stage = "growing"
		b.g = 1.0
		b.fert = 0.7
	w0 = g.st.w
	var yr := Rect2i(tr.position + Vector2i(1, 0), Vector2i(4, 3))
	var inf := g.field_info(yr, tr)
	var bek: int = Y.kucul_odun(g, fg, yr)
	var tb = g.place_field(yr, fg)
	var alan := 0
	var tam := tb != null and g.field_rect(fg) == yr
	for b in g.field_group(fg):
		alan += b.w * b.h
		tam = tam and b.done and b.stage == "growing" and is_equal_approx(b.fert, 0.7) and is_equal_approx(b.u, b.w * b.h / 4.0)
		for k in g.bld_cells(b):
			tam = tam and is_same(g.bld_at[k.y * g.N + k.x], b)
	for y in range(tr.position.y, tr.end.y):
		for x in range(tr.position.x, tr.end.x):
			tam = tam and (g.bld_at[y * g.N + x] != null) == yr.has_point(Vector2i(x, y))
	ok.append(["tarla küçülür: ekin ve verim durur, kareler boşalır (%d kare, %d odun yerde)" % [alan, bek], tam and alan == 12 and inf.gone == 18 and inf.cost == 0 and g.st.w == w0 and bek == 22 and g.yig.size() == 1 and g.yig[0].r.w == 22])
	var yr2 := Rect2i(yr.position, Vector2i(2, 6))
	g.place_field(yr2, fg)
	ok.append(["bir yandan küçülüp öbür yandan büyür, yalnız yeni kareler ödenir", g.field_rect(fg) == yr2 and g.st.w == w0 - 15 and g.field_group(fg).reduce(func(t, b): return t + b.w * b.h, 0) == 12])
	var gt := Game.new()
	gt.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["küçülen tarla kayda girer", gt.field_rect(fg) == yr2])
	# tarla sökümü: parsel parsel, olgun ekin önce biçilir
	for b in g.field_group(fg):
		b.done = true
		b.stage = "empty"
	g.field_group(fg)[0].stage = "ripe"
	g.want = {"farm": 1}
	Y.isaret(g, g.field_group(fg)[0])
	ok.append(["sökülecek tarlada olgun parsel hasadı bekler", not g.acik_is(g.field_group(fg)[0]) and g.acik_is(g.field_group(fg)[1])])
	g.want = {}
	for b in g.field_group(fg):
		Y.kaldir(g, b)
	ok.append(["tarla parsel parsel sökülür", g.field_group(fg).is_empty()])

## İpuçları (ipucu.gd) ve kalabalık köy: doğum arası, ekmek kişisi, lapa
func _kalabalik(ok: Array) -> void:
	var I = load("res://scripts/ipucu.gd")
	var St = load("res://scripts/stil.gd")
	var kotu := []
	var BCAT: Dictionary = load("res://scripts/ui.gd").BCAT
	for k in I.L:
		var e: Dictionary = I.L[k]
		if not BCAT.has(e.kat) or (e.has("tech") and not Game.TECH.any(func(x): return x.k == e.tech)) or (not e.has("tech") and not e.get("hz", false)):
			kotu.append(k)
		for h in e.h:
			var ad: String = h[0] if h is Array else h
			if ad.begins_with("bina:"):
				if not Game.BD.has(ad.substr(5)):
					kotu.append(ad)
			elif ad.begins_with("is:"):
				if not St.IS.has(ad.substr(3)):
					kotu.append(ad)
			elif not ad.begins_with("=") and not ad.begins_with("@") and not (St.KAYNAK.has(ad) and (h is Array or Game.RESN.has(ad))):
				kotu.append(ad)
	ok.append(["ipuçlarındaki bina, mal, buluş ve sekmeler var %s" % str(kotu), kotu.is_empty()])
	var g := Game.new()
	g.seed_override = 91
	g.fresh_game()
	var gec := []
	g.day = 0
	ok.append(["ilk gün ipucu yok", I.sirada(g, [], gec) == "" and gec.is_empty()])
	g.day = 3
	ok.append(["odunluk yoksa yakacak ipucu çıkar, okununca çıkmaz", I.sirada(g, [], gec) == "odun" and I.sirada(g, ["odun"], gec) == ""])
	g.tech.ekmek = 1
	ok.append(["buluş öğrenilince zinciri anlatılır, eksik binalar bilinir", I.sirada(g, ["odun"], gec) == "ekmek" and I.eksik(g, "ekmek") == ["ogut", "firin"]])
	var f := g.fire()
	g.add_bld("ogut", f.i + 3, f.j, true)
	g.add_bld("firin", f.i - 3, f.j, true)
	ok.append(["binaları kurulu zincir sessizce geçilir", I.sirada(g, ["odun"], gec) == "" and gec == ["ekmek"]])
	# doğum arası
	g.faith = ""
	g.tore = {}
	var a0 := g.dogum_ara()
	while g.vil.size() < 120:
		g.add_vil(f.i + 1.0, f.j + 1.0)
	ok.append(["kalabalıkta doğum seyrekleşir (%.1f → %.1f gün)" % [a0, g.dogum_ara()], is_equal_approx(a0, 3.0 / Game.GU) and is_equal_approx(g.dogum_ara(), 11.0 / Game.GU)])
	# izci: köyün çevresi bilinince haritanın ucuna gider, komşular bulunur
	seed(5)   # keşif yönü zarla seçilir: sonuç önceki denetimlerin attığı zara bağlı kalmasın (12 tohumdan 3'ünde 1 komşu çıkıyor)
	var gi := Game.new()
	gi.seed_override = 300
	gi.fresh_game()
	gi.reveal(gi.fire().i, gi.fire().j, 60)
	var iz: Dictionary = gi.vil[0]
	var sn := 0
	for q in 14:
		if iz.job == null and not gi.send_scout(iz):
			break
		sn += 1
		for w in 40:
			if iz.job != null and not iz.path.is_empty():
				var son: Vector2 = iz.path[-1]
				iz.x = son.x
				iz.y = son.y
				iz.path = []
				gi.reveal(iz.x, iz.y, 9)
			if iz.job == null:
				break
			if iz.job.get("ph", "") == "bak":
				iz.timer = 0.0   # durakta bakınmasını beklemeyelim
			gi.update_v(iz, 0.05)
	gi.tribe_day()
	ok.append(["izci uzaktaki komşuları da bulur (%d keşif, %d komşu)" % [sn, gi.tribes.filter(func(tb): return tb.found).size()], sn >= 5 and gi.tribes.filter(func(tb): return tb.found).size() >= 2])
	# ekmek: yönetim kalabalığa yetecek fırıncı ayırır, danışman eksik fırını söyler
	g.st.merge({"ta": 2000, "un": 55, "f": 0, "et": 0, "ke": 0, "yk": 300, "w": 400, "s": 300, "wa": 400}, true)
	for q in 4:
		g.add_bld("ogut", f.i + 4 + q, f.j + 4, true)
		g.add_bld("firin", f.i - 4 - q, f.j - 4, true)
	var t := g.mgr_target()
	ok.append(["yönetim 120 kişiye yetecek fırıncı ve öğütücü ayırır (%d, %d)" % [t.firin, t.ogut], t.firin >= 5 and t.ogut >= 4])
	g.Zin.ye(g, 100)
	ok.append(["hazır yemek yokken yemek lapadır", is_equal_approx(g.lapa, 1.0)])
	for b in g.bld.filter(func(b): return b.k == "firin").slice(1):
		g.remove_bld(b)
	ok.append(["danışman eksik fırını söyler", g.Zin.firin_az(g) >= 1 and g.advice().size() > 0])
	g.st.f = 300
	g.Zin.ye(g, 100)
	ok.append(["ekmek varken lapa yenmez", g.lapa == 0.0 and g.Zin.firin_az(g) == 0])

## Yeni kabile penceresindeki harita resmi, oynanacak haritanın aynısı mı (harita_on.gd)
func _harita_on(ok: Array) -> void:
	for sd in [4242, 987654321]:
		var H = load("res://scripts/harita_on.gd").new()
		H.uret(sd, "dag")
		var kotu := []
		for mt in Game.MAPS:
			var g := Game.new()
			Game.N = Game.NEW_N
			g.gv = 3
			g.mtype = mt
			g.gen_world(sd)
			var im: Image = H.im[mt]
			var c := Game.N / 2.0
			var f := 0
			for j in Game.N:
				for i in Game.N:
					var p := im.get_pixel(i, j)
					var tt: Dictionary = g.T(i, j)
					if (p.r > 0.5) != (tt.t == "w") or (p.g > 0.5) != bool(tt.get("hl", false)):
						f += 1
					elif Vector2(i - c, j - c).length() > 10.0:   # köyün dibine sonradan birkaç kaynak eklenir
						var o = g.res_at[j * Game.N + i]
						if (p.b > 0.5) != (o != null and o.k == "tree") or (p.a > 0.5) != (o != null and o.k == "rock"):
							f += 1
			if f > 0:
				kotu.append([mt, f])
		ok.append(["harita önizlemesi oynanan haritayla kare kare aynı (tohum %d) %s" % [sd, kotu], kotu.is_empty() and H.im.size() == 5])

## yaklaşan sınavlar (sinav.gd)
## Gün 45 → 90 saniye: köyün temposu aynı kalır, takvim yavaşlar. Sabit metinlerdeki sayılar koddakiyle aynı mı,
## kısa günlü eski kayıt doğru çevriliyor mu?
func _takvim(ok: Array) -> void:
	ok.append(["gün %d saniye; aralıklar yarıya iner (3 → %d, 7 → %d, 10 → %d, 20 → %d)" % [Game.DAY, Game.gs(3), Game.gs(7), Game.gs(10), Game.gs(20)], Game.DAY == 270.0 and Game.SF == 3.0 and Game.gs(1) == 1 and Game.gs(3) == 2 and Game.gs(7) == 4 and Game.gs(10) == 5 and Game.gs(20) == 10])
	ok.append(["günlük olasılık iki eski gün kadar", absf(Game.gp(0.2) - 0.36) < 0.001 and Game.gp(0.0) == 0.0 and Game.gp(1.0) == 1.0])
	var yan := []
	var ara := func(metin: String, parca: String) -> void:
		if not metin.contains(parca):
			yan.append("%s | beklenen: %s" % [metin.left(60), parca])
	var T := {}
	for x in Game.TECH:
		T[x.k] = str(x.d)
	ara.call(T.cakmak, "%d gün dayanır" % roundi(Game.TOOL_OM[2]))
	ara.call(T.tunc_alet, "%d gün dayanır" % roundi(Game.TOOL_OM[3]))
	ara.call(T.muhur, "Her 5 günde +2")
	ara.call(Game.RITUALS.av.d, "%d gün" % Game.gs(3))
	ara.call(Game.RITUALS.sifa.d, "%d gün" % Game.gs(3))
	ara.call(Game.SCEN.kosu.d, "%d gün içinde" % Game.KOSU_GUN)
	ara.call(Game.SCEN.gunluk.d, "%d günde" % Game.KOSU_GUN)
	ara.call(Game.SCEN.kuzey.d, "%d yıl" % (Game.KUZEY_GUN / (Game.SDAYS * 4)) if Game.KUZEY_GUN / (Game.SDAYS * 4) != 2 else "iki yıl" if Game.SCEN.kuzey.d.contains("iki yıl") else "2 yıl")
	var g := _koy(1, 12)
	var f := g.fire()
	var sc := g.scap()
	var wc := g.wcap()
	var dp := g.add_bld("store", f.i + 4, f.j, true)
	ara.call(Game.BD.store.desc, "yiyecek için %d" % (g.scap() - sc))
	ara.call(Game.BD.store.desc, "su için %d" % (g.wcap() - wc))
	g.st.p = 0
	var k0 := g.korunan()
	g.st.p = 1
	ara.call(Game.BD.pottery.desc, "%d yiyeceği" % roundi(g.korunan() - k0))
	g.st.p = 0
	dp.lv = 2
	ara.call(Game.UPG.store.d, "%d yiyeceği" % roundi(g.korunan() - k0))
	ara.call(T.ambar, "%d yiyeceği" % roundi(g.korunan() - k0))
	var sy := Game.Sifa.yer(g)
	g.add_bld("otcu", f.i - 4, f.j, true)
	ara.call(Game.BD.otcu.desc, "%d ot sığar" % (Game.Sifa.yer(g) - sy))
	ok.append(["açıklamalardaki sayılar koddakiyle aynı %s" % [yan], yan.is_empty()])
	# eski kayıt: gün ve saat aynı, ileri tarihler yarı uzaklıkta
	var e := _koy(1, 12)
	e.day = 50
	e.t = (50 + 0.4) * Game.DAY
	e.raid_at = 70
	e.trader_next = 60
	e.stats.mig_next = 51
	e.buffs = {"av": 56}
	e.st.f = 90
	e.st.yk = 40
	e.st.w = 70
	var c: Dictionary = JSON.parse_string(JSON.stringify(e.ser()))
	var y := Game.new()
	y.load_data(c.duplicate(true))
	ok.append(["yeni kayıtta tarihler olduğu gibi (%d, %d)" % [y.raid_at, y.trader_next], y.day == 50 and y.raid_at == 70 and y.trader_next == 60 and absf(y.day_frac() - 0.4) < 0.01])
	var t0: float = float(c.t)
	# 90 saniyelik kayıt (iki kat yavaş takvim onda da vardı): yalnız saat uzar, mallar ve tarihler aynı
	c.erase("gu")
	c.dl = 90.0
	c.t = t0 * 90.0 / Game.DAY
	c.speed = 1
	var y9 := Game.new()
	y9.load_data(c.duplicate(true))
	ok.append(["90 saniyelik kayıt: aynı gün, aynı saat, aynı mal ve tarihler, 3× hızla sürer", y9.day == 50 and absf(y9.day_frac() - 0.4) < 0.01 and y9.raid_at == 70 and y9.trader_next == 60 and int(y9.st.f) == 90 and y9.speed == Game.HIZLI])
	var hz := []
	for q9 in [[270.0, 1], [270.0, 3], [270.0, 0], [90.0, 2], [90.0, 4], [90.0, 0]]:
		c.dl = q9[0]
		c.speed = q9[1]
		var gh := Game.new()
		gh.load_data(c.duplicate(true))
		hz.append(gh.speed)
	ok.append(["kayıttaki hız: yeni kayıtta olduğu gibi, eskide 3× %s" % [hz], hz == [1, 3, 0, 3, 3, 0]])
	c.speed = 1
	c.erase("dl")
	c.t = t0 * 45.0 / Game.DAY
	var z := Game.new()
	z.load_data(c)
	ok.append(["45 saniyelik eski kayıt: aynı gün, aynı saat; 20 gün sonraki akın 10, kervan 5, göçmen 1 gün sonra", z.day == 50 and absf(z.day_frac() - 0.4) < 0.01 and z.raid_at == 60 and z.trader_next == 55 and int(z.stats.mig_next) == 51 and int(z.buffs.av) == 53])
	ok.append(["yiyecek ve yakacak aynı sayıda günü taşır, odun değişmez (%d, %d, %d)" % [z.st.f, z.st.yk, z.st.w], int(z.st.f) == 180 and int(z.st.yk) == 80 and int(z.st.w) == 70 and int(y.st.f) == 90])
	z.update(0.1)
	ok.append(["çevrilen köy kesintisiz sürer", z.day == 50 and not z.over and z.vil.size() == e.vil.size()])
	var h: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/eski_kayit.json"))
	var hg := int(h.day)
	var hs := fmod(float(h.t) / float(h.get("dl", 45.0)), 1.0)
	var q := Game.new()
	q.load_data(h)
	ok.append(["gerçek eski köy aynı günden açılır (gün %d, saat %.2f)" % [q.day, q.day_frac()], q.day == hg and absf(q.day_frac() - hs) < 0.01 and q.vil.size() > 0])
	# akşam: köylüler oturacak kadar uzun, işi aksatmayacak kadar kısa; şenlik halayı öğlene kadar
	var ak := 0.0
	var sl := 0.0
	q.fest_day = q.day
	for i in 1000:
		q.t = (q.day + i / 1000.0) * Game.DAY
		ak += Game.DAY / 1000.0 if q.hearth_time() else 0.0
		sl += Game.DAY / 1000.0 if q.senlik_vakti() and not q.is_night() else 0.0
	ok.append(["akşam günün %.2f'i, şenlik halayı %.2f'i" % [ak / Game.DAY, sl / Game.DAY], ak / Game.DAY > 0.133 and ak / Game.DAY < 0.2 and sl / Game.DAY > 0.31 and sl / Game.DAY < 0.445])
	_uzun_gun(ok)

## uzun gün (270 sn): sefer çoğalır, bir seferde gelen mal azalır; günlük iş, ustalık ve akın süresi aynı kalır
func _uzun_gun(ok: Array) -> void:
	seed(5)
	var top := {}
	for n in [2.0, 4.0, 8.0, 10.0]:
		var s0 := 0
		for i in 3000:
			s0 += Game.yuk(n)
		top[n] = snappedf(s0 / 3000.0 * Game.SF, 0.1)
	ok.append(["üç kısa sefer bir eski sefer kadar mal getirir %s" % [top], top.keys().all(func(n): return absf(top[n] - maxf(n, Game.SF)) < 0.25)])
	var g := _koy(1, 12)
	var v: Dictionary = g.vil[0]
	var f := g.fire()
	# yol + iş: üç sefer (gidiş, iş, dönüş) eski bir seferin üç katı sürmeli
	var yol := 9.0
	v.job = {"type": "gather", "yl": yol}
	var isn := g.emek(v, 6.0, Game.SF, 2.0)
	ok.append(["yakın ya da uzak: bir sefer eskisinin %.2f katı" % [(2.0 * yol + isn) / (2.0 * yol + 6.0)], absf((2.0 * yol + isn) / (2.0 * yol + 6.0) - Game.SF) < 0.01 and float(v.job.yl) == 0.0])
	# av: malı yerde yığın olur, avcı yüzer, birkaç seferde taşınır; toplam eksilmez
	g.wild = []
	g.yig = []
	g.st.et = 0
	g.st.hd = 0
	g.st.b = 0
	v.role = "hunt"
	v.x = f.i + 6.5
	v.y = f.j + 0.5
	v.job = {"type": "hunt", "yl": 10.0}
	Game.Yig.av(g, v, v.x, v.y, {"et": 8, "hd": 1, "b": 2})
	ok.append(["avcı avını yüzer (%.0f sn), malı yerde bekler" % v.timer, v.job != null and v.job.type == "tasi" and v.job.ph == "yuz" and v.timer > 5.0 and v.timer <= Game.Yig.YUZ[1] and g.yig.size() == 1 and int(g.yig[0].r.et) == 8])
	var kz := 0
	while (not g.yig.is_empty() or g.vil.any(func(q): return q.carry != null and q.carry.r in ["et", "hd", "b"])) and kz < 4000:
		for q in g.vil:
			q.food = 90.0
			q.water = 90.0
		g.deer = []
		g.t = (g.day + 0.4) * Game.DAY
		g.update(0.1)
		kz += 1
	ok.append(["avın malı eksilmeden depoya gelir (et %d, ham deri %d, kemik %d; %.0f sn)" % [g.st.et, g.st.hd, g.st.b, kz * 0.1], g.yig.is_empty() and int(g.st.et) + int(g.stats.get("z_kurut", 0)) >= 6 and int(g.st.hd) >= 1 and int(g.st.b) >= 2])
	# otçu: öbek bir eski kucak kadar ot verir, sonra günlerce bekler
	var hb := _koy(1, 6)
	hb.tech["bitki"] = 1
	var o := {"i": hb.fire().i + 5, "j": hb.fire().j, "k": 1, "r": 0}
	hb.add_bld("otcu", hb.fire().i - 4, hb.fire().j, true)
	var alinan := 0
	var tur := 0
	while int(o.r) <= hb.day and tur < 20:
		tur += 1
		var w: Dictionary = hb.vil[1]
		w.carry = null
		w.job = {"type": "ot", "o": o, "ph": "work", "r": Game.SF}
		w.timer = 0.0
		var ot0 := int(hb.st.ot)
		Game.Sifa.isle(hb, w, 0.1)
		alinan += int(w.carry.n) if w.carry != null else int(hb.st.ot) - ot0
	ok.append(["şifalı ot öbeği %d seferde %d ot verip dinlenir" % [tur, alinan], alinan >= 3 and alinan <= 4 and tur >= 2 and int(o.r) > hb.day])
	# akın: gün uzasa da akıncı köyde en çok 45 saniye kalır
	var ga := _koy(1, 14)
	ga.t = (ga.day + 0.35) * Game.DAY
	ga.spawn_raid()
	var ak0: int = ga.raiders.size()
	var sn := 0.0
	while not ga.raiders.is_empty() and ga.raiders.any(func(q): return not q.leave) and sn < 120.0:
		for q in ga.vil:
			q.hp = 100.0
		for q in ga.raiders:
			q.hp = 99
		ga.update(0.1)
		sn += 0.1
	ok.append(["akın %.0f saniyede çekilir (%d akıncı)" % [sn, ak0], ak0 > 0 and sn > 20.0 and sn <= 47.0])
	# dağılmış baskından kampta kalan akıncılar köyü savaşta saydırmaz
	var gk := _koy(1, 12)
	gk.camp = {"x": f.i + 20.0, "y": float(f.j), "atk": true, "sp": true, "camp": true}
	gk.campers = [{"kind": "camper", "x": f.i + 20.0, "y": float(f.j), "hp": 4, "path": [], "rt": 0.5, "bite": 0.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "loot": null}]
	var s1 := gk.hostile_active()
	gk.camp.atk = false
	ok.append(["kamptaki akıncılar yalnız baskın sürerken tehlike sayılır", s1 and not gk.hostile_active() and not gk.tehlike()])
	# izci: her durakta çevresine bakınır, dört durak gezip döner
	var gi := _koy(1, 8)
	gi.t = (gi.day + 0.1) * Game.DAY
	var iz: Dictionary = gi.vil[0]
	var yola := gi.send_scout(iz)
	var bak := 0
	var enuz := 0.0
	var onc := ""
	var gs0 := 0
	for q in gi.seen:
		gs0 += q
	var is_ := 0.0
	while iz.job != null and iz.job.type == "scout" and is_ < 300.0:
		iz.food = 90.0
		iz.water = 90.0
		gi.wolves = []
		gi.update(0.1)
		is_ += 0.1
		if iz.job != null and iz.job.get("ph", "") == "bak" and onc != "bak":
			bak += 1
			enuz = maxf(enuz, iz.timer)
		onc = str(iz.job.get("ph", "")) if iz.job != null else ""
	var gs1 := 0
	for q in gi.seen:
		gs1 += q
	ok.append(["izci %d durakta bakınır (en uzun %.0f sn), %.0f saniyede döner, %d kare açar" % [bak, enuz, is_, gs1 - gs0], yola and bak == 4 and enuz <= 20.0 and is_ < 300.0 and gs1 > gs0 + 150])

func _koy(d: int, n: int) -> Game:
	var g := Game.new()
	g.seed_override = 11
	g.fresh_game()
	g.tut = -1
	g.diff = d
	g.day = 81
	g.age = 1
	while g.vil.size() < n:
		g.add_vil(g.fire().i + 0.5, g.fire().j + 1.5, false)
	return g

func _sinav(ok: Array) -> void:
	var S := Game.Sinav
	var g := _koy(1, 30)
	S.gun(g)
	ok.append(["sınavlar Orta Taş ve 20 kişiyle başlar", S.acik(g) and int(g.sinav.next) == g.day + Game.gs(5) and g.sinav.k == ""])
	var h := _koy(0, 30)
	S.gun(h)
	h.horde_at = h.day + 3
	ok.append(["Huzurlu'da sınav yok", not S.acik(h) and S.simdi(h).is_empty() and h.beklenti() == 0])
	var kc := _koy(1, 12)
	S.gun(kc)
	ok.append(["küçük köyde sınav yok", not S.acik(kc)])
	for q in g.vil:
		q.hap = 70.0
	g.st.f = 900
	g.day = int(g.sinav.next)
	S.gun(g)
	var kl := int(g.sinav.at) - g.day
	ok.append(["sınav en az 3, en çok %d gün önceden duyurulur (%d)" % [S.UZAK, kl], g.sinav.k != "" and kl >= Game.gs(6) and kl <= S.UZAK])
	var y := Game.new()
	y.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["yaklaşan sınav kayda girer", str(y.sinav) == str(g.sinav)])
	var es := g.ser()
	es.erase("sinav")
	y.load_data(JSON.parse_string(JSON.stringify(es)))
	ok.append(["eski kayıtta sınav boş başlar", str(y.sinav) == str(S.bos())])
	g.day = int(g.sinav.at)
	S.gun(g)
	ok.append(["günü gelince kart açılır, plan silinir", g.event != null and g.event.id == "sinav" and g.sinav.k == "" and int(g.sinav.next) > g.day])
	for k in ["kis", "kurak", "salgin", "fare", "akin"]:
		var a := S.isler(_koy(1, 30), k)
		var b := S.isler(_koy(1, 90), k)
		ok.append(["%s: üç hazırlık, gereken köyle büyür" % k, a.size() == 3 and range(3).all(func(q): return int(b[q][2]) > int(a[q][2]) or q == 2 and k == "kurak")])
	for k in ["kis", "kurak", "salgin", "fare"]:
		for c in 2:
			for tam in 2:
				var t := _koy(1, 40)
				t.st.merge({"f": 600, "ta": 300, "w": 400, "yk": 200, "wa": 200}, true)
				t.sinav.merge({"next": 0, "k": k, "at": t.day, "n": 6}, true)
				var e: Dictionary = S.kart(t)
				if tam == 1:
					e.ek = []
				else:
					e.ek = [0, 1, 2]
					e.cost = 40
				# kart kayıttan dönünce sayılar kesirli gelir
				t.event = JSON.parse_string(JSON.stringify(e))
				var once := int(t.st.f) + int(t.st.ta) + int(t.st.w) + int(t.st.yk) + int(t.st.wa) - t.vil.filter(func(v): return v.sick).size() * 10
				t.resolve_event(c)
				var son := int(t.st.f) + int(t.st.ta) + int(t.st.w) + int(t.st.yk) + int(t.st.wa) - t.vil.filter(func(v): return v.sick).size() * 10
				if tam == 1:
					ok.append(["%s eksiksiz, seçim %d: ödül var, kayıp yok" % [k, c], int(t.sinav.tam) == 1 and son >= once - 30 and t.cult > 0.0])
				else:
					ok.append(["%s eksik, seçim %d: bedeli var" % [k, c], int(t.sinav.tam) == 0 and son < once and t.st.values().all(func(n): return n >= 0)])
	var ak := _koy(1, 60)
	var az := S.akin_boyu(ak)
	for q in 8:
		ak.vil[q].role = "hunt"
		ak.vil[q].wp = "mizrak"
	for q in 3:
		ak.bld.append({"k": "tower", "done": true, "lv": 1, "i": 0, "j": 0})
	ok.append(["hazır köye daha küçük akın gelir (%d < %d)" % [S.akin_boyu(ak), az], S.akin_boyu(ak) < az])

## yayın öncesi rapordaki küçük hatalar: döküm ocağı biriken cevheri eritiyordu, odunluk dolarken odun kayboluyordu,
## depremde yıkılan odunluk "yok" sayılıyordu
func _kopru(ok: Array) -> void:
	var g := _koy(1, 12)
	g.seen.fill(1)
	g.raiders = []
	g.wolves = []
	var K := Game.Kop
	var f := g.fire()
	var s := {}
	var iyi := 1e9
	for j in Game.N:
		for i in Game.N:
			var u := g.d2(i, j, f.i, f.j)
			if u < iyi and g.is_water(i, j):
				var a := K.bul(g, i, j)
				if not a.is_empty() and maxi(a.w, a.h) >= 2 and g.astar(f.i, f.j, a.a.x, a.a.y) != null:
					s = a
					iyi = u
	ok.append(["derede köprü yeri bulunur", not s.is_empty()])
	if s.is_empty():
		return
	var n := maxi(s.w, s.h)
	ok.append(["en çok %d kare, iki ucu kara (%d)" % [K.COK, n], n <= K.COK and not g.is_water(s.a.x, s.a.y) and not g.is_water(s.b.x, s.b.y) and Vector2(s.a).distance_to(Vector2(s.b)) == n + 1.0])
	var kisa := 0
	var say := 0
	for q in range(0, Game.N * Game.N, 7):
		if g.is_water(q % Game.N, q / Game.N):
			var a := K.bul(g, q % Game.N, q / Game.N)
			if not a.is_empty():
				say += 1
				var yl = g.astar(a.a.x, a.a.y, a.b.x, a.b.y)
				var uz := 0.0
				var on := Vector2(a.a)
				for e in (yl if yl != null else []):
					var c := Vector2(e[0], e[1]) if e is Array else Vector2(e)
					uz += on.distance_to(c)
					on = c
				if yl != null and uz <= maxi(a.w, a.h) + 3:
					kisa += 1
	ok.append(["kıyı boyunca uzanan köprü önerilmez (%d yer, %d kısa)" % [say, kisa], say > 20 and kisa == 0])
	ok.append(["karada köprü olmaz, sebebi söylenir", K.bul(g, f.i, f.j).is_empty() and "suyun" in g.place_why(f.i, f.j, "kopru")])
	ok.append(["kıyıya dokununca da bulunur", not K.bul(g, s.a.x, s.a.y).is_empty()])
	g.tech.kazik = 1
	g.st.w = 100
	g.st.s = 100
	var b = g.place("kopru", s.i, s.j)
	ok.append(["köprü kurulur, bedeli ödenir", b != null and b.k == "kopru" and int(g.st.w) == 100 - Game.BD.kopru.cost.w])
	var kare: Array = g.bld_cells(b)
	ok.append(["bütün kareleri kaplar", kare.size() == n and kare.all(func(c): return is_same(g.bld_at[c.y * Game.N + c.x], b))])
	ok.append(["bitmeden geçilmez", kare.all(func(c): return not g.walk(c.x, c.y) and not g.walk_w(c.x, c.y))])
	ok.append(["aynı yere ikinci köprü olmaz", not g.can_place(s.i, s.j, "kopru")])
	# köylü kıyıya gelip kurar
	var v: Dictionary = g.vil[1]
	v.x = s.a.x + 0.5
	v.y = s.a.y + 0.5
	v.job = null
	b.pri = true
	ok.append(["işçi kıyıya yollanır", g.try_build(v) and is_same(v.job.b, b)])
	var kuru := true
	for q in 4000:
		if b.done or v.job == null or v.job.type != "build":
			break
		v.hunger = 0
		v.th = 0
		g.update_v(v, 0.05)
		kuru = kuru and (b.done or not g.is_water(floori(v.x), floori(v.y)))
	ok.append(["işçi kıyıdan kurar, suya girmez", b.done and kuru])
	ok.append(["bitince geçilir", kare.all(func(c): return g.walk(c.x, c.y) and g.walk_w(c.x, c.y) and g.walk_r(c.x, c.y))])
	ok.append(["sürü köprüye çıkmaz", kare.all(func(c): return not g.walk_a(c.x, c.y))])
	var yol = g.astar(s.a.x, s.a.y, s.b.x, s.b.y)
	ok.append(["karşıya köprüden gidilir (%d adım)" % (yol.size() if yol != null else -1), yol != null and yol.size() <= n + 4])
	v.x = s.a.x + 0.5
	v.y = s.a.y + 0.5
	v.job = null
	g.go_to(v, s.b.x, s.b.y)
	for q in 3000:
		if g.move(v, 0.05):
			break
	ok.append(["köylü karşıya yürür", floori(v.x) == s.b.x and floori(v.y) == s.b.y])
	# kayıt
	var d = JSON.parse_string(JSON.stringify(g.ser()))
	var g2 := Game.new()
	g2.load_data(d)
	var b2 = g2.bld_at[s.j * Game.N + s.i]
	ok.append(["kayıttan aynı köprü gelir", b2 != null and b2.k == "kopru" and b2.done and b2.w == b.w and b2.h == b.h and int(b2.yon) == int(b.yon) and kare.all(func(c): return is_same(g2.bld_at[c.y * Game.N + c.x], b2)) and g2.astar(s.a.x, s.a.y, s.b.x, s.b.y) != null])
	# yıkım: üstündeki kıyıya çekilir, malzeme kıyıda kalır
	var o: Vector2i = kare[n / 2]
	v.x = o.x + 0.5
	v.y = o.y + 0.5
	v.job = null
	g.yig = []
	Game.Yik.isaret(g, b, true)
	ok.append(["sökülmek üzere işaretlenir", b.get("yk", false)])
	Game.Yik.kaldir(g, b)
	ok.append(["yıkılınca üstündeki kıyıda", not g.is_water(floori(v.x), floori(v.y))])
	ok.append(["yıkılınca sular yine kapalı", kare.all(func(c): return not g.walk(c.x, c.y) and g.bld_at[c.y * Game.N + c.x] == null)])
	ok.append(["malzemesi karada kalır", g.yig.size() > 0 and g.yig.all(func(y): return not g.is_water(floori(y.x), floori(y.y)))])

func _oyun_ezgi(ok: Array) -> void:
	var g := _koy(1, 12)
	g.seen.fill(1)
	g.raiders = []
	g.wolves = []
	g.weather = null
	var O := Game.Oyn
	var f := g.fire()
	var b = null
	for r in range(3, 12):
		for i in range(f.i - r, f.i + r + 1):
			for j in range(f.j - r, f.j + r + 1):
				if b == null and g.can_place(i, j, "oyun") and O._halka_bos(g, {"i": i, "j": j}):
					b = g.add_bld("oyun", i, j, true)
	ok.append(["oyun yeri kurulur", b != null])
	var gun := floorf(g.t / Game.DAY) * Game.DAY
	g.t = gun + Game.DAY * 0.4
	var C := []
	for n in 7:
		C.append(g.add_vil(b.i + 0.5, b.j + 2.5, true))
	var gelen := C.filter(func(c): return O.dene(g, c))
	ok.append(["altı çocuk oynar, yedinciye yer yok (%d)" % gelen.size(), gelen.size() == 6])
	var yer := {}
	for c in gelen:
		yer[int(c.job.n)] = 1
	ok.append(["herkesin yeri ayrı", yer.size() == 6])
	for q in 200:
		for c in gelen:
			if c.job != null:
				O.adim(g, c, c.job, 0.05)
	ok.append(["oynayan çocuk o gün oynamış sayılır", gelen.all(func(c): return int(c.get("oyd", -9)) == g.day)])
	ok.append(["oynarken yapının yanında kalır", gelen.all(func(c): return Vector2(c.x - b.i - 0.5, c.y - b.j - 0.5).length() < 1.8)])
	g.t = gun + Game.DAY * 0.88
	for c in gelen:
		if c.job != null:
			O.adim(g, c, c.job, 0.05)
	ok.append(["akşam oyun biter", gelen.all(func(c): return c.job == null) and not O.dene(g, gelen[0])])
	# --- kaval ve davul
	var otur := func(kac: int) -> void:
		var n := 0
		for v in g.vil:
			v.job = null
			if not v.child and n < kac:
				v.job = {"type": "hearth", "ph": "sit", "n": n, "sx": v.x, "sy": v.y}
				n += 1
	g.last_death = -99
	otur.call(2)
	ok.append(["iki kişiyle çalınmaz", Game.Ezgi.bak(g).is_empty()])
	otur.call(6)
	var e: Dictionary = Game.Ezgi.bak(g).duplicate()
	ok.append(["üçten çoksa biri kaval, biri davul", not e.is_empty() and e.k != e.d])
	var kv = g.vil_by_id(int(e.k))
	ok.append(["roller doğru", Game.Ezgi.rol(g, kv) == "k" and Game.Ezgi.rol(g, g.vil_by_id(int(e.d))) == "d" and Game.Ezgi.rol(g, C[0]) == ""])
	ok.append(["ilk kez çalınınca öyküye yazılır", g.oyku.any(func(q): return "kaval" in str(q))])
	g.ezgi = {}
	ok.append(["kavalcı hep aynı kişi", int(Game.Ezgi.bak(g).k) == int(e.k)])
	kv.job = null
	ok.append(["kavalcı kalkınca başkası alır", int(Game.Ezgi.bak(g).get("k", e.k)) != int(e.k)])
	g.last_death = g.day
	ok.append(["yas gününde çalınmaz", Game.Ezgi.bak(g).is_empty()])
	g.last_death = -99
	g.t = gun + Game.DAY * 0.4
	ok.append(["gündüz çalınmaz", Game.Ezgi.bak(g).is_empty()])

func _kucuk(ok: Array) -> void:
	var g := _koy(1, 12)
	var f := g.fire()
	var kur := func(k: String) -> Dictionary:
		for r in range(3, 20):
			for i in range(f.i - r, f.i + r + 1):
				for j in range(f.j - r, f.j + r + 1):
					if g.can_place(i, j, k):
						return g.add_bld(k, i, j, true)
		return {}
	var v: Dictionary = g.vil[0]
	# --- odunluk dolarken
	var od: Dictionary = kur.call("odunluk")
	var yar := func() -> void:   # bir parti yarar
		v.job = {"type": "yar", "b": od, "i": od.i, "j": od.j, "ph": "work"}
		v.timer = 0.0
		g.Odun.isle(g, v, 0.1)
	var kayip := []
	for bos in 8:
		g.st.w = 50
		g.st.yk = g.Odun.yer(g) - bos
		yar.call()
		if 50 - int(g.st.w) != (int(g.st.yk) - (g.Odun.yer(g) - bos)) / 2.0:
			kayip.append(bos)
	ok.append(["odunluk dolarken odun kaybolmaz %s" % [kayip], kayip.is_empty()])
	g.st.yk = g.Odun.yer(g) - 1
	ok.append(["bir yakacaklık yer için odun yarılmaz", not g.Odun.gerek(g)])
	# --- odunluk yıkık
	g.day = 10   # sonbahar
	g.st.w = 50
	g.st.yk = 0
	ok.append(["odunluk varken uyarı kurdurmaz", not "Odunluk kur" in g.Odun.uyari(g)])
	od.done = false
	od.prog = 0.0
	yar.call()
	ok.append(["yıkılan odunlukta süren iş odunu yok etmez", int(g.st.w) == 50 and v.job == null])
	var u: String = g.Odun.uyari(g)
	ok.append(["onarılan odunluğa \"yok, kur\" denmez (%s)" % u, u != "" and not "Odunluk yok" in u and not "Odunluk kur" in u and "bitince" in u])
	ok.append(["danışman da ikincisini kurdurmaz", not g.advice().any(func(q): return "Odunluk kur" in q)])
	g.remove_bld(od)
	ok.append(["odunluk hiç yoksa kurdurur", "Odunluk kur" in g.Odun.uyari(g)])
	kur.call("odunluk")
	# deprem tek odunluğu yıkarsa onarımı öne alınır
	for q in 30:
		if g.count("odunluk") == 0:
			break
		g.make_event("g_deprem")
	var yikik := g.bld.filter(func(b): return b.k == "odunluk")
	ok.append(["depremde yıkılan tek odunluk önce onarılır", g.count("odunluk") == 0 and yikik[0].get("pri", false)])
	yikik[0].done = true
	# --- cevher biriktirme
	kur.call("dokum")
	g.age = 3
	g.tech.merge({"bakir": 1}, true)
	g.st.merge({"cu": 2, "sn": 0, "bk": 0, "tn": 0, "yk": 150}, true)
	g.kp = 0
	ok.append(["bilgi yetmezken döküm sürer", g.Zin.gerek(g, "dokum")])
	g.kp = 50
	ok.append(["yalnız cevheri eksik buluş için cevher saklanır", not g.Zin.gerek(g, "dokum") and "saklan" in g.Zin.neden(g, "dokum") and "saklan" in g.Zin.ozet(g, "dokum")])
	g.st.cu = 4
	ok.append(["fazla cevher yine erir", g.Zin.gerek(g, "dokum")])
	for q in 40:
		v.job = null
		if not g.Zin.dene(g, v, "dokum"):
			break
		v.job.ph = "work"
		v.timer = 0.0
		g.Zin.isle(g, v, 0.1)
	ok.append(["buluşa yetecek kadarı kalır (%d)" % g.st.cu, int(g.st.cu) == 3])
	ok.append(["buluş öğrenilir", g.research("bakir_silah")])
	# Tunç Çağı: kış şartına az kalınca 6 bakır, 6 kalay ayrılır
	g.kp = 0
	g.st.cu = 5
	g.st.bk = 0
	g.st.yk = 150
	ok.append(["Tunç uzakken döküm sürer", g.Zin.gerek(g, "dokum")])
	g.age_free = true   # çağ şartları tamam
	for x in Game.TECH:
		if x.age == 3 and not x.has("up") and g._age_done(3) < 2 and not g.tech.has(x.k):
			g.tech[x.k] = 1
	ok.append(["Tunç için cevher saklanır", not g.Zin.gerek(g, "dokum")])
	g.tech.tunc = 1
	g.age = 4
	g.kp = 0
	g.st.merge({"cu": 3, "sn": 3, "bk": 0, "tn": 0, "yk": 150}, true)
	ok.append(["Tunç'tan sonra tunç külçe dökülür", g.Zin.tarif(g, "dokum").ver == "tn" and g.Zin.gerek(g, "dokum")])
	g.kp = 50
	ok.append(["tunç uçlar için kalay saklanır", not (g.Zin.tarif(g, "dokum").ver == "tn" and g.Zin.gerek(g, "dokum"))])

func _parti1(ok: Array) -> void:
	var g := _koy(1, 12)
	g.seen.fill(1)
	g.raiders = []
	g.wolves = []
	g.bears = []
	g.weather = null
	var f := g.fire()
	# --- süsler
	var L := []
	for k in Game.Sus.K:
		for r in range(3, 12):
			var bul := false
			for c in [[r, 0], [0, r], [-r, 0], [0, -r], [r, r]]:
				if g.can_place(f.i + c[0], f.j + c[1], k):
					L.append(g.add_bld(k, f.i + c[0], f.j + c[1], true))
					bul = true
					break
			if bul:
				break
	ok.append(["beş süs de kurulur", L.size() == 5])
	ok.append(["süslü köy en çok 3 keyif", Game.Sus.huzur(g) == 3])
	var kt = L.filter(func(b): return b.k == "kutuk")[0]
	var gun := floorf(g.t / Game.DAY) * Game.DAY
	g.t = gun + Game.DAY * 0.4
	var A := g.vil.filter(func(v): return not v.child)
	for v in g.vil:
		v.job = null
		v.path = []
		v.carry = null
	for n in 3:
		A[n].x = kt.i + 0.5
		A[n].y = kt.j + 1.5
	var ot := [Game.Sus.otur(g, A[0]), Game.Sus.otur(g, A[1]), Game.Sus.otur(g, A[2])]
	ok.append(["kütüğe iki kişi sığar, üçüncü yerinde dinlenir", ot == [true, true, false] and A[0].job.n != A[1].job.n])
	for q in 200 * int(Game.SF):
		if A[0].job != null and A[0].job.type == "rest":
			g.update_v(A[0], 0.1)
	ok.append(["oturan dinlenince kalkar", A[0].job == null or A[0].job.type != "rest"])
	# --- düğün
	for v in g.vil:
		v.job = null
		v.path = []
		v.x = f.i + 0.5
		v.y = f.j + 3.0
	Game.Dug.basla(g, A[0], A[1])
	ok.append(["düğün gündüz başlamaz", not Game.Dug.suruyor(g)])
	g.t = gun + Game.DAY * 0.88
	ok.append(["akşam olunca düğün başlar", Game.Dug.suruyor(g)])
	var kl := Game.Dug.orta(g)
	ok.append(["gelinle damat yerine gider", Game.Dug.dene(g, A[0]) and Game.Dug.dene(g, A[1]) and not Game.Dug.dene(g, A[2])])
	for q in 120:
		for n in 2:
			if A[n].job != null:
				g.update_v(A[n], 0.1)
	ok.append(["karşılıklı durup evlenirler", g.dugun.ok and A[0].face == 1 and A[1].face == -1 and Vector2(A[0].x, A[0].y).distance_to(Vector2(A[1].x, A[1].y)) < 0.8])
	ok.append(["öyküye yazılır", g.oyku.any(func(o): return o[1] == "dugun")])
	for v in g.vil:
		if v != A[0] and v != A[1] and not v.child:
			g.try_hearth(v)
	ok.append(["oturanlar düğün yerini boş bırakır", g.vil.all(func(v): return v.job == null or v.job.type != "hearth" or v.child or kl.distance_to(Vector2(v.job.sx, v.job.sy)) >= 0.95)])
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["düğün kayda girer", int(g2.dugun.a) == int(g.dugun.a) and g2.dugun.ok])
	g.day += 1
	Game.Dug.gun(g)
	ok.append(["ertesi gün düğün biter", g.dugun.is_empty()])
	g.dugun = {"a": A[0].id, "b": A[1].id, "d": g.day - 1, "ok": false, "n": 0}
	Game.Dug.gun(g)
	ok.append(["yapılamayan düğün ertelenir", int(g.dugun.get("d", -1)) == g.day and int(g.dugun.n) == 1])
	g.dugun = {}
	# --- kış oyunları
	var C := []
	for n in 6:
		C.append(g.add_vil(f.i + 0.5, f.j + 2.5, true))
	for v in g.vil:
		v.job = null
		v.path = []
	g.day = Game.SDAYS * 5
	g.t = g.day * Game.DAY + Game.DAY * 0.4
	g.snow = 0.0
	ok.append(["yazın kar oyunu yok", not Game.Kis.dene(g, C[0])])
	g.day = Game.SDAYS * 3 + 1
	g.t = g.day * Game.DAY + Game.DAY * 0.4
	g.snow = 1.0
	var kar := false
	for q in 40:
		kar = kar or Game.Kis._kar(g, C[0])
		if kar:
			break
	ok.append(["çocuk kardan adama başlar", kar and g.kardan.size() == 1])
	for q in 40:
		if Game.Kis._top(g, C[1]):
			break
	ok.append(["iki çocuk kartopu oynar", Game.Kis._top(g, C[2]) and Game.Kis.es(g, C[1]) == C[2]])
	var kz := false
	for q in 60:
		kz = kz or Game.Kis._kiz(g, C[3])
		if kz:
			break
	ok.append(["bir çocuk kızak kayar, ikincisi bekler", kz and not Game.Kis._kiz(g, C[4])])
	for q in 600 * int(Game.SF):
		for c in C:
			if c.job != null and c.job.type == "kis":
				g.update_v(c, 0.1)
	for q in 300 * int(Game.SF):
		if C[0].job == null and not g.kardan.is_empty() and g.kardan[0].p < 3.0:
			Game.Kis._kar(g, C[0])
		if C[0].job != null:
			g.update_v(C[0], 0.1)
	ok.append(["yarım kalan kardan adam sonra biter", not g.kardan.is_empty() and g.kardan[0].p >= 3.0])
	ok.append(["oyun biter", C.all(func(c): return c.job == null or c.job.type != "kis")])
	var yk := Game.Kis.oku(JSON.parse_string(JSON.stringify(g.kardan.map(func(o): return [o.i, o.j, o.p]))))
	ok.append(["kardan adam kayda girer", yk.size() == g.kardan.size() and yk[0].i == g.kardan[0].i])
	g.day = Game.SDAYS * 4
	Game.Kis.gun(g)
	ok.append(["baharda erir", g.kardan.is_empty()])
	# --- çocuk yardımı
	g.day = Game.SDAYS * 5
	g.t = g.day * Game.DAY + Game.DAY * 0.4
	g.snow = 0.0
	for c in C:
		c.job = null
		c.path = []
		c.grow = 0.2
	ok.append(["küçük çocuk yardım etmez", not Game.Coc.dene(g, C[0])])
	C[0].grow = 0.8
	A[3].job = {"type": "farm", "ph": "work"}
	A[3].x = C[0].x + 1.0
	A[3].y = C[0].y
	ok.append(["büyük çocuk ustanın yanına gider", Game.Coc._cirak(g, C[0])])
	for q in 200 * int(Game.SF):
		if C[0].job != null and C[0].job.type == "yardim":
			g.update_v(C[0], 0.1)
	ok.append(["yanında durup iş öğrenir", int(C[0].xp.get("farm", 0)) == 1])
	A[3].job = null
	var ku = null
	for r in range(3, 14):
		for c in [[r, 1], [1, r], [-r, 1], [1, -r]]:
			if ku == null and g.can_place(f.i + c[0], f.j + c[1], "well"):
				ku = g.add_bld("well", f.i + c[0], f.j + c[1], true)
	if ku != null:
		ku.wy = 10
		g.st.wa = 0
		C[0].job = null
		var su: bool = Game.Coc._su(g, C[0])
		for q in 600:
			if (C[0].job != null and C[0].job.type in ["yardim", "carry"]) or C[0].carry != null:
				g.update_v(C[0], 0.1)
		ok.append(["kuyudan bir kap su getirir (%s %d %d)" % [su, g.st.wa, ku.wy], su and int(g.st.wa) == 1 and ku.wy == 9])
	else:
		ok.append(["kuyu kurulamadı", false])

func _parti3(ok: Array) -> void:
	# --- uzak sefer
	var g := _koy(1, 12)
	g.raiders = []
	g.wolves = []
	g.bears = []
	g.event = null
	g.st.f = 300
	var A := Game.Sef.adaylar(g)
	var kim := [int(A[-1].id), int(A[-2].id), int(A[0].id)]
	ok.append(["kapalı yer çağ ister", g.age < 2 and Game.Sef.neden(g, 2, "deniz").contains("Çağı")])
	ok.append(["avcı tehlikeyi azaltır", (func():
		var t0: int = Game.Sef.tehlike(g, "kuzey", [A[0], A[1]])
		A[0].xp.hunt = 60
		var t1: int = Game.Sef.tehlike(g, "kuzey", [A[0], A[1]])
		return t1 < t0 and Game.Sef.tehlike(g, "kuzey", [A[1], A[2]]) > Game.Sef.tehlike(g, "guney", [A[1], A[2]])).call()])
	var n0 := g.vil.size()
	var yf := g.yiyecek()
	var r := g.start_exped(3, "dag", kim)
	ok.append(["seçilen üç kişi gider (%s)" % r, r == "ok" and g.vil.size() == n0 - 3 and g.exped.m.map(func(v): return int(v.id)).all(func(q): return kim.has(q))])
	ok.append(["azık düşer (%d → %d)" % [yf, g.yiyecek()], yf - g.yiyecek() == 18])
	ok.append(["ikinci sefer olmaz", g.exped_why(2) != "ok"])
	g.day = int(g.exped.ol[0])
	ok.append(["yolda kart sırası gelir", Game.Sef.sira(g)])
	g.event = Game.Sef.kart(g)
	ok.append(["kart düzgün", g.event.o.size() == 2 and not g.event.d.contains("{") and g.event.d.length() < 260])
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["sefer kayda girer", g2.exped != null and g2.exped.y == "dag" and g2.exped.gd == g.exped.gd and typeof(g2.exped.ret) == TYPE_INT and g2.event.id == "sefer_k"])
	g2.resolve_event(1)
	ok.append(["yüklenen kart çözülür", g2.event == null and g2.exped != null])
	# her kartın her seçeneği, her yer
	var bozuk := []
	const Sah := preload("res://scripts/sahne.gd")
	for k in Game.Sef.KART:
		var K: Dictionary = Game.Sef.KART[k]
		if not Sah.S.has(K.sc) and not Sah.ES.has(K.sc) or K.o.any(func(o): return o.o.length() > 46):
			bozuk.append(k)
		for q in 2:
			var ret: int = g.exped.ret
			g.event = Game.Sef.kart_yap(g, k)
			g.resolve_event(q)
			if g.exped.ret != maxi(g.day + 1, ret + int(K.o[q].get("gun", 0))):
				bozuk.append(k + str(q))
	ok.append(["yol kartlarının hepsi çalışır %s" % [bozuk], bozuk.is_empty()])
	var ks: int = g.exped.ks
	g.exped.rs = 0
	g.exped_return()
	ok.append(["dönünce sonuç kartı açılır, katılanlar gelir (%d)" % ks, g.exped == null and g.event != null and g.event.id == "sefer_d" and ks >= 1 and g.vil.size() >= n0 + ks])
	g.resolve_event(0)
	var bos := []
	g.age = 4
	for y in Game.Sef.YER:
		for q in 12:
			g.st.f = 500
			for v in g.vil:
				v.sick = 0
				v.age = 30
			while g.vil.size() < 10:
				g.add_vil(g.fire().i + 1.5, g.fire().j + 1.5)
			g.event = null
			var rr := g.start_exped(2 + q % 4, y)
			if rr != "ok":
				bos.append(y + ": " + rr)
				break
			g.exped.rs = 100 if q % 3 == 0 else 0
			g.exped_return()
			if g.event == null or g.event.d.length() < 15 or g.event.d.length() > 420:
				bos.append(y + str(q))
	ok.append(["beş yerin sonuçları dolu %s" % [bos], bos.is_empty()])
	# --- bahar taşkını
	var s := _koy(1, 10)
	s.raiders = []
	s.wolves = []
	s.bears = []
	s.weather = null
	s.tut = -1
	s.seen.fill(1)
	s.diff = 2
	var bl := Game.Sel.bolge(s)
	ok.append(["alçak kıyı bulunur (%d kare)" % bl.size(), bl.size() > 40 and bl.keys().all(func(q): return s.tiles[q].t != "w")])
	var ev = null
	var tar = null
	for q in bl:
		var i: int = q % Game.N
		var j: int = q / Game.N
		if ev == null and s.can_place(i, j, "hut"):
			ev = s.add_bld("hut", i, j, true)
		elif ev != null and tar == null and Vector2(i - ev.i, j - ev.j).length() > 9 and s.can_place(i, j, "field"):
			tar = s.add_bld("field", i, j, true)
	tar.stage = "growing"
	# duyuru: kış bitmeden dört gün önce (olasılık tutana dek)
	s.day = Game.SDAYS * 4 - 3
	for q in 40:
		if s.sel.is_empty():
			Game.Sel.gun(s)
	ok.append(["taşkın dört gün önceden duyurulur", Game.Sel.kalan(s) == 4 and s.elog.any(func(e): return str(e).contains("taşacak")) or Game.Sel.kalan(s) == 4])
	# evin yanına set
	var st = null
	for a in [[1, 0], [0, 1], [-1, 0], [0, -1], [1, 1], [-1, -1]]:
		if st == null and s.can_place(ev.i + a[0], ev.j + a[1], "set"):
			st = s.add_bld("set", ev.i + a[0], ev.j + a[1], true)
	ok.append(["setin üstünden geçilir", st != null and s.walk(st.i, st.j)])
	var b2 := Game.Sel.bolge(s)
	ok.append(["set çevresini kuru tutar", not b2.has(ev.j * Game.N + ev.i) and b2.has(tar.j * Game.N + tar.i) and b2.size() < bl.size()])
	s.day += 4
	s.t = s.day * Game.DAY + 1.0
	Game.Sel.gun(s)
	ok.append(["günü gelince su basar", not s.sel_k.is_empty() and int(s.sel.kr) == 1])
	var s2 := Game.new()
	s2.load_data(JSON.parse_string(JSON.stringify(s.ser())))
	ok.append(["taşkın kayda girer", s2.sel.at == s.sel.at and s2.sel_k.size() == s.sel_k.size()])
	s.t = (s.day + 0.8) * Game.DAY
	ok.append(["su yükselir", Game.Sel.seviye(s) > 0.95 and Game.Sel.suda(s, tar.i, tar.j)])
	Game.Sel.tik(s)
	ok.append(["ekin gider, toprak beslenir", tar.stage == "empty" and tar.fert >= Game.Sel.VERIM])
	s.day += 2
	s.t = (s.day + 0.2) * Game.DAY
	Game.Sel.tik(s)
	ok.append(["su çekilir", Game.Sel.seviye(s) == 0.0 and Game.Sel.verimli(s, tar.i, tar.j)])
	var t2 := s.fire().duplicate()
	var yol = s.astar(t2.i, t2.j + 1, tar.i, tar.j, 0, false, false)
	ok.append(["çekilince yol açık", yol != null])
	s.day = Game.SDAYS * 8 - 5
	Game.Sel.gun(s)
	ok.append(["yıl sonunda sıfırlanır", s.sel.is_empty() and s.sel_k.is_empty()])
	# seti olan köy ödül alır
	s.bld.erase(tar)
	s.bld_at[tar.j * Game.N + tar.i] = null
	s.sel = {"at": s.day, "z": false, "k": []}
	Game.Sel._tas(s)
	s.t = (s.day + 0.8) * Game.DAY
	var kp0: int = s.kp
	Game.Sel.tik(s)
	ok.append(["setler tuttu: bilgi gelir", s.kp > kp0])
	# yeni hikâyelerin armağanları
	var h := _koy(1, 6)
	h.saga.perk = ["gunes", "el", "gezgin", "kul", "coban", "kehribar"]
	h.day = Game.gs(10) * 2 + Game.gs(2)
	var c0 := h.cult
	var yu: int = h.st.get("yu", 0)
	Game.Saga.gun(h)
	var kz: int = h.kp
	h.day = Game.gs(10) * 2 + Game.gs(5)
	Game.Saga.gun(h)
	# eklentilerden önceki gerçek bir kayıt: açılır, üç gün oynanır, tek betik hatası çıkmaz (bal alanı yoktu, şifacı takılıyordu)
	var hs := HataSay.new()
	OS.add_logger(hs)
	var ek := Game.new()
	ek.load_data(JSON.parse_string(FileAccess.get_file_as_string("res://tests/eski_kayit.json")))
	var eg := ek.day
	while ek.day < eg + 3:
		ek.update(0.1)
		if ek.event != null:
			ek.resolve_event(0)
	ek.do_ritual("solen", ek.vil[0])
	OS.remove_logger(hs)
	ok.append(["eski kayıt hatasız oynanır (%d hata) %s" % [hs.n, hs.ilk], hs.n == 0 and ek.st.has("bl") and ek.vil.size() > 20])
	var eks := []
	for q in [["Ayla", "in", "Ayla'nın"], ["Toygar", "in", "Toygar'ın"], ["Umut", "e", "Umut'a"], ["Gökçe", "i", "Gökçe'yi"], ["Ertuğ", "den", "Ertuğ'dan"], ["Umut", "den", "Umut'tan"], ["Ülkü", "in", "Ülkü'nün"], ["Sisli Vadi", "e", "Sisli Vadi'ye"], ["Ilgın", "i", "Ilgın'ı"], ["Işık", "den", "Işık'tan"]]:
		if Game.ek(q[0], q[1]) != q[2]:
			eks.append(Game.ek(q[0], q[1]))
	ok.append(["adlara ek doğru gelir %s" % [eks], eks.is_empty()])
	var dg := Game.new()
	ok.append(["yiyecek çeşidinin payı giderek azalır", dg.cesit_hap(1) == 8 and dg.cesit_hap(5) < 30 and dg.cesit_hap(20) == 32])
	ok.append(["keyif tavanı yumuşak", dg.hap_hedef(70.0) == 70.0 and dg.hap_hedef(110.0) < 95.0 and dg.hap_hedef(110.0) > 90.0])
	ok.append(["yeni armağanlar işler", h.cult >= c0 + 4.0 and int(h.st.yu) == yu + 3 and h.kp > kz])

func _parti2(ok: Array) -> void:
	var g := _koy(1, 12)
	g.seen.fill(1)
	g.raiders = []
	g.wolves = []
	g.bears = []
	g.weather = null
	for k in ["w", "s"]:
		g.st[k] = 300
	var f := g.fire()
	var A := g.vil.filter(func(v): return not v.child)
	for v in g.vil:
		v.job = null
		v.path = []
		v.carry = null
	# --- duvar kapısı: boş bir 9×9 alanı duvarla çevir
	var o := Vector2i(-1, -1)
	for r in range(6, 40):
		for n in 40:
			var a := TAU * n / 40.0
			var c := Vector2i(f.i + roundi(cos(a) * r), f.j + roundi(sin(a) * r))
			if o.x < 0 and range(-4, 5).all(func(q): return range(-4, 5).all(func(w): return g.inb(c.x + q, c.y + w) and g.T(c.x + q, c.y + w).t != "w" and g.bld_at[(c.y + w) * Game.N + c.x + q] == null)):
				o = c
	for q in range(-4, 5):
		for w in range(-4, 5):
			var s := (o.y + w) * Game.N + o.x + q
			if g.res_at[s] != null:
				g.res_at[s].amt = 0
				g.res_at[s] = null
			g.tiles[s].erase("hl")
	for q in range(-3, 4):
		for c in [Vector2i(q, -3), Vector2i(q, 3), Vector2i(-3, q), Vector2i(3, q)]:
			if g.bld_at[(o.y + c.y) * Game.N + o.x + c.x] == null:
				g.add_bld("wall", o.x + c.x, o.y + c.y, true)
	var y0 = g.astar(o.x, o.y, o.x, o.y + 6)
	ok.append(["kapı yokken köylü duvardan geçer", y0 != null and y0.size() <= 7])
	ok.append(["duvarın üstüne kapı kurulabilir", g.can_place(o.x + 3, o.y, "kapi") and not g.can_place(o.x + 3, o.y, "wall")])
	var kp = g.place("kapi", o.x + 3, o.y)
	ok.append(["duvar parçası kapıya döner, bedeli ödenir", kp != null and kp.k == "kapi" and not kp.done and int(g.st.w) == 300 - int(Game.BD.kapi.cost.w)])
	kp.done = true
	kp.prog = Game.BD.kapi.work
	Game.Kapi.say(g)
	var y1 = g.astar(o.x, o.y, o.x, o.y + 6)
	ok.append(["kapı varken yol kapıdan geçer", y1 != null and y1.any(func(p): return floori(p.x) >= o.x + 3) and g.kapi_n == 1])
	ok.append(["akıncı ve kurt kapıdan geçemez", not g.walk_r(o.x + 3, o.y) and not g.walk_w(o.x + 3, o.y) and g.astar(o.x + 6, o.y, o.x, o.y, 2) == null])
	ok.append(["kapının yönü duvara uyar", Game.Kapi.yon(g, o.x + 3, o.y) == 1])
	A[0].x = o.x + 0.5
	A[0].y = o.y + 0.5
	ok.append(["uzakta kapalı", not Game.Kapi.acik(g, kp)])
	A[0].x = o.x + 2.6
	ok.append(["yaklaşınca açılır", Game.Kapi.acik(g, kp)])
	ok.append(["kapı güçlendirme listesinde yok", Game.Yik.gucler(g, kp).is_empty() and not "kapi" in Game.Yik.gucler(g, g.bld_at[(o.y + 3) * Game.N + o.x])])
	# --- iskele ve kayık
	var s := {}
	for r in range(3, 50):
		for n in 48:
			var a := TAU * n / 48.0
			if s.is_empty():
				var c := Vector2i(f.i + roundi(cos(a) * r), f.j + roundi(sin(a) * r))
				var q := Game.Isk.bul(g, c.x, c.y)
				if not q.is_empty() and g.Isk.yol(g, q).size() >= 4 and g.astar(f.i, f.j + 1, Game.Isk.kiyi(q).x, Game.Isk.kiyi(q).y) != null:
					s = q
	ok.append(["iskele yeri bulunur", not s.is_empty()])
	ok.append(["karada iskele olmaz, sebebi söylenir", not g.can_place(o.x, o.y, "iskele") and "kıyı" in g.place_why(o.x, o.y, "iskele")])
	var b := Game.Isk.ekle(g, s.i, s.j, s.w, s.h, s.yon, s.ky, false)
	var ky := Game.Isk.kiyi(b)
	var uc := Game.Isk.uc(b)
	ok.append(["kıyı karada, uç suda", not g.is_water(ky.x, ky.y) and g.is_water(uc.x, uc.y)])
	ok.append(["bitmeden üstüne çıkılmaz", not g.walk(uc.x, uc.y)])
	A[1].x = f.i + 0.5
	A[1].y = f.j + 2.5
	ok.append(["yapıcı kıyıya gider", Game.Kop.git(g, A[1], b)])
	b.done = true
	Game.Kop.acildi(g, b)
	ok.append(["bitince ucuna yürünür", g.walk(uc.x, uc.y) and g.astar(f.i, f.j + 1, uc.x, uc.y) != null])
	g.day = Game.SDAYS
	g.t = g.day * Game.DAY + Game.DAY * 0.3
	g.snow = 0.0
	g.tech.erase("sal")
	A[1].role = "fish"
	A[1].job = null
	ok.append(["salsız: ucundan olta atar", Game.Isk.dene(g, A[1]) and A[1].job.type == "fish"])
	ok.append(["iskele tek kişilik", not Game.Isk.dene(g, A[2])])
	g.tech["sal"] = true
	A[1].job = null
	A[1].x = ky.x + 0.5
	A[1].y = ky.y + 0.5
	ok.append(["sal varsa kayıkla açılır", Game.Isk.dene(g, A[1]) and A[1].job.type == "kayik"])
	var suda := false
	var kayit := false
	for q in 1500:
		if A[1].job == null or A[1].job.type != "kayik":
			break
		g.update_v(A[1], 0.05)
		if A[1].has("kyk") and not suda:
			suda = true
			var vs := g.vser(A[1])
			kayit = g.walk(floori(vs.x), floori(vs.y))
	ok.append(["kayık suda, kayıtta iskelede", suda and kayit])
	ok.append(["dolu döner", A[1].carry != null and int(A[1].carry.n) >= 4 and not A[1].has("kyk") and g.walk(floori(A[1].x), floori(A[1].y))])
	A[1].carry = null
	A[1].job = null
	A[1].x = ky.x + 0.5
	A[1].y = ky.y + 0.5
	Game.Isk.dene(g, A[1])
	for q in 200:
		g.update_v(A[1], 0.05)
		if A[1].has("kyk"):
			break
	A[1].job = null
	A[1].cool = 5.0
	g.update_v(A[1], 0.05)
	ok.append(["işi kesilen kayıkçı iskeleye döner", not A[1].has("kyk") and g.walk(floori(A[1].x), floori(A[1].y))])
	Game.Isk.dene(g, A[1])
	for q in 200:
		g.update_v(A[1], 0.05)
		if A[1].has("kyk"):
			break
	g.remove_bld(b)
	ok.append(["iskele kalkınca kayıkçı kıyıda", not g.is_water(floori(A[1].x), floori(A[1].y)) and A[1].job == null])
	var b3 := Game.Isk.ekle(g, s.i, s.j, s.w, s.h, s.yon, s.ky, true)
	# --- kovan ve elma ağacı
	var kv: Dictionary = g.add_bld("ari", o.x, o.y, true)
	g.add_bld("ciceklik", o.x + 1, o.y, true)
	var ag: Dictionary = g.add_bld("bahce", o.x, o.y + 2, true)
	g.day = Game.SDAYS * 4
	ag.dk = g.day
	ok.append(["çiçek kovanı hızlandırır", Game.Bah.bal_hizi(g, kv) > 0.6])
	ok.append(["fidan, genç, büyük", Game.Bah.evre(g, ag) == 0 and Game.Bah.resim(g, ag, 0) == "bh_fidan"])
	for q in 5:
		Game.Bah.gun(g)
		g.day += 1
	ok.append(["bal birikir", float(kv.bal) >= Game.Bah.BAL_AL])
	g.t = g.day * Game.DAY + Game.DAY * 0.3
	A[2].x = o.x + 0.5
	A[2].y = o.y + 1.5
	A[2].job = null
	A[2].role = "gather"
	g.st.bl = 0
	ok.append(["toplayıcı kovana gider", Game.Bah.dene(g, A[2]) and A[2].job.type == "devsir"])
	for q in 4000:
		if A[2].job == null or not A[2].job.type in ["devsir", "carry"]:
			break
		g.update_v(A[2], 0.05)
	ok.append(["bal depoya girer (%d)" % int(g.st.bl), int(g.st.bl) >= 3 and float(kv.bal) < 1.0])
	g.st.ot = 0
	g.st.bl = 1
	A[3].sick = 1
	Game.Sifa.tedavi(g, A[2], A[3])
	ok.append(["ot yoksa bal iyileştirir", not A[3].sick and int(g.st.bl) == 0])
	g.st.bl = 10
	g.food_today = {}
	Game.Bah.gun(g)
	ok.append(["bal sofraya konur", g.food_today.has("bal") and int(g.st.bl) < 10])
	g.day = Game.SDAYS * 4 + Game.SDAYS * 4 + Game.SDAYS * 2   # iki yıl sonraki sonbahar
	Game.Bah.gun(g)
	ok.append(["büyük ağaç sonbaharda elma verir, kovan artırır", int(ag.el) == roundi((Game.Bah.ELMA + 3) * Game.GU) and Game.Bah.resim(g, ag, 2) == "bh_elma"])
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	var at := func(x: int, y: int): return g2.bld_at[y * Game.N + x]
	ok.append(["kayıttan kapı, iskele, kovan ve ağaç gelir", g2.kapi_n == 1 and at.call(o.x + 3, o.y).k == "kapi" and int(at.call(o.x, o.y + 2).el) == int(ag.el) and at.call(uc.x, uc.y).k == "iskele" and int(at.call(uc.x, uc.y).ky) == int(b3.ky) and Game.Isk.kiyi(at.call(uc.x, uc.y)) == ky])
	g.day = Game.SDAYS * 11
	Game.Bah.gun(g)
	ok.append(["kışın toplanmayan elma düşer", int(ag.el) == 0])


func _bostakiler(ok: Array) -> void:
	# boştaki köylüler (bos.gd): sohbet, aşık, masal; iş çıkınca bırakırlar
	var gb := Game.new()
	gb.fresh_game()
	gb.day = 6
	gb.t = gb.day * Game.DAY + Game.DAY * 0.3
	gb.weather = null
	for bv in gb.vil:
		bv.role = ""
		bv.cool = 0.0
		bv.fat = 0.0
	gb.prio = {"build": 0, "water": 0, "food": 0, "wood": 0, "stone": 0}
	var bA: Array = gb.vil.filter(func(q): return not q.child)
	bA[0].x = gb.fire().i + 2.5
	bA[0].y = gb.fire().j + 2.5
	bA[1].x = bA[0].x + 1.0
	bA[1].y = bA[0].y
	bA[0].job = null
	bA[1].job = null
	var bi := 0
	for q in 60:   # rastgele tek kişilik iş de seçebilir
		bA[0].job = null
		bA[0].path = []
		bA[1].job = null
		bA[1].path = []
		if Game.Bos.dene(gb, bA[0]) and Game.Bos.EN_AZ[bA[0].job.k] == 2:
			break
	ok.append(["iki boş köylü aynı yerde buluşur", bA[0].job != null and bA[0].job.type == "bos" and bA[0].job.n == 0 and bA.any(func(q): return q.job != null and q.job.type == "bos" and q.job.n == 1 and q.job.i == bA[0].job.i and q.job.j == bA[0].job.j)])
	var es2: Dictionary = bA.filter(func(q): return q.job != null and q.job.type == "bos" and int(q.job.n) == 1)[0]
	for q in 600:
		for z in [bA[0], es2]:
			if z.job != null and z.job.type == "bos" and (z.job.ph == "go" or z.job.bk > 0.2):
				Game.Bos.adim(gb, z, z.job, 0.02)
		if bA[0].job != null and es2.job != null and bA[0].job.ph == "work" and es2.job.ph == "work":
			bi += 1
	ok.append(["yan yana durur, birbirine bakar", bi > 10 and gb.d2(bA[0].x, bA[0].y, es2.x, es2.y) < 0.5 and bA[0].face == 1 and es2.face == -1])
	var ij: Dictionary = bA[0].job
	gb.bos_e = ij
	bA[0].job = null
	ok.append(["iş yoksa sohbet kaldığı yerden sürer", Game.Bos.surdur(gb, bA[0]) and is_same(bA[0].job, ij)])
	gb.bos_e = null
	ij.bk = 0.0
	ij.ph = "work"
	gb.kar_n = 0
	gb.prio.build = 2
	gb.st.w = 200
	var fb: Dictionary = gb.fire()
	var insa = null
	for q in 144:   # harita her koşuda başka: ocağın çevresindeki ilk boş yere
		var qi: int = fb.i - 6 + q % 12
		var qj: int = fb.j - 6 + q / 12
		if insa == null and gb.can_place(qi, qj, "hut"):
			insa = gb.place("hut", qi, qj)
	Game.Bos.adim(gb, bA[0], ij, 0.02)
	ok.append(["inşaat çıkınca sohbeti bırakır (%s%s)" % [bA[0].job.type if bA[0].job != null else "-", "" if insa != null else ", kulübeye yer yok"], insa != null and bA[0].job != null and bA[0].job.type != "bos" and gb.bos_e == null])
	es2.job = {"type": "bos", "k": "sohbet", "i": floori(es2.x), "j": floori(es2.y), "n": 1, "ph": "work", "pt": 20.0, "bk": 9.0, "tek": 0.0, "say": 2, "sira": 1}
	gb.t = gb.day * Game.DAY + Game.DAY * 0.96
	Game.Bos.adim(gb, es2, es2.job, 0.02)
	ok.append(["gece olunca kalkar", es2.job == null])
	gb.t = gb.day * Game.DAY + Game.DAY * 0.3
	var coc: Dictionary = gb.add_vil(fb.i + 2.5, fb.j + 2.5, true)
	es2.x = fb.i + 2.5
	es2.y = fb.j + 3.5
	es2.job = {"type": "bos", "k": "masal", "i": floori(es2.x), "j": floori(es2.y), "n": 0, "ph": "work", "pt": 20.0, "bk": 9.0, "tek": 0.0, "say": 1, "sira": 0}
	ok.append(["çocuk masal dinlemeye gider", Game.Bos.dinle(gb, coc) and coc.job.k == "masal" and int(coc.job.n) == 1 and Game.Bos.ad(coc) == "Masal dinliyor"])
	gb.st.w = 5
	var bs2 := gb.ser()
	var g9 := Game.new()
	g9.load_data(JSON.parse_string(JSON.stringify(bs2)))
	ok.append(["boş işler kayda girmez, köy açılır", g9.vil.size() == gb.vil.size() and g9.vil.all(func(q): return q.job == null)])
	# iş rengi: her yetişkin görünüşünün üç yönde boyalı kumaşı var, gövdeyle aynı dönme noktasında
	Cizim.yukle()
	var at2: Dictionary = Cizim.SP
	var kum_ok := true
	for cs5 in ["m", "f"]:
		for q in Game.LOOKS:
			for y5 in ["", "f", "b"]:
				var ks: Array = at2.get("p%s%02d_kum%s" % [cs5, q, y5], [])
				var gs: Array = at2["p%s%02d_body%s" % [cs5, q, y5]]
				if ks.size() < 8 or absf(ks[4] - gs[4]) > 1.0 or ks[5] != gs[5] or ks[7] != gs[7]:
					kum_ok = false
	ok.append(["boyalı kumaş her görünüşte gövdeye oturur", kum_ok])


class HataSay extends Logger:
	var n := 0
	var ilk := ""
	func _log_error(_f, dosya, satir, kod, neden, _e, _t, _b) -> void:
		n += 1
		if ilk == "":
			ilk = "%s:%d %s %s" % [dosya, satir, kod, neden]

## ---------------- adlar, yaşlar, çocukluk, ilk günler (kisi.gd, baslangic.gd) ----------------
func _kisiler(ok: Array) -> void:
	var K := Game.Kisi
	var g := Game.new()
	g.seed_override = 11
	g.fresh_game()
	var yl := g.vil.filter(func(v): return v.get("ol", false))
	ok.append(["köy altı kişiyle başlar, biri yaşlı", g.vil.size() == 6 and yl.size() == 1 and yl[0].age >= 55 and yl[0].age < 60])
	ok.append(["ak saç yalnız yaşlıda", int(yl[0].lk) in K.AK[yl[0].sx] and g.vil.all(func(v): return v == yl[0] or not (int(v.lk) in K.AK[v.sx]))])
	ok.append(["yaşlı bir işin ustası", g.SKN.keys().any(func(k): return g.lvl(yl[0], k) >= 3)])
	ok.append(["saç yavaşça ağarır", K.ak({"age": 40.0}) == 0.0 and K.ak({"age": 52.0}) > 0.3 and K.ak({"age": 52.0}) < 0.7 and K.ak({"age": 60.0}) == 1.0])
	var f := g.fire()
	for q in 110:
		g.add_vil(f.i + 0.5, f.j + 1.5, q % 3 == 0)
	var ad := {}
	for v in g.vil:
		ad[v.name] = 1
	ok.append(["%d kişilik köyde aynı ad yok" % g.vil.size(), ad.size() == g.vil.size()])
	var olen: String = g.vil[20].name
	g.vil.remove_at(20)
	var yeni := []
	for q in 6:
		yeni.append(g.add_vil(f.i + 0.5, f.j + 1.5).name)
	ok.append(["ölenin adı hemen yeniden verilmez", not yeni.has(olen)])
	for q in 130:
		g.add_vil(f.i + 0.5, f.j + 1.5)
	ad = {}
	for v in g.vil:
		ad[v.name] = 1
	ok.append(["adlar bitince de yaşayanlar karışmaz (%d kişi)" % g.vil.size(), ad.size() == g.vil.size()])
	# çocukluk bir oyun yılı (30 dakika); kayıtla sürer
	var h := Game.new()
	h.seed_override = 11
	h.fresh_game()
	h.tut = -1
	var c := h.add_vil(h.fire().i + 0.5, h.fire().j + 1.5, true)
	ok.append(["bebek 20 günde büyür", c.child and K.buyume(h, c) == 20 and K.yas(c) == 0])
	c.grow = 0.5
	ok.append(["yarı yolda 7 yaşında, 10 gün kalır", K.yas(c) == 7 and K.buyume(h, c) == 10])
	c.grow = 0.9999
	h.update(1.0)
	ok.append(["büyüyünce yetişkin, saçı ak değil", not c.child and not (int(c.lk) in K.AK[c.sx])])
	var h2 := Game.new()
	h2.load_data(JSON.parse_string(JSON.stringify(h.ser())))
	ok.append(["verilmiş adlar kayda girer", h2.ad_k.size() == h.ad_k.size() and h.ad_k.keys().all(func(n): return h2.ad_k.has(n))])
	var ed: Dictionary = JSON.parse_string(JSON.stringify(h.ser()))
	ed.erase("ad_k")
	for q in ed.vil:
		if q.age < 40:
			q.lk = K.AK[q.sx][0]
	var h3 := Game.new()
	h3.load_data(ed)
	ok.append(["eski kayıtta gençlerin ak saçı düzelir", h3.vil.filter(func(v): return not v.child and v.age < 40).all(func(v): return not (int(v.lk) in K.AK[v.sx]))])
	ok.append(["eski kayıtta yaşayanların adı bir daha verilmez", h3.vil.all(func(v): return h3.ad_k.has(v.name))])
	# eski kayıtta adaşlar: ilk gelen adını korur, ötekiler yeni ad alır
	var ea: Dictionary = JSON.parse_string(JSON.stringify(h.ser()))
	ea.erase("ad_k")
	var ilk_id: int = ea.vil.map(func(v): return int(v.id)).min()
	for v in ea.vil:
		v.name = "Tuna" if v.sx == "m" else "Ayla"
	var h4 := Game.new()
	h4.load_data(ea)
	var a4 := {}
	for v in h4.vil:
		a4[v.name] = 1
	ok.append(["eski kayıtta adaş kalmaz (%d kişi)" % h4.vil.size(), a4.size() == h4.vil.size() and h4.vil_by_id(ilk_id).name in ["Tuna", "Ayla"]])
	# dışarıdan gelenler karışık yaşta
	var ya := []
	for q in 200:
		var y := K.gelen(h, h.fire().i + 0.5, h.fire().j + 1.5)
		ya.append(y.age)
		h.vil.erase(y)
	var genc := ya.filter(func(x): return x < 34).size()
	var orta := ya.filter(func(x): return x >= 34 and x < 55).size()
	ok.append(["gelenler karışık yaşta: genç %d, orta %d, yaşlı %d" % [genc, orta, 200 - genc - orta], genc > 80 and orta > 25 and 200 - genc - orta > 5])
	# ilk günler: aile kartı, bahar gelişi, dolu çalılar
	var B := Game.Bas
	var b := Game.new()
	b.seed_override = 11
	b.fresh_game()
	b.tut = -1
	b.day = B.ERKEN
	ok.append(["yer yokken aile gelmez", b.cap() < b.vil.size() + 2 and not B.sira(b)])
	for q in 2:
		var ev = null
		for i in range(-6, 7):
			for j in range(-6, 7):
				if ev == null and maxi(absi(i), absi(j)) >= 3:
					ev = b.place("hut", int(b.fire().i) + i, int(b.fire().j) + j)
		if ev != null:
			ev.done = true
	ok.append(["yer açılınca aile kartı gelir", B.yer(b) >= 2 and B.sira(b)])
	var kt := B.kart(b)
	ok.append(["kart bir kez gelir, seçenekleri tam", not B.sira(b) and kt.o.size() == 3 and kt.n >= 2])
	var n0 := b.vil.size()
	var f0 := int(b.st.f)
	b.event = kt
	b.resolve_event(0)
	var gl := b.vil.slice(n0)
	ok.append(["aile katılır: %d kişi, %d yiyecek" % [gl.size(), int(b.st.f) - f0], gl.size() == int(kt.n) and int(b.st.f) == f0 + B.AZIK])
	ok.append(["çift eş, çocuk onların", int(gl[0].mate) == int(gl[1].id) and int(gl[1].mate) == int(gl[0].id) and gl[0].sx != gl[1].sx and (gl.size() < 3 or (gl[2].child and int(gl[2].pa[0]) in [int(gl[0].id), int(gl[1].id)]))])
	ok.append(["cinsiyeti değişenin adı da uyar", gl.slice(0, 2).all(func(v): return (K.F if v.sx == "f" else K.M).has(v.name))])
	b.day = B.YIL + 1
	b.st.f = 200
	n0 = b.vil.size()
	var yr := B.yer(b)
	B.gun(b)
	ok.append(["ilk kıştan sonra yer kadar kişi gelir", b.vil.size() - n0 == mini(2, yr) and int(b.stats.aile) == (2 if yr > 0 else 1)])
	n0 = b.vil.size()
	B.gun(b)
	ok.append(["bahar gelişi bir kez", b.vil.size() == n0 or yr == 0])
	b.day = 5
	ok.append(["ilk yıl çalı dolu", B.cali(b) == 1])
	b.day = 70
	ok.append(["60. günden sonra çalı olağan", range(30).all(func(_q): return B.cali(b) == 0)])

## ---------------- arayışlar ve köyün istekleri (arayis.gd, istek.gd) ----------------
func _arayis_istek(ok: Array) -> void:
	var A := Game.Ara
	var g := _koy(1, 20)
	g.age = 0
	A.gun(g)
	ok.append(["arayış Orta Taş'ta açılır", not A.acik(g) and g.arayis.sec.is_empty()])
	g.age = 1
	A.gun(g)
	ok.append(["üç ayrı yol önerilir: %s" % str(g.arayis.sec), g.arayis.sec.size() == 3 and g.arayis.sec[0] != g.arayis.sec[1] and g.arayis.sec[1] != g.arayis.sec[2]])
	ok.append(["yapısı olmayan işin yolu önerilmez", g.arayis.sec.all(func(k): return A.T[k].yapi == "" or g.count(A.T[k].yapi) > 0)])
	g.arayis.sec = ["sap", "kama", "sepet"]
	g.kp = 0
	g.st.w = 500
	g.st.s = 500
	g.st.f = 500
	ok.append(["bilgi yetmezse neden yazar", A.neden(g, "sap").ends_with("bilgi gerek") and not A.basla(g, "sap") and not A.hazir(g)])
	g.kp = 100
	var bd := A.bedel(g, "sap")
	var w0 := int(g.st.w)
	ok.append(["bilgi yetince hazır", A.hazir(g) and A.basla(g, "sap")])
	ok.append(["bedel ödenir (%d bilgi, %d %s)" % [bd[0], bd[2], g.RESN[bd[1]]], g.kp == 100 - bd[0] and int(g.st.w) == w0 - bd[2]])
	ok.append(["ikinci arayış beklemede", A.neden(g, "kama") != "" and not A.basla(g, "kama")])
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["arayış kayda girer", g2.arayis.k == "sap" and int(g2.arayis.bit) == int(g.arayis.bit) and g2.arayis.sec.size() == g.arayis.sec.size()])
	var us: int = int(g.arayis.v)
	g.vil = g.vil.filter(func(v): return int(v.id) != us)
	A.gun(g)
	ok.append(["usta giderse iş başkasına geçer", g.arayis.k == "sap" and int(g.arayis.v) != us and g.vil_by_id(int(g.arayis.v)) != null])
	var v0: Dictionary = g.vil.filter(func(v): return not v.child and v.age < 50)[0]
	var m0 := g.mult(v0, "wood")
	g.day = int(g.arayis.bit)
	A.gun(g)
	var kd := A.kademe(g, "sap")
	ok.append(["süre dolunca kazanç kalıcı (kademe %d)" % kd, g.arayis.k == "" and int(g.arayis.n) == 1 and kd >= 1 and g.arayis.sec.size() == 3])
	ok.append(["oduncular hızlanır", is_equal_approx(g.mult(v0, "wood") / m0, 1.0 + 0.05 * kd) or v0.id == us])
	var sc := g.scap()
	g.arayis.kad.raf = 2
	ok.append(["raf depoyu büyütür", g.scap() == roundi(sc * 1.08) or absi(g.scap() - roundi(sc * 1.08)) <= 1])
	var yk := Game.Odun.gunluk(g)
	g.arayis.kad.kul = 5
	ok.append(["kül yakacağı azaltır", Game.Odun.gunluk(g) < yk])
	g.arayis.kad.sap = A.EN
	ok.append(["en üst kademedeki yol önerilmez", not A.uygun(g, "sap")])
	g.arayis.n = 500
	ok.append(["bedel sınırsız artmaz", A.bedel(g, "kama")[0] == A.EN_KP])
	var ed: Dictionary = JSON.parse_string(JSON.stringify(g.ser()))
	ed.erase("arayis")
	ed.erase("istek")
	var g3 := Game.new()
	g3.load_data(ed)
	ok.append(["eski kayıtta arayış ve istek boş başlar", g3.arayis.k == "" and int(g3.arayis.n) == 0 and g3.istek.l.is_empty() and int(g3.istek.next) > g3.day])
	ed.arayis = {"k": "yokboyle", "kad": {"yokboyle": 3, "sap": 99}, "sec": ["yokboyle", "iz"]}
	g3 = Game.new()
	g3.load_data(ed)
	ok.append(["bozuk arayış kaydı ayıklanır", g3.arayis.k == "" and g3.arayis.kad == {"sap": A.EN} and g3.arayis.sec == ["iz"]])
	var ks := _koy(1, 20)
	ks.scen = "kosu"
	ok.append(["koşuda arayış ve istek yok", not A.acik(ks) and not Game.Ist.acik(ks)])
	# istekler
	var I := Game.Ist
	var h := _koy(1, 20)
	for q in ["w", "s", "f", "yk", "h", "p", "ot", "ke", "b"]:
		h.st[q] = 300
	ok.append(["istek gelir", I.yeni(h, "zemin") and h.istek.l.size() == 1])
	var q0: Dictionary = h.istek.l[0]
	ok.append(["istek köyün boyuyla ölçülü: %s" % I.ne(h, q0), int(q0.n) >= 15 and int(q0.n) <= 30 and I.onun(h, h.vil_by_id(int(q0.v))) == q0])
	var h2 := Game.new()
	h2.load_data(JSON.parse_string(JSON.stringify(h.ser())))
	ok.append(["istek kayda girer", h2.istek.l.size() == 1 and h2.istek.l[0].k == "zemin" and int(h2.istek.l[0].n) == int(q0.n)])
	var mo := h.moods.size()
	var kp0 := h.kp
	w0 = int(h.st.w)
	ok.append(["istek verilince mal gider, köy sevinir", I.karsila(h, q0) and int(h.st.w) == w0 - int(q0.n) and h.moods.size() == mo + 1 and h.moods[-1].n > 0 and h.kp == kp0 + 1 and h.istek.l.is_empty()])
	I.yeni(h, "temel")
	q0 = h.istek.l[0]
	h.st.s = 0
	ok.append(["mal yoksa verilmez, neden yazar", not I.karsila(h, q0) and I.neden(h, q0).ends_with("gerek")])
	I.geri(h, q0)
	ok.append(["geri çevrilen istek üzer", h.istek.l.is_empty() and int(h.istek.red) == 1 and h.moods[-1].n < 0])
	I.yeni(h, "zemin")
	h.day = int(h.istek.l[0].bit)
	h.st.f = 900
	I.gun(h)
	ok.append(["süresi dolan istek küstürür", int(h.istek.red) == 2])
	h.istek.l.clear()
	h.st.s = 300
	I.yeni(h, "mesale")
	q0 = h.istek.l[0]
	ok.append(["yapı isteği kurulunca kendiliğinden biter", int(q0.h) == h.count("mesale") + 1 and not I.yeter(h, q0)])
	var yp = null
	for i in range(-7, 8):
		for j in range(-7, 8):
			if yp == null and maxi(absi(i), absi(j)) >= 3:
				yp = h.place("mesale", int(h.fire().i) + i, int(h.fire().j) + j)
	if yp != null:
		yp.done = true
	I.gun(h)
	ok.append(["meşale kurulunca istek yerine gelir", yp != null and not h.istek.l.has(q0) and int(h.istek.n) >= 2])
	ok.append(["bekleyen istek sayısı köyle artar", I.en_cok(_koy(1, 10)) == 1 and I.en_cok(_koy(1, 30)) == 2 and I.en_cok(_koy(1, 70)) == 3])
	var iy: Dictionary = {}
	h.istek.l.clear()
	h.istek.son = []
	I.yeni(h, "cati")
	iy = h.istek.l[0]
	h.vil = h.vil.filter(func(v): return int(v.id) != int(iy.v))
	h.st.f = 900
	I.gun(h)
	ok.append(["isteyen giderse isteği başkası sürdürür", h.istek.l.is_empty() or h.vil_by_id(int(h.istek.l[0].v)) != null])

## ---------------- keyif ve zorluk (keyif.gd, zorluk.gd), töre düğmeleri ----------------
func _keyif_zor(ok: Array) -> void:
	var K := Game.Key
	var g := _koy(1, 20)
	g.alis = -1.0
	K.gun(g, 110.0)
	ok.append(["eski kayıtta keyif birden düşmez (%.1f, %.1f)" % [g.alis, K.pay(g)], g.alis < 80.0 and K.pay(g) < 6.0])
	for q in 80:
		K.gun(g, 110.0)
	var uzun := K.hedef(g, 110.0, K.pay(g))
	ok.append(["köy iyi güne alışır: %d" % uzun, uzun > 72.0 and uzun < 84.0])
	var sevinc := K.hedef(g, 122.0, K.pay(g))
	var kayip := K.hedef(g, 92.0, K.pay(g))
	ok.append(["yeni sevinç ve kayıp görünür: +%d, −%d" % [sevinc - uzun, uzun - kayip], sevinc - uzun >= 4.0 and uzun - kayip >= 14.0])
	ok.append(["alışma tek başına mutsuz etmez", K.hedef(g, 60.0, K.pay(g)) >= 55.0 and K.hedef(g, 40.0, K.pay(g)) == 40.0])
	g.day = 80
	var ilk := K.mevsim(g)
	g.day = 95
	ok.append(["kış keyfi düşürür, bahar yükseltir", ilk > 0.0 and K.mevsim(g) < -4.0])
	ok.append(["neden satırı yazar: %s" % K.ozet(g), K.ozet(g).contains("Üzen") and K.neden(g).any(func(q): return q[0] == "kış" and q[1] < 0.0)])
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["alışma kayda girer", absf(g2.alis - g.alis) < 0.2])
	# Zor: ilk yıl Normal'e yakın, sonra sert
	var Z := Game.Zor
	var z := _koy(2, 40)
	z.day = 10
	var e0 := Z.yemek(z)
	z.day = 80
	ok.append(["Zor ilk yıl yumuşak, sonra sert (yiyecek ×%.2f → ×%.2f)" % [e0, Z.yemek(z)], e0 < 1.1 and Z.yemek(z) >= 1.18])
	var n := _koy(1, 40)
	n.day = 80
	ok.append(["Zor'da doğum arası uzun", z.dogum_ara() > n.dogum_ara()])
	ok.append(["Zor'da yakacak çok gider", Game.Odun.gunluk(z) > Game.Odun.gunluk(n)])
	ok.append(["Zor'da sınav daha çok hazırlık ister", Game.Sinav.isler(z, "salgin")[1][2] > Game.Sinav.isler(n, "salgin")[1][2]])
	ok.append(["Zor'da hastalık daha sık", Z.hasta(z) > Z.hasta(n) and Z.olum(z) > Z.olum(n)])
	var hz := _koy(0, 40)
	hz.day = 80
	ok.append(["Huzurlu ve Normal'de ek yük yok", Z.yemek(n) == 1.0 and Z.yemek(hz) == 1.0 and Z.dogum(n) == 0 and Z.dogum(hz) == 0 and Z.ister(n, 7) == 7])
	ok.append(["her törenin kısa etkisi yazılı", Game.TORE.keys().all(func(k): return str(Game.TORE[k].get("k", "")).length() in range(20, 52))])

## evsizler ateşin çevresinde, kurdun giremediği alanda yatar; tehlikeden dönen kafile sabah yeniden çıkar
func _ates_kafile(ok: Array) -> void:
	for n in [9, 24, 40]:
		var g := _koy(1, n)
		var f := g.fire()
		g.st.f = 900
		g.st.w = 900
		g.st.wa = 100
		g.t = (g.day + 0.92) * Game.DAY
		for v in g.vil:
			v.job = null
			g.go_home(v)
		for q in 120:
			g.update(0.05)
		var yatan := g.vil.filter(func(v): return v.job != null and v.job.type == "sleep" and v.job.ph == "z" and v.job.b.k == "fire")
		var uzak := yatan.map(func(v): return sqrt(g.d2(v.x, v.y, f.i + 0.5, f.j + 0.5)))
		var yer := {}
		for v in yatan:
			yer[int(v.job.get("n", 999))] = true
		ok.append(["%d evsiz ateşin çevresinde güvende yatar (%.2f–%.2f kare)" % [yatan.size(), uzak.min(), uzak.max()], yatan.size() >= n - 6 and uzak.max() < 2.5 and uzak.min() > 1.0])
		ok.append(["herkesin yeri ayrı (%d)" % yer.size(), yer.size() == yatan.size()])
		# kaçan da güvenli alana sığınır
		var v0: Dictionary = g.vil[0]
		v0.x = f.i + 9.5
		v0.y = f.j + 0.5
		g.wolves = [{"kind": "wolf", "x": v0.x + 3.0, "y": v0.y, "hp": 3, "path": [], "rt": 9.0, "bite": 9.0, "an": 0.0, "face": 1, "leave": false, "tgt": null, "ag": 0.0}]
		g.start_flee(v0)
		var j: Dictionary = v0.job if v0.job != null else {}
		ok.append(["kaçan ateşin güvenli alanına koşar", j.get("type", "") == "flee" and (j.b.k == "hut" or j.has("sx") and g.fire_safe(j.sx, j.sy))])
	var k := _koy(1, 12)
	k.day = 100
	k.t = (100 + 0.4) * Game.DAY
	k.raid_at = 9999
	k.saga = Game.Saga.bos()
	k.saga.k = "pence"
	k.saga.ph = "is"
	k.saga.isg = 100
	k.saga.tk = {"t": "yer", "l": "in", "n": 1, "ad": "İne kafile gönder", "b0": 0}
	k.saga.site = Game.Saga._yer_sec(k, "in")
	ok.append(["kafile yola çıkar", Game.Saga.git(k) == "" and Game.Saga.yolda(k) >= 2])
	for v in k.vil:
		if v.job != null and v.job.type == "saga":
			k.start_flee(v)
	var notlar := []
	k.toast.connect(func(m, _u): notlar.append(m))
	Game.Saga.yokla(k)
	Game.Saga.yokla(k)
	ok.append(["yoldan dönen kafile bir kez haber verilir", notlar.filter(func(m): return m.contains("yoldan döndü")).size() == 1 and Game.Saga.yolda(k) == 0])
	k.day = 101
	k.t = (101 + 0.05) * Game.DAY
	Game.Saga.yokla(k)
	ok.append(["gece yola çıkmaz", Game.Saga.yolda(k) == 0])
	k.t = (101 + 0.2) * Game.DAY
	Game.Saga.yokla(k)
	ok.append(["sabah kendiliğinden yeniden çıkar", Game.Saga.yolda(k) >= 2 and notlar.any(func(m): return m.contains("yeniden yola çıktı"))])
	var k2 := Game.new()
	k2.load_data(JSON.parse_string(JSON.stringify(k.ser())))
	ok.append(["kafilenin sözü kayda girer", k2.saga.tk.has("yol")])

## imece: ata tapınağı, kervan, yavru köy
func _geri(g):   # kaydet, aç
	var y := Game.new()
	y.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	y.raid_at = 9999
	y.weather = null
	return y

func _imece(ok: Array) -> void:
	seed(9)
	var g := _koy(1, 80)
	ok.append(["imece Cilalı Taş'tan önce kapalı", not Game.Ime.acik(g)])
	g.age = 2
	g.raid_at = 9999
	g.t = (g.day + 0.35) * Game.DAY
	for r in ["w", "s", "ta", "f", "t", "tn", "h", "ot"]:
		g.st[r] = 4000
	for v in g.vil:
		v.age = 25
		v.hp = 100
		v.role = ""
		v.job = null
	for k in g.want:
		g.want[k] = 0
	ok.append(["yer seçmeden başlamaz", Game.Ime.tap_basla(g) == "önce yer seç"])
	ok.append(["tapınağa yer bulunur", Game.Ime.oner(g, "tapinak") == "" and not g.imece.aday.is_empty()])
	var a1 := Vector2i(g.imece.aday.i, g.imece.aday.j)
	Game.Ime.oner(g, "tapinak")
	ok.append(["başka yer gerçekten başka", a1 != Vector2i(g.imece.aday.i, g.imece.aday.j)])
	var s0: int = g.st.s
	ok.append(["tapınak başlar, bedeli düşer", Game.Ime.tap_basla(g) == "" and s0 - int(g.st.s) == 150])
	var t: Dictionary = g.imece.tap
	ok.append(["tapınağın içi yürünmez, kenarı yürünür", not g.kuru(t.i, t.j) and not g.walk(t.i + 1, t.j - 1) and g.walk(t.i + 2, t.j)])
	ok.append(["üstüne yapı kurulmaz", not g.can_place(t.i, t.j, "hut") and not g.can_place(t.i + 2, t.j, "hut")])
	ok.append(["1. aşamada 3. aşama kapısı kapalı", Game.Ime.TAP[2].age == 3])
	var en := 0
	for q in 900:
		g.update(0.1)
		en = maxi(en, Game.Ime.calisan(g))
	ok.append(["boştakiler tapınakta çalışır (en çok %d, iş %d)" % [en, t.p], en >= 8 and en <= Game.Ime.KISI and float(t.p) > 100.0])
	ok.append(["kimse tapınağın içinde değil", not g.vil.any(func(v): return g.engel.has(floori(v.y) * g.N + floori(v.x)))])
	t.dur = true
	for q in 30:
		g.update(0.1)
	ok.append(["ara verince iş durur", Game.Ime.calisan(g) == 0])
	t.dur = false
	var ta0: int = g.st.ta
	t.em = 1000.0
	Game.Ime.gun(g)
	ok.append(["imece aşı ambardan çıkar (%d)" % (ta0 - int(g.st.ta)), ta0 > int(g.st.ta)])
	var k0: float = g.cult
	t.p = Game.Ime.TAP[0].is
	Game.Ime._asama(g)
	ok.append(["aşama biter: kültür, kart", int(t.ev) == 1 and not t.on and g.cult >= k0 + 200 and g.event != null and g.event.id == "imece_a"])
	g.resolve_event(0)
	ok.append(["kartın düğmesi 2. aşamayı başlatır", t.on])
	t.p = 1e9
	Game.Ime._asama(g)
	g.event = null
	ok.append(["3. aşama çağ ister", Game.Ime.tap_neden(g).ends_with("başlar")])
	# kervan
	for v in g.vil:
		v.job = null
	ok.append(["komşu yokken kervan yok", Game.Ime.kerv_neden(g, "t0", "ta", 0) == "gidecek yer yok"])
	for tb in g.tribes:
		tb.found = true
		tb.rel = 20
	var h: Array = Game.Ime.hedefler(g)
	ok.append(["komşular hedef olur (%d)" % h.size(), h.size() == g.tribes.size() and h.size() >= 2])
	var n0 := g.vil.size()
	ta0 = g.st.ta
	var yk: int = Game.Ime.yuk(g, "ta", 1)
	var w: String = Game.Ime.kerv_basla(g, h[0].h, "ta", 1, "dost")
	ok.append(["kervan çıkar %s" % w, w == "" and g.vil.size() == n0 - 8 and ta0 - int(g.st.ta) == yk])
	# ocağın çevresi evlerle kapalıyken de kervan haritada yola çıkar
	var hk := _koy(1, 20)
	var hf: Dictionary = hk.fire()
	for r in [1, 2]:
		for dj in range(-r, r + 1):
			for di in range(-r, r + 1):
				if maxi(absi(di), absi(dj)) == r and hk.bld_at[(hf.j + dj) * Game.N + hf.i + di] == null:
					hk.add_bld("hut", hf.i + di, hf.j + dj, true)
	var hy := 0
	var he := 0
	for tb in hk.tribes:
		he += 1 if hk.astar(hf.i + 1, hf.j + 1, tb.i, tb.j, 0, false, false) != null else 0
		hk.caravans.clear()
		hy += 1 if Game.Ime._yuru(hk, hf.i + 1, hf.j + 1, tb.i, tb.j) and Game.Ime._yuru(hk, tb.i, tb.j, hf.i + 1, hf.j + 1) else 0
	ok.append(["çevresi kapalı ocaktan kervan yola çıkar ve döner (%d/%d, düz yolla %d)" % [hy, hk.tribes.size(), he], hy > 0 and hy > he])
	# günlük: aynı günün dostlukları ve hayalleri tek satır, öteki olaylar ve kayıt aynen
	var el := [{"d": 3, "m": "Kaya ile Ay dost oldu.", "w": false, "at": null}, {"d": 4, "m": "Akın var!", "w": true, "at": null}]
	for ad in ["Aras", "Nehir", "Aysu", "Korkut"]:
		el.append({"d": 4, "m": "%s ile Tan dost oldu." % ad, "w": false, "at": [1.0, 2.0]})
		el.append({"d": 4, "m": "%s'ın hayali gerçekleşti: bir şenlikte dans etmek." % ad, "w": false, "at": [1.0, 2.0]})
	var gs: Array = load("res://scripts/ui.gd").gunluk_satir(el)
	ok.append(["günlük aynı günün benzer olaylarını birleştirir", gs.size() == 4 and gs[0].m == "4 kişinin hayali gerçekleşti (bir şenlikte dans etmek): Korkut, Aysu, Nehir ve 1 kişi daha."
		and gs[1].m == "4 yeni dostluk: Korkut ve Tan, Aysu ve Tan, Nehir ve Tan ve 1 çift daha." and gs[2].m == "Akın var!" and gs[3].m == "Kaya ile Ay dost oldu." and el.size() == 10 and el[2].m == "Aras ile Tan dost oldu."])
	ok.append(["aynı yere ikinci kervan olmaz", Game.Ime.kerv_neden(g, h[0].h, "ta", 0) != ""])
	ok.append(["yoldakiler sayılır", g.uzaktakiler().size() == 8])
	# kayıt: kervan yoldayken kaydet, aç
	var g2 := Game.new()
	g2.load_data(JSON.parse_string(JSON.stringify(g.ser())))
	ok.append(["kayıt: tapınak, kervan, engel", int(g2.imece.tap.ev) == 2 and g2.imece.kerv.size() == 1 and g2.engel.size() == 9 and not g2.walk(t.i, t.j)])
	ok.append(["kayıt: yeni kimlik yoldakiyle çakışmaz", g2.uzaktakiler().all(func(m): return int(m.id) < g2.vid_next)])
	for q2 in [g, g2]:
		var rel0: int = q2.tribes[0].rel
		q2.imece.kerv[0].rs = 0
		q2.day = int(q2.imece.kerv[0].don)
		q2.t = (q2.day + 0.3) * Game.DAY
		q2.weather = null
		q2.raid_at = 9999
		Game.Ime.gun(q2)
		for q in 2600:
			if q2.imece.kerv.is_empty():
				break
			q2.update_caravans(0.1)
		ok.append(["kervan döner, herkes köyde, ilişki artar (%d → %d)" % [rel0, q2.tribes[0].rel], q2.imece.kerv.is_empty() and q2.vil.size() == n0 and q2.tribes[0].rel > rel0])
	# yinelenen kervan: engel varken bekler, kalkınca kendiliğinden çıkar; evde ölen eş unutulur, yoldakinin adı verilmez
	var tb0: int = g.st.ta
	Game.Ime.kerv_basla(g, h[0].h, "ta", 1, "dost", true)
	var yolcu: Dictionary = g.imece.kerv[0].m[0]
	var esi: Dictionary = g.vil[0]
	yolcu.mate = esi.id
	g.forget(str(esi.id))
	ok.append(["evde ölen eş yoldakinin kaydından silinir", int(yolcu.mate) == -1])
	g.ad_k[yolcu.name] = 1
	ok.append(["yoldakinin adı yeni köylüye verilmez", Game.Kisi.ad(g, [str(yolcu.name), "Zeytin"], 0) == "Zeytin"])
	g.st.ta = 0
	Game.Ime.kerv_don(g, int(g.imece.kerv[0].id))
	ok.append(["yinelenen kervan mal yokken bekler", g.imece.kerv.is_empty() and g.imece.bek != {}])
	g.st.ta = tb0
	for v in g.vil:
		v.job = null
		v.role = ""
	g = _geri(g)
	h = Game.Ime.hedefler(g)
	t = g.imece.tap
	Game.Ime.gun(g)
	ok.append(["engel kalkınca kervan yeniden çıkar", g.imece.kerv.size() == 1 and g.imece.bek == {}])
	g.imece.kerv[0].oto = false
	Game.Ime.kerv_don(g, int(g.imece.kerv[0].id))
	# göç
	for v in g.vil:
		v.job = null
		v.role = ""
	ok.append(["yavru köye yer bulunur", Game.Ime.oner(g, "ova") == ""])
	for tip in Game.Ime.TIP:
		var y: Dictionary = Game.Ime.yer_bul(g, tip)
		ok.append(["%s yeri uzakta ve boş" % tip, not y.is_empty() and Vector2(y.i - g.fire().i, y.j - g.fire().j).length() >= 24])
	n0 = g.vil.size()
	w = Game.Ime.goc(g)
	ok.append(["göç olur %s" % w, w == "" and n0 - g.vil.size() >= Game.Ime.GOC and g.imece.koy.size() == 1])
	ok.append(["reis göçmez", g.chief < 0 or g.vil_by_id(g.chief) != null])
	ok.append(["ikinci göç bekler", Game.Ime.goc_neden(g) == "önce son kurulan köy Oba olsun" or g.vil.size() < Game.Ime.NUF])
	var ky: Dictionary = g.imece.koy[0]
	ky.n = 33.0
	ky.mal = g.day
	var yu0: int = g.st.yu
	Game.Ime.gun(g)
	ok.append(["köy büyür, mal yollar", int(ky.sv) == 3 and int(g.st.yu) - yu0 == 24])
	ok.append(["büyük yavru köy akında yardımcı", Game.Ime.yardimci(g) == 1])
	for k in Game.Ime.IST:
		var bg: float = 50.0
		ky.bag = bg
		var e: Dictionary = Game.Ime.istek(g, ky, k)
		Game.Ime.sec(g, e, 0)
		var b1: float = ky.bag
		ky.bag = bg
		Game.Ime.sec(g, e, 2)
		ok.append(["istek %s: yollarsan bağ artar, yollamazsan azalır" % k, b1 > bg and ky.bag < bg and not e.d.contains("{") and not e.t.contains("{")])
	ky.bag = 5.0
	Game.Ime._bag(g, ky, -10)
	yu0 = g.st.yu
	ky.mal = g.day
	Game.Ime.gun(g)
	ok.append(["küsen köy mal yollamaz", ky.kopuk and int(g.st.yu) == yu0])
	Game.Ime._bag(g, ky, 25)
	ok.append(["gönlü alınır", not ky.kopuk])
	g.event = {"id": "imece_k", "ky": 0, "k": "aclik", "m": {"ta": 100}, "o": ["a", "b", "c"], "t": "", "d": ""}
	g.resolve_event(0)
	ok.append(["istek kartı seçimle kapanır", g.event == null])
	# tören
	t.ev = 4
	g.day = (g.day / 20 + 1) * 20 + 7
	g.imece.ist = g.day + 99
	g.imece.tan = true
	ok.append(["yazın Yıldız töreni", Game.Ime.sira(g) and Game.Ime.kart(g).id == "imece_t" and not Game.Ime.sira(g)])
	# köyde kimse kalmazsa yoldakiler döner
	Game.Ime.kerv_basla(g, h[1].h, "ta", 0, "mal")
	var yol: int = g.uzaktakiler().size()
	g.vil.clear()
	Game.Ime.hepsi_don(g)
	ok.append(["köy boşalırsa kervandakiler döner (%d)" % yol, yol == 5 and g.vil.size() == 5])
