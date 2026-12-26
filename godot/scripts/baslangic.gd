extends RefCounted
## İlk günler: el değmemiş toprağın bolluğu, dumanı görüp gelen ilk aile ve baharda gelen iki kişi.
## Neden: 12 köyün ortancası 8. günden 25. güne dek 8 kişide bekliyordu; beş yetişkinin getirdiği yiyecek ancak
## kendilerine yetiyor, ilk kış ambarı boşaltıyordu. Bütün işlevler durağan, `g` = Game; durum g.stats.aile (kayda girer).

const YIL := 20           # gün
const ERKEN := 6          # ilk aile en erken gs(bu). gün
const GEC := 14           # gs(bu). güne dek boş yer açılmazsa bahara kalır
const AZIK := 12          # ailenin yanında getirdiği yiyecek

static func olur(g) -> bool:
	return not (g.scen in ["kosu", "gunluk"]) and not g.vil.is_empty()

## ilk yıl çalılar dolu: her seferde bir avuç fazla. ilk yıldan sonra yavaşça biter (safe_k) (Zor'da daha seyrek)
static func cali(g) -> int:
	var p: float = (1.0 - g.safe_k()) * [1.0, 1.0, 0.75][g.diff]
	return 1 if p > 0.0 and randf() < p else 0

static func yer(g) -> int:
	return g.cap() - g.vil.size()

## gün başı: yer yoksa bir kez haber verir; baharda iki kişi kendiliğinden katılır
static func gun(g) -> void:
	if not olur(g) or g.day > YIL + g.gs(14):
		return
	var a := int(g.stats.get("aile", 0))
	if a == 0 and g.day == g.gs(ERKEN) - 1 and yer(g) < 2:
		g.toast.emit("Vadide yersiz bir aile dolaşıyor. Boş bir kulübemiz olursa ateşimize gelirler.", false)
	if a < 2 and g.day > YIL and not g.tore.has("kapali") and yer(g) >= 1 and not g.hostile_active():
		bahar(g)

## sırada ilk ailenin kartı var mı
static func sira(g) -> bool:
	return olur(g) and int(g.stats.get("aile", 0)) == 0 and g.day >= g.gs(ERKEN) and g.day <= g.gs(GEC) and yer(g) >= 2 and not g.hostile_active()

static func kart(g) -> Dictionary:
	g.stats.aile = 1
	var n := mini(3, maxi(2, yer(g)))
	return {"id": "aile", "n": n, "food": AZIK, "t": "Dumanı gören aile",
		"d": "Ateşimizin dumanını gören %s kapımızda. Yanlarında %d yiyecek var, çalışmaya hazırlar." % ["bir çift ile çocukları" if n >= 3 else "genç bir çift", AZIK],
		"o": ["Ateşe buyur et", "Yiyecek ver, uğurla (5)", "Geri çevir"]}

static func coz(g, e: Dictionary, k: int) -> void:
	var f: Dictionary = g.fire()
	if k == 1 and g.sofra() >= 5:
		g.sofra_al(5)
		g.add_mood(3, 4)
		g.toast.emit("Aileye yiyecek verip uğurladık. Kabile bundan gurur duydu.", false)
		return
	if k != 0:
		g.add_mood(-2, 3)
		g.toast.emit("Aileyi geri çevirdik." if k != 1 else "Verecek yiyeceğimiz yoktu, aile eli boş gitti.", false)
		return
	var x: float = f.i + 0.5
	var y: float = f.j + 1.7
	var a: Dictionary = g.add_vil(x - 0.8, y)
	var b: Dictionary = g.add_vil(x + 0.6, y + 0.3)
	if a.sx == b.sx:   # biri kadın biri erkek
		cinsiyet(g, b, "m" if a.sx == "f" else "f")
	b.age = maxf(18.0, a.age + randf() * 6.0 - 3.0)
	a.mate = int(b.id)
	b.mate = int(a.id)
	g.rel_set(a, b, 60)
	var ad := "%s, %s" % [a.name, b.name]
	if int(e.n) >= 3:
		var c: Dictionary = g.Kisi.gelen(g, x, y + 0.8, true)
		var anne: Dictionary = a if a.sx == "f" else b
		c.pa = [int(anne.id), int((b if anne == a else a).id)]
		ad += " ve çocukları %s" % c.name
	else:
		ad = "%s ile %s" % [a.name, b.name]
	for v in g.vil.slice(-int(e.n)):
		g.vlog(v, "Ateşimizin dumanını görüp ailesiyle geldi.")
	g.st.f += int(e.food)
	g.stats.imm = int(g.stats.get("imm", 0)) + int(e.n)
	g.say("%s aramıza katıldı." % ad, false, x, y)
	g.Oyku.yaz(g, "yeni", "Dumanımızı gören ilk aile geldi: %s." % ad)
	g.jobs_changed.emit()

static func cinsiyet(g, v: Dictionary, sx: String) -> void:
	v.sx = sx
	v.name = g.Kisi.ad(g, g.Kisi.F if sx == "f" else g.Kisi.M, randi() % 90)
	v.lk = g.Kisi.gorunus(sx, v.age, g.LOOKS)

## ilk kışı atlatan köyün ünü yayılır: iki kişi (yer kadar) azığıyla gelir
static func bahar(g) -> void:
	g.stats.aile = 2
	var f: Dictionary = g.fire()
	var n := mini(2, yer(g))
	var ad := []
	for q in n:
		var v: Dictionary = g.add_vil(f.i + 0.5 + (randf() - 0.5) * 3.0, f.j + 1.5 + randf())
		g.vlog(v, "İlk kışı atlattığımızı duyup geldi.")
		ad.append(v.name)
	g.st.f += 5 * n
	g.stats.imm = int(g.stats.get("imm", 0)) + n
	g.say("Kışı atlattığımız duyulmuş: %s azığıyla geldi ve kabileye katıldı." % " ile ".join(ad), false, f.i + 0.5, f.j + 1.5)
	g.jobs_changed.emit()
