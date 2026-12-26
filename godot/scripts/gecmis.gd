extends RefCounted
## Geçmişe dönüş: her mevsim başında kendiliğinden kayıt. Son 3 mevsim ("m") + son 2 bahar ("y") + dönmeden önceki köy ("d").
## Dosyalar user://ilk-ocak-g<0..5>.json, dizin user://ilk-ocak-gecmis.json ([{f, tur, gun, kisi, ad, cag, scen}], yeniden eskiye).
const Kayit := preload("res://scripts/kayit.gd")
const DIZIN := "user://ilk-ocak-gecmis.json"
const COK := {"m": 3, "y": 2, "d": 3}
const DOSYA := 8

static func yol(f: int) -> String:
	return "user://ilk-ocak-g%d.json" % f

static func liste() -> Array:
	var d = Kayit.oku(DIZIN)
	if d == null or not d.get("l") is Array:
		return []
	return d.l.filter(func(e): return e is Dictionary and e.has("f") and Kayit.var_mi(yol(int(e.f))))

## d: g.ser() çıktısı. Aynı türün en eskisinin dosyası yeniden kullanılır; dizin, dosya sağlam yazıldıktan sonra değişir.
## Bırakılan köyde ("d") önce aynı köyün eski kopyası, yoksa en az oynanmış köy yer açar: yeni kurulan köyler büyük köyü silmesin
static func yaz(d: Dictionary, tur: String) -> bool:
	var l := liste()
	var ayni := l.filter(func(e): return e.tur == tur)
	var f := -1
	var toh := int(d.get("seed", 0))
	var kendi := ayni.filter(func(e): return tur == "d" and int(e.get("toh", -1)) == toh)
	if not kendi.is_empty():
		f = int(kendi[0].f)
	elif ayni.size() >= COK[tur]:
		var at: Dictionary = ayni[-1]
		if tur == "d":
			for e in ayni:
				if int(e.gun) < int(at.gun):
					at = e
		f = int(at.f)
	else:
		for k in DOSYA:
			if not l.any(func(e): return int(e.f) == k):
				f = k
				break
	if f < 0 or not Kayit.yaz(yol(f), JSON.stringify(d)):
		return false
	l = l.filter(func(e): return int(e.f) != f)
	l.push_front(_kart(d, tur, f))
	return Kayit.yaz(DIZIN, JSON.stringify({"l": l}))

static func _kart(d: Dictionary, tur: String, f: int) -> Dictionary:
	return {"f": f, "tur": tur, "toh": int(d.get("seed", 0)), "gun": int(d.get("day", 0)), "kisi": d.get("vil", []).size(), "ad": str(d.get("ad", "")), "cag": int(d.get("age", 0)), "scen": str(d.get("scen", ""))}

## yedek için: [{tur, s: kayıt metni}], yeniden eskiye
static func paket() -> Array:
	var out := []
	for e in liste():
		for p in Kayit.adaylar(yol(int(e.f))):
			var s := FileAccess.get_file_as_string(p)
			if Kayit.metin_coz(s) != null:
				out.append({"tur": e.tur, "s": s})
				break
	return out

static func _saglam(q) -> Variant:
	if not q is Dictionary or not COK.has(q.get("tur")):
		return null
	var d = Kayit.metin_coz(str(q.get("s", "")))
	return d if d != null and d.get("vil") is Array and not d.vil.is_empty() and d.has("day") else null

## yedekteki geçmişi boş yerlere ekler; telefonda duranı hiç silmez.
## Döner: {geldi, vardi: zaten telefonda, yer: yer kalmadığı için gelmeyen, bozuk, yazilamadi}
static func ekle(gelen: Array) -> Dictionary:
	var n := {"geldi": 0, "vardi": 0, "yer": 0, "bozuk": 0, "yazilamadi": 0}
	var l := liste()
	for q in gelen.slice(0, DOSYA):
		var d = _saglam(q)
		if d == null:
			n.bozuk += 1
			continue
		var k := _kart(d, q.tur, -1)
		if l.any(func(e): return e.tur == k.tur and int(e.gun) == k.gun and int(e.get("toh", -1)) == k.toh):
			n.vardi += 1
		elif l.filter(func(e): return e.tur == k.tur).size() >= COK[k.tur]:
			n.yer += 1
		else:
			for f in DOSYA:
				if not l.any(func(e): return int(e.f) == f):
					k.f = f
					break
			if k.f < 0 or not Kayit.yaz(yol(k.f), str(q.s)):
				n.yazilamadi += 1
				continue
			l.append(k)
			n.geldi += 1
	if n.geldi > 0 and not Kayit.yaz(DIZIN, JSON.stringify({"l": l})):
		n.yazilamadi += n.geldi
		n.geldi = 0
	return n
