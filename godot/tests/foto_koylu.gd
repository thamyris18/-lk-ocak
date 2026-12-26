extends "res://tests/foto_yapi.gd"
var idx := 0
var CK := 6
func yeri() -> Vector2:
	var c := idx % sutun; var r := idx / sutun
	idx += 1
	return Vector2(-gen * 0.5 + (c + 0.5) * gen / sutun, -yuk * 0.5 + (r + 0.75) * yuk / satir)
var sutun := 14
var satir := 8
var gen := 2000.0 / 3.4
var yuk := 1200.0 / 3.4
func kisi(ad: String, tip: String, job, o := {}) -> Dictionary:
	var e := yeri() + orta
	var w := Vector2((e.x / 32.0 + e.y / 16.0) / 2.0, (e.y / 16.0 - e.x / 32.0) / 2.0)
	var v: Dictionary = g.add_vil(w.x, w.y, tip == "c")
	v.sx = "f" if tip.begins_with("f") else "m"
	v.lk = int(o.get("lk", idx))
	v.age = 70.0 if tip.ends_with("y") else (8.0 if tip == "c" else 28.0)
	v.grow = 0.5 if tip == "c" else 0.0
	v.job = job
	v.an = 0.37 * idx
	v.cold = false; v.sick = 0; v.fat = 0.0
	if job != null and not job.has("ph"): job.ph = "work"
	for k in o: v[k] = o[k]
	if o.has("yol"):
		v.path = [Vector2(w.x + o.yol.x, w.y + o.yol.y)]
		var ek: Vector2 = Game.iso_v(v.path[0]) - Game.iso(w.x, w.y)
		v.face = -1 if ek.x < 0 else 1
		v.af = 0.9 + idx * 0.8
		v.erase("yol")
	adlar.append([e + Vector2(-45, 9), ad])
	return v
const YON6 := [Vector2(3, 0), Vector2(0, 3), Vector2(3, 3), Vector2(-3, 0), Vector2(0, -3), Vector2(-3, -3), Vector2(3, -3)]
func isler() -> void:
	var T := ["m", "f"]
	var t := {"k": "tree"}
	for tp in T:
		for e in [["ağaç", {"type": "gather", "node": {"k": "tree"}}, "wood"], ["taş", {"type": "gather", "node": {"k": "rock"}}, "stone"], ["meyve", {"type": "gather", "node": {"k": "bush"}}, "gather"], ["yar", {"type": "yar"}, "wood"],
				["öğüt", {"type": "zin", "k": "ogut"}, "ogut"], ["fırın", {"type": "zin", "k": "firin"}, "firin"], ["derici", {"type": "zin", "k": "derici"}, "derici"], ["dokuma", {"type": "zin", "k": "doku"}, "doku"], ["ot", {"type": "ot"}, "ot"], ["dik", {"type": "dik"}, "orman"],
				["kazı", {"type": "kaz"}, "stone"], ["bakım", {"type": "bakim"}, ""], ["inşa", {"type": "build"}, ""], ["ek", {"type": "farm", "what": "plant"}, "farm"], ["biç", {"type": "farm", "what": "harvest"}, "farm"], ["şaman", {"type": "shaman", "ph": "rit"}, "shaman"],
				["göm", {"type": "bury", "ph": "work"}, ""], ["su", {"type": "water", "ph": "draw"}, "water"], ["çömlek", {"type": "clay", "ph": "shape"}, "potter"], ["kil", {"type": "clay", "ph": "dig"}, "potter"], ["alet", {"type": "craft"}, "tool"], ["dikiş", {"type": "craft"}, "tailor"],
				["nöbet", {"type": "watch"}, "guard"], ["şifa", {"type": "heal"}, "heal"], ["havan", {"type": "heal", "ot": true}, "heal"], ["evcil", {"type": "tame"}, "herd"], ["otur", {"type": "rest", "ph": "sit"}, ""], ["uyku", {"type": "sleep", "ph": "in", "sx": 1}, ""],
				["saklan", {"type": "hide", "ph": "in", "sx": 1}, ""], ["eltut", {"type": "dugun", "ph": "sit"}, ""], ["yardım", {"type": "yardim", "k": "x"}, ""], ["çırak", {"type": "yardim", "k": "cirak"}, ""], ["dans", {"type": "dance"}, ""], ["ocak", {"type": "hearth", "ph": "sit"}, ""], ["devşir", {"type": "devsir", "b": {"k": "bahce"}}, "gather"]]:
			var v := kisi(e[0], tp, e[1].duplicate(true), {"role": e[2]})
			if idx % 2: v.face = -1
	for tp in ["my", "fy", "c", "c"]:
		for e in [["boş", null], ["ocak", {"type": "hearth", "ph": "sit"}], ["dans", {"type": "dance"}], ["uyku", {"type": "sleep", "ph": "in", "sx": 1}], ["oyun0", {"type": "oyun", "n": 3}], ["yardım", {"type": "yardim", "k": "x"}], ["kar", {"type": "kis", "k": "kar"}]]:
			if tp != "c" and e[0] in ["oyun0", "kar"]: continue
			kisi(e[0], tp, null if e[1] == null else e[1].duplicate(true))
func yukler() -> void:
	for r in [["w", ""], ["s", ""], ["f", "berry"], ["f", "grain"], ["et", "meat"], ["f", "fish"], ["wa", ""], ["p", "clay"], ["h", "deri"], ["b", "kemik"], ["cu", "cevher"], ["ta", "grain"], ["ot", ""], ["f", "milk"]]:
		for y in 6:
			kisi("%s %s" % r if r[1] != "" else r[0], ["m", "f"][y % 2], {"type": "x", "ph": "go"}, {"carry": {"r": r[0], "k": r[1], "n": 2 if y % 3 else 1}, "yol": YON6[y]})
	for r in ["w", "s", "ta", "et"]:
		for y in 7:
			kisi("araba " + r, ["m", "f"][y % 2], {"type": "x", "ph": "go"}, {"carry": {"r": r, "k": "", "n": 5}, "yol": YON6[y]})
func yuruyus() -> void:
	for tp in ["m", "f", "my", "fy", "c"]:
		for y in 7:
			kisi("yürü", tp, null, {"yol": YON6[y]})
		for y in 7:
			kisi("kışlık", tp, null, {"yol": YON6[y], "kg": true})
	for y in 14:
		kisi("dur", ["m", "f"][y % 2], null, {"kg": y > 6})
	for y in 14:
		kisi("hal", ["m", "f"][y % 2], null, {"sick": 1 if y < 4 else 0, "cold": y in [4, 5, 6], "hp": 40 if y in [7, 8] else 100, "cr": "aglama" if y in [9, 10] else "", "insp": g.day if y in [11, 12] else -1})
func savas() -> void:
	for ar in [false, true]:
		for w in [["", 0], ["mizrak", 0], ["mizrak", 1], ["mizrak", 2], ["mizrak", 3], ["yay", 0], ["yay", 2], ["topuz", 0], ["topuz", 1], ["topuz", 2], ["topuz", 3], ["sapan", 0]]:
			for d in [["dur", {"type": "watch"}], ["vur", {"type": "fight"}], ["yürü", null], ["yürü", null]]:
				var o := {"role": "hunt" if not ar else "guard", "wp": w[0], "wl": w[1], "sh": ar and w[0] in ["mizrak", "topuz"], "ar": ar}
				if d[0] == "yürü": o.yol = YON6[(idx * 3) % 7]
				kisi("%s%d %s" % [w[0], w[1], d[0]], ["m", "f"][idx % 2], null if d[1] == null else d[1].duplicate(), o)
func tara() -> void:
	await kur()
	for ad in OS.get_cmdline_user_args():
		var p := ad.split(",")
		adlar.clear(); g.vil.clear(); idx = 0
		g.wild.clear(); g.dogs.clear()
		g.age = int(p[1]); g.day = Game.SDAYS * int(p[2]) + 4 + Game.SDAYS * 4
		g.t = (g.day + 0.4) * Game.DAY
		g.snow = 1.0 if int(p[2]) == 3 else 0.0
		for k in ["tekerlek", "sal", "bakir_zirh", "saban"]:
			g.tech.erase(k)
			if p.size() > 3 and p[3] == "1": g.tech[k] = 1
		g.bld.clear(); g.bld_at.fill(null)
		koy("fire", c0.x + 26, c0.y + 26)
		call(p[0])
		m.ground.refresh()
		await bekle(6)
		m.cam.zoom = Vector2.ONE * 3.4; m.cam.position = orta
		await bekle(6)
		m.cam.zoom = Vector2.ONE * 3.4; m.cam.position = orta
		await cek(ad)
	quit()
