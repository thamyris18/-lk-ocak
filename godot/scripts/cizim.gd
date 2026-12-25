class_name Cizim
## Resim sayfaları (assets/cizim, tools/ayrinti_paketle.py): ad -> kayıt ve sayfa dokusu. Bir kez yüklenir; dünya, zemin ve arayüz buradan okur.

static var SP := {}      # ad -> [x, y, en, boy, tutunma x, tutunma y, piksel/birim, …]
static var SAYFA := {}   # ad -> sayfa dokusu
static var YUR := {}     # yürüyüş döngüsü -> [kare sayısı, bir döngüde alınan yol (ekran birimi), kare adları]

static func yukle() -> void:
	if not SP.is_empty():
		return
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cizim/cizim.json"))
	var t: Array = d.sayfa.map(func(n): return load("res://assets/cizim/%s.webp" % n))
	for n in d.resim:
		var v: Array = d.resim[n]
		SAYFA[n] = t[int(v[0])]
		SP[n] = v.slice(1)
	for n in d.yuru:
		var k := int(d.yuru[n][0])
		YUR[n] = [k, float(d.yuru[n][1]), range(k).map(func(q): return n + str(q))]

## yürüyen hayvanın karesi alınan yola göre seçilir: ayak yerdeyken gövdeyle aynı hızda gider, kaymaz
static func kare(n: String, yol: float) -> String:
	var y: Array = YUR[n]
	return y[2][int(yol / y[1] * y[0]) % int(y[0])]
