extends CanvasLayer
## Gökyüzü olayları: yağmur sonrası gökkuşağı, kış gecesi kuzey ışıkları. Yalnız görüntü:
## benzetimin rastgeleliğine dokunmaz (kendi rng'si var). İlk görülüş g.gok_gor ile öyküye yazılır.
var main
var r: ColorRect
var m: ShaderMaterial
var rng := RandomNumberGenerator.new()
var k := ""            # süren olay: kusak, isik
var t := 0.0
var sure := 0.0
var son_gun := -1
var bekle := ""        # sıradaki olay ve başlayacağı an (gün kesri)
var bekle_f := 0.0
var yagdi := false
var donuk := false     # deneme görünümü: olay bitmez
const TUR := {"kusak": 0, "isik": 1}

func _ready() -> void:
	layer = 1
	rng.randomize()
	r = ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m = ShaderMaterial.new()
	m.shader = load("res://scripts/gok.gdshader")
	r.material = m
	r.visible = false
	add_child(r)

func basla(ad: String) -> void:
	k = ad
	t = 0.0
	sure = {"kusak": 24.0, "isik": 9999.0}[ad]
	bekle = ""
	m.set_shader_parameter("tur", TUR[ad])
	main.g.gok_gor(ad)

## gün başında (gece yarısı) bugün ne olacağı seçilir
func _gun(g) -> void:
	bekle = ""
	var yag: bool = g.wk() == "rain"
	if yagdi and not yag and g.season() != 3 and rng.randf() < 0.75:
		bekle = "kusak"
		bekle_f = 0.27
	elif not yag and g.season() == 3 and rng.randf() < 0.4:
		bekle = "isik"
		bekle_f = 0.9
	yagdi = yag

func _process(dt: float) -> void:
	var g = main.g
	if g == null or g.tiles.is_empty():
		return
	if g.day != son_gun:
		if son_gun >= 0 and g.day == son_gun + 1:
			_gun(g)
		else:   # yükleme ya da yeni kabile
			bekle = ""
			k = ""
			yagdi = g.wk() == "rain"
		son_gun = g.day
	if k == "" and bekle != "" and g.day_frac() >= bekle_f:
		basla(bekle)
	if k == "":
		r.visible = false
		return
	t += dt
	if donuk:
		t = minf(t, 3.0)
		sure = 9999.0
	if k == "isik" and sure > 9000.0 and not g.is_night():
		sure = t + 2.0
	if k == "kusak" and g.is_night():
		sure = minf(sure, t + 1.5)
	if t >= sure:
		k = ""
		return
	r.visible = main.cfg.get("fx", true)
	m.set_shader_parameter("guc", smoothstep(0.0, 2.5, t) * smoothstep(0.0, 2.0, sure - t))
	m.set_shader_parameter("zaman", t)
	var vs := r.get_viewport_rect().size
	m.set_shader_parameter("en", vs.x / maxf(1.0, vs.y))
	m.set_shader_parameter("kay", -main.cam.position.x * main.cam.zoom.x / maxf(1.0, vs.y) * 0.02)
