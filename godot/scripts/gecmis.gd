extends RefCounted
## Geçmişe dönüş: her mevsim başında kendiliğinden kayıt. Son 3 mevsim ("m") + son 2 bahar ("y") + dönmeden önceki köy ("d").
## Dosyalar user://ilk-ocak-g<0..5>.json, dizin user://ilk-ocak-gecmis.json ([{f, tur, gun, kisi, ad, cag, scen}], yeniden eskiye).
const Kayit := preload("res://scripts/kayit.gd")
const DIZIN := "user://ilk-ocak-gecmis.json"
const COK := {"m": 3, "y": 2, "d": 1}

static func yol(f: int) -> String:
	return "user://ilk-ocak-g%d.json" % f

static func liste() -> Array:
	var d = Kayit.oku(DIZIN)
	if d == null or not d.get("l") is Array:
		return []
	return d.l.filter(func(e): return e is Dictionary and e.has("f") and Kayit.var_mi(yol(int(e.f))))

## d: g.ser() çıktısı. Aynı türün en eskisinin dosyası yeniden kullanılır; dizin, dosya sağlam yazıldıktan sonra değişir
static func yaz(g, d: Dictionary, tur: String) -> bool:
	var l := liste()
	var ayni := l.filter(func(e): return e.tur == tur)
	var f := -1
	if ayni.size() >= COK[tur]:
		f = int(ayni[-1].f)
	else:
		for k in 6:
			if not l.any(func(e): return int(e.f) == k):
				f = k
				break
	if f < 0 or not Kayit.yaz(yol(f), JSON.stringify(d)):
		return false
	l = l.filter(func(e): return int(e.f) != f)
	l.push_front({"f": f, "tur": tur, "gun": g.day, "kisi": g.vil.size(), "ad": g.ad, "cag": g.age, "scen": g.scen})
	return Kayit.yaz(DIZIN, JSON.stringify({"l": l}))
