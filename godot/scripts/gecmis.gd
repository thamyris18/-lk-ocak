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
	l.push_front({"f": f, "tur": tur, "toh": toh, "gun": int(d.get("day", 0)), "kisi": d.get("vil", []).size(), "ad": str(d.get("ad", "")), "cag": int(d.get("age", 0)), "scen": str(d.get("scen", ""))})
	return Kayit.yaz(DIZIN, JSON.stringify({"l": l}))
