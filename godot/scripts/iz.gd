extends MultiMeshInstance2D
## Karda ayak izi: karın üstünde yürüyen köylü, hayvan, kurt ve akıncının ardında iz kalır, yavaşça silinir. Yalnız görüntü: benzetime dokunmaz, kayda girmez.
## Her parça bir adım boyu yol (iki üç ayak izi); zemine yatık, halka tampon. Silinmeyi gölgelendirici yapar (iz.gdshader), işlemciye yük binmez.

const COK := 4096
const OMUR := 150.0      # oyun saniyesi
const UZUN := 0.62       # bir parçanın boyu (kare)
const TEKRAR := 14.0     # aynı yerde (çeyrek kare) bu kadar saniyede bir yeni iz (kalabalık yol ize boğulmasın)
const TUR := {"v": 0, "deer": 1, "wolf": 2, "dog": 2, "bear": 4, "mammoth": 3, "rhino": 3, "fox": 2, "hare": 5, "beaver": 2}   # 0 ayak, 1 toynak, 2 pati, 3 iri yuvarlak, 4 ayı, 5 tavşan
const EN := [0.15, 0.17, 0.13, 0.28, 0.22, 0.12]

var g
var sira := 0
var son := {}            # nesne -> son iz yeri
var kare := {}           # kare -> son izin saati
var t0 := -1.0
var sayac := 0
var mt: ShaderMaterial
var bek := 0.0

func kur(oyun) -> void:
	g = oyun
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	multimesh.mesh = q
	multimesh.instance_count = COK
	temizle()
	mt = ShaderMaterial.new()
	mt.shader = preload("res://scripts/iz.gdshader")
	mt.set_shader_parameter("omur", OMUR)
	material = mt
	RenderingServer.canvas_item_set_custom_rect(get_canvas_item(), true, Rect2(-20000, -200, 40000, 20000))

func temizle() -> void:
	for n in COK:
		multimesh.set_instance_transform_2d(n, Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO))
		multimesh.set_instance_custom_data(n, Color(-9999, 0, 0, 0))
	son = {}
	kare = {}
	sira = 0

func _process(dt: float) -> void:
	if g == null or g.tiles.is_empty():
		return
	visible = g.snow >= 0.55
	if g.t < t0 - 1.0 or g.t > t0 + 60.0:   # başka köy yüklendi ya da zaman atladı
		temizle()
	t0 = g.t
	if not visible:
		if not son.is_empty():
			temizle()
		return
	mt.set_shader_parameter("simdi", g.t)
	mt.set_shader_parameter("kar", smoothstep(0.55, 0.95, g.snow))
	bek -= dt
	if bek > 0.0:
		return
	bek = 0.08
	var yeni := {}
	for v in g.vil:
		if not v.hidden and not v.has("kyk"):
			_bak(v, 0, yeni)
	for a in g.deer:
		_bak(a, 1, yeni)
	for a in g.wolves:
		_bak(a, 2, yeni)
	for a in g.dogs:
		_bak(a, 2, yeni)
	for a in g.bears:
		_bak(a, 4, yeni)
	for a in g.raiders:
		_bak(a, 0, yeni)
	for a in g.wild:
		if a.pen == null:
			_bak(a, int(TUR.get(a.t, 1)), yeni)
	son = yeni
	if kare.size() > 6000:
		for k in kare.keys():
			if g.t - kare[k] > OMUR:
				kare.erase(k)

func _bak(o: Dictionary, tur: int, yeni: Dictionary) -> void:
	# anahtar: nesnenin kendisi değil, dizi kimliği (sözlükte sözlük aramak içeriği karşılaştırır)
	var id := [o.get("izk", 0)]
	if id[0] == 0:
		sayac += 1
		o.izk = sayac
		id[0] = o.izk
	var k: int = id[0]
	var p := Vector2(o.x, o.y)
	if not son.has(k):
		yeni[k] = p
		return
	var e: Vector2 = son[k]
	var d := p - e
	var u := d.length()
	if u > 3.0:
		yeni[k] = p
		return
	if u < UZUN:
		yeni[k] = e
		return
	yeni[k] = p
	var m := (p + e) * 0.5
	var i := floori(m.x)
	var j := floori(m.y)
	var q: int = j * g.N + i
	if not g.inb(i, j) or g.T(i, j).t == "w" or g.wear[q] > 25 or not g.is_seen(i, j):
		return
	var b = g.bld_at[q]
	if b != null and b.k != "field" and b.k != "set":
		return
	var c := q * 4 + int(m.x * 2.0) % 2 + 2 * (int(m.y * 2.0) % 2)   # karenin çeyreği
	if g.t - float(kare.get(c, -999.0)) < TEKRAR:
		return
	kare[c] = g.t
	var y := d / u
	var en: float = EN[tur]
	# karedeki yön -> ekrandaki yatık düzlem
	var x := _iso(y * u * 1.04)
	var w := _iso(Vector2(-y.y, y.x) * en * 2.0)
	multimesh.set_instance_transform_2d(sira, Transform2D(x, w, _iso(m)))
	multimesh.set_instance_custom_data(sira, Color(g.t, float(tur), u / UZUN, fmod(sira * 0.618, 1.0)))
	sira = (sira + 1) % COK

static func _iso(p: Vector2) -> Vector2:
	return Vector2((p.x - p.y) * 32.0, (p.x + p.y) * 16.0)
