extends SceneTree
# vit_foto.gd -- <çıktı> <sahne>...   mağaza vitrini: oyunun manzara sahneleri, 1920x1080
const SH := {
	"kur": ["acilis", [["b_hut", 0.93, 0.80, 0.36], ["b_hut_v2", 0.60, 0.745, 0.27], ["camp_tent", 0.755, 0.735, 0.24], ["b_store", 0.43, 0.79, 0.31], ["b_hut_v1", 0.10, 0.83, 0.38], ["b_totem", 0.27, 0.80, 0.36],
		["@m4", 0.36, 0.91, 0.215, false, "carryb", "b_wood"], ["@f5", 0.215, 0.90, 0.205, false, "carry", "c_berry"], ["@f2", 0.545, 0.90, 0.2, false, "sit", ""], ["*ates", 0.60, 0.915, 0.19], ["@m7", 0.66, 0.90, 0.2, true, "sit", ""], ["@c1", 0.735, 0.935, 0.15, true, "dance", ""], ["@m1", 0.82, 0.90, 0.215, true, "idle", "hammer"], ["dog_sit", 0.475, 0.96, 0.09]]],
	"av": ["gun_v", [["r_pine", 0.06, 0.84, 0.5], ["r_oak1", 0.95, 0.80, 0.5], ["mam_graze0", 0.80, 0.90, 0.46, true], ["mam_walk0", 0.565, 0.80, 0.33, true], ["mam_graze0", 0.40, 0.72, 0.2, true], ["r_rock2", 0.62, 0.95, 0.14], ["r_bush0", 0.93, 0.965, 0.13],
		["@m4", 0.15, 0.92, 0.24, false, "durus", "sl_miz0"], ["@m8", 0.255, 0.95, 0.25, false, "durus", "sl_miz1"], ["@f7", 0.345, 0.895, 0.225, false, "okla", "sl_yay"], ["dog_run0", 0.45, 0.955, 0.1]]],
	"buyuk": ["gun_v", [["b_longhouse_a4_v0", 0.115, 0.775, 0.42], ["b_hut_a4_v2", 0.30, 0.735, 0.27], ["b_anit", 0.50, 0.75, 0.46], ["b_hut_a4_v1", 0.685, 0.735, 0.27], ["b_longhouse_a4_v3", 0.89, 0.78, 0.42], ["b_market", 0.735, 0.865, 0.3], ["*tarla:3:0.2", 0.27, 0.90, 0.13],
		["bison_walk0", 0.075, 0.92, 0.2], ["@f5", 0.40, 0.92, 0.215, false, "carry", "c_grain"], ["@m3", 0.47, 0.945, 0.22, false, "carry", "c_pot"], ["@c1", 0.535, 0.95, 0.155, false, "dance", ""], ["@c2", 0.585, 0.945, 0.15, true, "dance", ""], ["@m9", 0.64, 0.92, 0.22, true, "idle", "staff"], ["@f4", 0.835, 0.93, 0.215, true, "carry", "c_berry"], ["@m1", 0.92, 0.945, 0.225, true, "carryb", "b_wood"], ["dog_sit", 0.70, 0.965, 0.09, true]]],
	"kis": ["kis_v", [["r_pine_snow", 0.05, 0.80, 0.5], ["b_hut_snow", 0.20, 0.81, 0.36], ["b_hut_snow", 0.83, 0.81, 0.37, true], ["b_store_snow", 0.655, 0.755, 0.27], ["b_odunluk_snow", 0.385, 0.76, 0.24], ["@m6", 0.44, 0.90, 0.205, false, "sit", ""], ["*ates", 0.505, 0.915, 0.19], ["@f3", 0.57, 0.90, 0.205, true, "sit", ""], ["@c1", 0.62, 0.935, 0.15, true, "sit", ""], ["@m4", 0.30, 0.92, 0.22, false, "carryb", "b_wood"], ["kardan2", 0.74, 0.93, 0.2], ["@c2", 0.80, 0.945, 0.15, true, "dance", ""], ["*kar", 0, 0, 1]]],
	"savun": ["aksam_v", [["b_hut", 0.09, 0.80, 0.34], ["b_tower", 0.235, 0.79, 0.44], ["b_hut_v2", 0.36, 0.745, 0.25], ["@m8", 0.155, 0.92, 0.225, false, "okla", "sl_yay"], ["@m4", 0.30, 0.94, 0.235, false, "mizrakla", "sl_miz1"], ["@f7", 0.405, 0.905, 0.22, false, "mizrakla", "sl_miz0"], ["@r0", 0.565, 0.945, 0.24, true, "mizrakla", "sl_miz0"], ["@r1", 0.665, 0.905, 0.23, true, "vur", "sl_topuz0"], ["@r3", 0.77, 0.95, 0.275, true, "durus", "reis_balta"], ["@r2", 0.87, 0.91, 0.23, true, "vur", "sl_topuz1"], ["r_pine|a88a6c", 0.965, 0.80, 0.5]]],
}
func _init() -> void:
	olc()
func olc() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args()
	root.size = Vector2i(1920, 1080)
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	root.content_scale_size = Vector2i(1920, 1080)
	for q in 5:
		await process_frame
	var s = load("res://scripts/sahne.gd").new()
	s.ui = m.ui
	s.tam = true
	s.size = Vector2(1920, 1080)
	var cl := CanvasLayer.new()
	cl.layer = 120
	root.add_child(cl)
	cl.add_child(s)
	for ad in a.slice(1):
		var sh: Array = SH[ad]
		for q in sh[1]:
			if not (q[0][0] in ["@", "*"]) and not m.view.SP.has(q[0]):
				print("YOK ", ad, " ", q[0])
		var f := "/tmp/olc/vit/m/%s.png" % sh[0]
		if FileAccess.file_exists(f):
			s._tex[sh[0]] = ImageTexture.create_from_image(Image.load_from_file(f))
		s.ozel = sh
		s.ad = "ozel"
		s._t = 1.4
		cl.follow_viewport_enabled = false
		s.size = root.get_visible_rect().size
		print('BOY ', s.size)
		s.queue_redraw()
		for q in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], ad])
	quit()
