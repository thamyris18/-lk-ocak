extends SceneTree
# mag_foto.gd -- <çıktı> <ad:kayıt:günkayması:saat:di:dj:zoom:kip>...  (mağaza çekimi 1920x1080)
# 2: EN=570 "bh:kay/b23.json:0:0.4:0.6:0.2:1.75:-"  5: EN=610 "ag:kay/b58.json:0:0.4:0:0:2:agac"  7: "hik:og1i.json:0:0.4:1:1:1.9:o_h_geyik" (kayıtlar bot köyleri: 23, 58. gün ve büyük köy)
var m
var OLC := Vector2i(int(OS.get_environment("EN")), int(OS.get_environment("EN")) * 9 / 16) if OS.get_environment("EN") != "" else Vector2i(764, 430)
var a
func cek(ad: String) -> void:
	for q in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [a[0], ad])
func _init() -> void:
	olc()
func olc() -> void:
	await process_frame
	root.size = Vector2i(1920, 1080)
	a = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	for n in range(1, a.size()):
		var p: PackedStringArray = a[n].split(":")
		DirAccess.copy_absolute("/tmp/olc/" + p[1], ProjectSettings.globalize_path("user://mag.json"))
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		for q in 5:
			await process_frame
		m._load("user://mag.json")
		m._yuklendi()
		var g = m.g
		var ui = m.ui
		if ui.acilis_acik():
			ui.acilis.kapat(1)
		ui.back_box.visible = false
		for md in ui.modals:
			md[0].visible = false
		g.raid_at = 99999
		root.content_scale_size = Vector2i(844, 475)
		g.day += int(p[2])
		g.t = (g.day + float(p[3]) - 0.033) * Game.DAY
		g.speed = 1
		if g.season() == 3:
			g.snow = 1.0
		for q in 90:
			g.update(0.1)
			g.event = null
			g.weather = null
			if g.over:
				break
		g.speed = 0
		ui.render_event()
		g.fx.clear()
		ui.haber_p.visible = false
		var f = g.fire()
		m.view.follow = null
		m.cam.zoom = Vector2.ONE * float(p[6])
		if p[7] == "tap":
			g.imece.tap.ev = 4
			g.imece.tap.em = -99.0
		m.cfg.ui = 2
		root.content_scale_size = OLC
		var o = g.imece.tap if p[7] == "tap" else f
		m.cam.position = Game.iso(o.i + float(p[4]), o.j + float(p[5]))
		if p[7] == "agac":
			ui.tree.open()
			for bt in ui.tree.find_children("*", "Button", true, false):
				if bt.text.strip_edges() == "Buluşlar":
					bt.pressed.emit()
		elif p[7] == "insa":
			ui.open_sheet(ui.build_sheet)
		elif p[7].begins_with("o_"):
			g.event = g.make_event(p[7].substr(2))
			ui.render_event()
		elif p[7].begins_with("k_"):
			ui.open_kabile(p[7].substr(2))
		ui.haber_p.modulate.a = 0.0
		for q in (12 if p[7].begins_with("o_") else 3):
			await process_frame
		for l in ui.find_children("*", "Label", true, false):
			if l.text.begins_with("İpucu · "):
				var pk = l
				while pk != null and not pk is PanelContainer:
					pk = pk.get_parent()
				if pk != null:
					pk.visible = false
		root.content_scale_size = OLC
		await cek(p[0])
		m.queue_free()
		for q in 4:
			await process_frame
	quit()
