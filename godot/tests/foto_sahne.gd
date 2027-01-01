extends SceneTree
## Bütün kart sahneleri büyük boyda, adlarıyla (elde tutulan, bakış yönü, havada duran gözle denetlenir): FOTO=<klasör> xvfb-run … godot … -s tests/foto_sahne.gd -- [sayfadaki satır]
func _init() -> void: tara()
func tara() -> void:
	await process_frame
	root.size = Vector2i(1688, 780)
	root.content_scale_size = Vector2i(1688, 780)
	var FD := OS.get_environment("FOTO"); DirAccess.make_dir_recursive_absolute(FD)
	OS.set_environment("ILKOCAK_DENEME", "#demo")
	var m = load("res://main.tscn").instantiate(); root.add_child(m)
	for i in 6: await process_frame
	m.g.speed = 0
	root.content_scale_factor = 1.0
	var S = load("res://scripts/sahne.gd")
	var ks: Array = S.S.keys()
	var kat := CanvasLayer.new(); kat.layer = 100; root.add_child(kat)
	var bg := ColorRect.new(); bg.color = Color("20140c"); bg.size = Vector2(1920, 900); kat.add_child(bg)
	bg.scale = Vector2.ONE * minf(1.0, kat.get_viewport().get_visible_rect().size.x / 1692.0)
	for s in ceili(ks.size() / 8.0):
		for c in bg.get_children(): c.queue_free()
		for q in 8:
			if s * 8 + q >= ks.size(): break
			var h: Control = m.ui._sahne(178)
			bg.add_child(h)
			h.position = Vector2(4 + (q % 2) * 844, 2 + (q / 2) * 195); h.size = Vector2(836, 178)
			h.ad = ks[s * 8 + q]
			var l := Label.new(); l.text = ks[s * 8 + q]; l.position = h.position + Vector2(6, 172); l.add_theme_font_size_override("font_size", 13); bg.add_child(l)
		for i in 8: await process_frame
		root.get_texture().get_image().save_png(FD + "/s%02d.png" % s)
	print(ks.size(), " sahne")
	quit()
