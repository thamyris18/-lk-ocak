extends RefCounted
## Herkesin evi: v.ev köylünün evinin kare numarası (-1 = yok). Aileler (eş, küçük çocuk) aynı eve yerleşir.
## Yerleşim kendiliğinden yapılır: her gün, ev kurulunca, köye biri katılınca. Evi olmayan ocağın başında yatar. Bütün işlevler `g` (Game) üstünde çalışır.

static func yatak(b: Dictionary) -> int:
	return 5 if b.lv >= 2 else 3

static func ev(g, v: Dictionary) -> Variant:
	var q := int(v.get("ev", -1))
	if q < 0 or q >= g.bld_at.size():
		return null
	var b = g.bld_at[q]
	return b if b != null and b.k == "hut" and b.done else null

static func oturan(g, b: Dictionary) -> Array:
	var q: int = b.j * g.N + b.i
	return g.vil.filter(func(v): return int(v.get("ev", -1)) == q)

static func dagit(g) -> void:
	var bos := {}      # kare -> boş yatak
	var sira := []
	for b in g.bld:
		if b.k == "hut" and b.done:
			var q: int = b.j * g.N + b.i
			bos[q] = yatak(b)
			sira.append(q)
	var by_id := {}
	for v in g.vil:
		by_id[int(v.id)] = v
	for v in g.vil:
		var q := int(v.get("ev", -1))
		if bos.get(q, 0) > 0:
			bos[q] -= 1
		else:
			v.ev = -1
	# aile kümeleri: eşler ve küçük çocukları
	var gor := {}
	for v in g.vil:
		if gor.has(v.id) or v.child:
			continue
		var a := [v]
		gor[v.id] = true
		var m = by_id.get(int(v.get("mate", -1)))
		if m != null and not gor.has(m.id):
			a.append(m)
			gor[m.id] = true
		for c in g.vil:
			if c.child and not gor.has(c.id) and a.any(func(p): return c.pa.has(int(p.id))):
				a.append(c)
				gor[c.id] = true
		_yerles(a, bos, sira)
	for v in g.vil:   # kimsesiz çocuklar
		if not gor.has(v.id):
			_yerles([v], bos, sira)

static func _yerles(a: Array, bos: Dictionary, sira: Array) -> void:
	var ilk := int(a[0].ev)
	if ilk >= 0 and a.all(func(v): return int(v.ev) == ilk):
		return
	# hep birlikte sığacakları ev (birinin zaten oturduğu yeğlenir)
	var en := -1
	var ep := -1
	for q in sira:
		var ic := a.filter(func(v): return int(v.ev) == q).size()
		if bos[q] + ic >= a.size() and (ic * 10 + 1) > ep:
			ep = ic * 10 + 1
			en = q
	if en >= 0:
		for v in a:
			if int(v.ev) >= 0:
				bos[int(v.ev)] += 1
			v.ev = en
			bos[en] -= 1
		return
	for v in a:
		if int(v.ev) >= 0:
			continue
		for q in sira:
			if bos[q] > 0:
				v.ev = q
				bos[q] -= 1
				break

## evi taşınınca ailesi de taşınır
static func tasindi(g, eski: int, yeni: int) -> void:
	for v in g.vil:
		if int(v.get("ev", -1)) == eski:
			v.ev = yeni

static func evsiz(g) -> int:
	return g.vil.filter(func(v): return int(v.get("ev", -1)) < 0).size()
