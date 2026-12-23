extends SceneTree
## docs/gizlilik.html'i oyundaki metinden üretir: -s tests/gizlilik_yaz.gd
func _init() -> void:
	var f := FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../docs/gizlilik.html"), FileAccess.WRITE)
	f.store_string(load("res://scripts/hakkinda.gd").html())
	f.close()
	quit()
