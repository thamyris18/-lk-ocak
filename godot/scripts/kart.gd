## Köy kartı: köyün resmi, adı, yılı ve sayılarıyla paylaşılacak tek görüntü (1080×1080).
## Fotoğraf kipindeki "Köy kartı" ya da Menü › Köy kartı. Resim ayrı bir SubViewport'ta kurulur.
const BOY := 1080
const Oyku := preload("res://scripts/oyku.gd")
const Stil := preload("res://scripts/stil.gd")
const Acilis := preload("res://scripts/acilis.gd")

static func _yazi(t: String, boy: int, renk: Color, baslik := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 3)
	if baslik:
		l.add_theme_font_override("font", Stil.YAZI)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

## karttaki söz: öyküdeki son büyük an
static func soz(g) -> String:
	for k in range(g.oyku.size() - 1, -1, -1):
		if not g.oyku[k][1] in Oyku.KUCUK and g.oyku[k][1] != "olum":
			return str(g.oyku[k][2])
	return ""

static func sayilar(g) -> Array:
	var ev: int = g.bld.filter(func(b): return b.done and b.k == "hut").size()
	return [["ic_people", str(g.vil.size()), "kişi"], ["b_hut", str(ev), "kulübe"], ["ik_kp", str(g.tech.size()), "buluş"], ["ik_yay", str(int(g.stats.get("raids", 0))), "akın savuldu"]]

## manzara: arayüzsüz ekran görüntüsü. main: ağacın içinde olmalı
static func yap(main: Node, g, ui, manzara: Image, ilk := false) -> Image:
	var sv := SubViewport.new()
	sv.size = Vector2i(BOY, BOY)
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE
	sv.transparent_bg = false
	var kok := Control.new()
	kok.size = Vector2(BOY, BOY)
	kok.theme = ui.root_theme()
	sv.add_child(kok)
	var zem := ColorRect.new()
	zem.color = Color("2a1a0e")
	zem.size = kok.size
	kok.add_child(zem)
	# resim: üst 760 pikseli doldurur, ortadan kırpılır
	var w := BOY - 48
	var h := 742
	var ir := TextureRect.new()
	ir.texture = ImageTexture.create_from_image(manzara)
	ir.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ir.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ir.position = Vector2(24, 24)
	ir.size = Vector2(w, h)
	kok.add_child(ir)
	var gr := Gradient.new()
	gr.set_color(0, Color(0.10, 0.06, 0.03, 0.0))
	gr.set_color(1, Color("2a1a0e"))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	var gl := TextureRect.new()
	gl.texture = gt
	gl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gl.position = Vector2(24, 24 + h - 300)
	gl.size = Vector2(w, 302)
	kok.add_child(gl)
	var v := VBoxContainer.new()
	v.position = Vector2(40, 612)
	v.size = Vector2(BOY - 80, 400)
	v.add_theme_constant_override("separation", 8)
	kok.add_child(v)
	v.add_child(_yazi("İlk kışımız" if ilk else g.kabile(), 92, Color("ffd9a0"), true))
	v.add_child(_yazi("%s · %s" % [g.kabile(), g.Ilk.ozet(g)] if ilk else "%d. yıl, %s · %s" % [g.day / (g.SDAYS * 4) + 1, str(g.SEASONS[g.season()]).to_lower(), g.AGES[g.age]], 36 if ilk else 40, Color("f3e3c6")))
	var ay := Control.new()
	ay.custom_minimum_size = Vector2(0, 8)
	v.add_child(ay)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 44)
	if ilk:
		hb.add_theme_constant_override("separation", 18)
		for q in g.Ilk.yuzler(g).slice(0, 8):
			var yv := VBoxContainer.new()
			var yz := Stil.Yuz.new()
			yz.ui = ui
			yz.v = q
			yz.custom_minimum_size = Vector2(84, 84)
			yz.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			yv.add_child(yz)
			yv.add_child(_yazi(q.name, 28, Color.WHITE))
			hb.add_child(yv)
	for e in ([] if ilk else sayilar(g)):
		var b := HBoxContainer.new()
		b.add_theme_constant_override("separation", 10)
		b.add_child(Stil.resim(ui, e[0], 76))
		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", -10)
		var s := _yazi(e[1], 54, Color.WHITE)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		bv.add_child(s)
		var a := _yazi(e[2], 31, Color("d8c09a"))
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		bv.add_child(a)
		b.add_child(bv)
		hb.add_child(b)
	v.add_child(hb)
	var sz: String = g.Ilk.satirlar(g)[0][1] if ilk else soz(g)
	if sz != "":
		var l := _yazi("“%s”" % sz, 34, Color("e6cfa6"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var lg := TextureRect.new()
	lg.texture = preload("res://assets/logo.png")
	lg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	lg.position = Vector2(44, 44)
	lg.size = Vector2(270, 128)
	kok.add_child(lg)
	if main.view.SP.has("alev1"):   # i'nin noktası yanan alev (logoda çizilmez)
		var ls := lg.texture.get_size()
		var lk := minf(lg.size.x / ls.x, lg.size.y / ls.y)
		var sp: Array = main.view.SP["alev1"]
		var at := AtlasTexture.new()
		at.atlas = main.view.sheet_of("alev1")
		at.region = Rect2(sp[0], sp[1], sp[2], sp[3])
		var al := TextureRect.new()
		al.texture = at
		al.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var f: float = Acilis.NOKTA_BOY * lk / sp[3]
		al.size = Vector2(sp[2], sp[3]) * f
		al.position = lg.position + (lg.size - ls * lk) * 0.5 + Acilis.NOKTA * lk - Vector2(sp[4], sp[5]) * f
		kok.add_child(al)
	var ck := ReferenceRect.new()
	ck.border_color = Color("b98c55")
	ck.border_width = 6
	ck.editor_only = false
	ck.position = Vector2(12, 12)
	ck.size = Vector2(BOY - 24, BOY - 24)
	kok.add_child(ck)
	main.add_child(sv)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	sv.queue_free()
	return im
