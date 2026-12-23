## Ocak başında kaval ve davul: akşam en az üç yetişkin oturunca biri kaval, biri davul çalar. Köyün kavalcısı hep aynı kişidir
## (kimlikten gelir). Yalnız görüntü ve ses: benzetime ve rastgeleliğe dokunmaz. Yas gününde çalınmaz.
const EN_AZ := 3

static func _oturan(v) -> bool:
	return v != null and not v.child and v.job != null and v.job.type == "hearth" and v.job.ph == "sit" and int(v.job.n) < 22

static func _sira(id: int) -> int:
	return (id * 7919 + 13) % 101

## g.ezgi = {} ya da {k: kavalcı kimliği, d: davulcu kimliği, f: başladığı an}
static func bak(g) -> Dictionary:
	if not g.hearth_time() or g.hostile_active() or g.wk() == "rain" or g.last_death >= g.day - 1:
		g.ezgi = {}
		return g.ezgi
	if not g.ezgi.is_empty() and _oturan(g.vil_by_id(int(g.ezgi.k))) and _oturan(g.vil_by_id(int(g.ezgi.d))):
		return g.ezgi
	var L: Array = g.vil.filter(_oturan)
	if L.size() < EN_AZ:
		g.ezgi = {}
		return g.ezgi
	L.sort_custom(func(a, b): return _sira(int(a.id)) < _sira(int(b.id)))
	g.ezgi = {"k": int(L[0].id), "d": int(L[1].id), "f": g.t}
	if not g.first.has("ezgi"):
		g.first.ezgi = 1
		g.toast.emit("%s ateş başında kaval çalıyor, %s davulla eşlik ediyor." % [L[0].name, L[1].name], false)
		g.Oyku.yaz(g, "ilk", "Ateş başında ilk kez kaval ve davul çalındı.")
	return g.ezgi

## "k" kavalcı, "d" davulcu, "" çalmıyor
static func rol(g, v: Dictionary) -> String:
	if g.ezgi.is_empty() or v.child:
		return ""
	return "k" if int(v.id) == int(g.ezgi.k) else ("d" if int(v.id) == int(g.ezgi.d) else "")
