extends SceneTree
## Yürüyüş ve duruş denetimi (~5 sn): basan ayak kayıyor mu, eklem ters dönüyor mu, kare arası sıçrama var mı.
##   godot --headless --path godot --script res://tests/yuruyus_test.gd
## ESKI=<rig.gd yolu>: aynı ölçüyü eski iskelet dosyasıyla yazar (yalnız karşılaştırma, geçti/kaldı demez).
const V := preload("res://scripts/world_view.gd")
const FPS := 60.0
var R            # iskelet betiği
var eski := false
var hata := 0
var say := 0

func ok(ad: String, tamam: bool, ek := "") -> void:
	say += 1
	if not tamam:
		hata += 1
	print("%s  %s%s" % ["OK  " if tamam else "HATA", ad, "" if ek == "" else "  (" + ek + ")"])

## kalçaya göre ayak: [ileri, kalçadan aşağı]
func ayak(P: Dictionary, uz: bool) -> Vector2:
	var th: float = P.thf if uz else P.thn
	var sh := th - float(P.knf if uz else P.knn)
	return Vector2(Rig.THIGH * sin(th) + Rig.SHIN * sin(sh), Rig.THIGH * cos(th) + Rig.SHIN * cos(sh))

## bir kişiyi oyunun kendi kurallarıyla (step_path, adimla) düz yolda yürütür
## dönüş: [kayma payı (yolun ne kadarı ayak kayarak), en büyük açı sıçraması, kalçanın inip çıkması, saniyede döngü]
func yurut(g, tip: String, hiz: float, akis: float, yon: Vector2, k: float, ciz: float) -> Array:
	g.akis = akis
	var o := {"x": 20.0, "y": 60.0, "an": 0.0, "face": 1, "path": [Vector2(20, 60) + yon * 400.0], "af": 0.3}
	var on := [null, null]
	var P0 := {}
	var kay := 0.0
	var yol := 0.0
	var sic := 0.0
	var en_az := 99.0
	var en_cok := -99.0
	var dongu := 0.0
	var KARE := 360
	for n in KARE + 60:
		var af0: float = o.af
		var y0 := Game.iso(o.x, o.y)
		g.step_path(o, akis / FPS, hiz, k)
		var p := Game.iso(o.x, o.y)
		var d: Vector2 = Game.iso_v(o.path[0]) - p
		var P: Dictionary
		if eski:
			P = R.pose(tip, 0.0, o.af, o.ks)
		else:
			P = R.pose(tip, 0.0, o.af, o.ks, V.adim_boyu(o, d) / ciz)
		var y: int = V.yon_bul(d)
		var f := 1.0 if d.x >= 0.0 else -1.0
		var A := [ayak(P, false), ayak(P, true)]
		var boy := maxf(A[0].y, A[1].y) + float(P.hop)
		var yer := []
		for q in 2:
			var a: Vector2 = Vector2(A[q].x, A[q].y - boy)
			if y != 0:
				a = Rig._iz(a.x, a.y, Rig.KALCA * (1.0 if q == 0 else -1.0), y)
			yer.append(p + Vector2(a.x * f, a.y) * ciz)
		if n > 60:
			dongu += fposmod(o.af - af0, TAU) / TAU
			var enk := 99.0
			for q in 2:
				if boy - A[q].y < 1.0 and on[q] != null:   # yere değen (1 pikselden alçak) ayaklardan en az kayanı
					enk = minf(enk, (yer[q] - on[q]).length())
			if enk < 99.0:
				kay += enk
			yol += p.distance_to(y0)
			en_az = minf(en_az, boy)
			en_cok = maxf(en_cok, boy)
			for q in ["thn", "thf", "knn", "knf", "uan", "uaf", "eln", "elf", "lean", "hd"]:
				sic = maxf(sic, absf(P[q] - P0[q]))
		P0 = P
		for q in 2:
			on[q] = yer[q] if boy - A[q].y < 1.0 else null
	return [kay / yol, sic, en_cok - en_az, dongu / (KARE - 1) * FPS]

func _init() -> void:
	var yolu := OS.get_environment("ESKI")
	eski = yolu != ""
	if eski:
		R = GDScript.new()
		R.source_code = FileAccess.get_file_as_string(yolu).replace("class_name Rig", "")
		R.reload()
	else:
		R = Rig
	var g = Game.new()
	var YAN := Vector2(1, -1).normalized()
	var CAPRAZ := Vector2(1, 0)
	print("--- yürüyüş: kayma payı, kare arası en büyük açı, kalça iniş çıkışı (piksel), saniyede döngü")
	for e in [["yetişkin 1×", "walk", 1.7, 1.0, 1.0, 1.0, 0.12], ["aç 1×", "walk", 1.25, 1.0, 1.0, 1.0, 0.12], ["yaşlı 1×", "elder", 1.445, 1.0, 0.8, 1.0, 0.12], ["çocuk 1×", "walk", 1.36, 1.0, 0.7, 0.7, 0.12],
			["yük 1×", "carry", 1.7, 1.0, 1.0, 1.0, 0.12], ["hasta 1×", "walk", 1.02, 1.0, 1.0, 1.0, 0.12], ["kaçan 1×", "walk", 2.3, 1.0, 1.0, 1.0, 0.12], ["yetişkin 3×", "walk", 1.7, 3.0, 1.0, 1.0, 0.15], ["yaşlı 3×", "elder", 1.445, 3.0, 0.8, 1.0, 0.15]]:
		for y in [["yandan", YAN], ["önden", CAPRAZ], ["arkadan", -CAPRAZ]]:
			var s := yurut(g, e[1], e[2], e[3], y[1], e[4], e[5])
			var yz := "kayma %%%.1f, açı %.2f, kalça %.1f, döngü %.2f" % [s[0] * 100.0, s[1], s[2], s[3]]
			ok("%s %s" % [e[0], y[0]], eski or (s[0] < float(e[6]) + (0.0 if y[0] == "yandan" else 0.08) and s[1] < 0.45 and s[2] < 3.0), yz)
	print("--- eklem sınırları ve sıçrama: bütün duruşlar")
	var T := ["idle", "walk", "elder", "carry", "carryb", "spear", "dance", "cek", "sabanla", "chop", "mine", "bend", "kneel", "sit", "otur", "masal", "asik", "yont", "anlat", "kurek", "uzan", "eltut", "kaval", "davul", "fish", "fight", "durus", "mizrakla", "okla", "vur", "savur"]
	for tip in T:
		var kotu := ""
		for faz in ([-1.0, 0.0, 1.0] if tip in ["walk", "elder", "carry", "carryb", "spear", "cek", "sabanla"] else [-1.0]):
			for n in 720:
				var P: Dictionary
				if faz < 0.0:
					P = R.pose(tip, n / FPS)
				elif eski:
					P = R.pose(tip, 0.0, n * TAU / 240.0, faz)
				else:
					P = R.pose(tip, 0.0, n * TAU / 240.0, faz, [22.0, 38.0, 90.0][n / 240])
				for q in ["knn", "knf"]:
					if P[q] < 0.0 or P[q] > 2.45: kotu = "%s %.2f" % [q, P[q]]
				for q in ["eln", "elf"]:
					if P[q] < 0.0 or P[q] > 2.6: kotu = "%s %.2f" % [q, P[q]]
				for q in ["thn", "thf"]:
					if P[q] < -1.1 or P[q] > 1.9: kotu = "%s %.2f" % [q, P[q]]
				for q in ["uan", "uaf"]:
					if P[q] < -1.2 or P[q] > 3.1: kotu = "%s %.2f" % [q, P[q]]
				if absf(P.hd) > 0.6: kotu = "hd %.2f" % P.hd
				for q in P:
					if P[q] is float and not is_finite(P[q]): kotu = q + " sayı değil"
		ok("eklem " + tip, eski or kotu == "", kotu)
	print("yürüyüş: %d denetim, %d hata" % [say, hata])
	quit(1 if hata > 0 else 0)
