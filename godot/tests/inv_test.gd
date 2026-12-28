extends SceneTree
## Kural denetimi testi: godot --headless --path godot --script res://tests/inv_test.gd
## Her harita türünde oyunu uzun süre oynatır, belirli aralıklarla şunlara bakar:
## canlılar suyun üstünde ya da binanın içinde mi, konumlar geçerli mi, stoklar eksiye düştü mü,
## köylü aynı işte takılı mı. Sonunda bulunan ihlalleri türüne göre sayar. Hepsi 0 olmalı.

const ADIM := 0.1   # 3× akıştaki benzetim adımı (main.gd)
var g: Game
var bad := {}      # tür -> sayı
var sample := {}   # tür -> ilk örnek

func note(k: String, s: String) -> void:
	bad[k] = int(bad.get(k, 0)) + 1
	if not sample.has(k):
		sample[k] = s
	elif sample[k].count(" | ") < 5:
		sample[k] += " | " + s

func place_near(k: String) -> Variant:
	var c := Game.N / 2
	for r in range(3, 18):
		for a in 32:
			var i := c + roundi(cos(a * 0.2) * r)
			var j := c + roundi(sin(a * 0.2) * r)
			if g.can_place(i, j, k):
				var b = g.place(k, i, j)
				if b != null:
					b.done = true
					g.built(b)
					return b
	return null

func check_pos(kind: String, o: Dictionary, land_only: bool) -> void:
	var x: float = o.x
	var y: float = o.y
	if is_nan(x) or is_nan(y) or is_inf(x) or is_inf(y):
		note(kind + ": geçersiz konum", str(o.get("t", o.get("kind", ""))))
		return
	var i := floori(x)
	var j := floori(y)
	if not g.inb(i, j):
		note(kind + ": harita dışında", "%s %.1f,%.1f" % [o.get("t", o.get("kind", "")), x, y])
		return
	if land_only and g.T(i, j).t == "w":
		var jb = o.get("job")
		var yo = o.path if o.get("path") is Array else o.get("wp")   # köylüde wp silahtır, yol değil
		note(kind + ": suyun üstünde", "%s %.2f,%.2f tx=%s yol=%s iş=%s" % [o.get("t", o.get("kind", o.get("name", ""))), x, y, str(o.get("tx")), str(yo).left(60) if yo is Array else "-", (jb.type + "/" + str(jb.get("ph", ""))) if jb != null else "-"])
	var b = g.bld_at[j * Game.N + i]
	if not (kind in ["köylü", "akıncı", "kurt", "ayı"]) and b != null and b.done and not (b.k in ["field", "road", "trap", "pen"]) and not Game.WALLS.has(b.k):
		if o.get("pen") == null:
			note(kind + ": binanın içinde", "%s %s üstünde" % [o.get("t", o.get("kind", "")), b.k])

var last := {}   # köylü id -> [iş imzası, x, y, süre]

func check_all(dt: float) -> void:
	for v in g.vil:
		if v.get("hidden", false):
			continue
		check_pos("köylü", v, true)
	for d in g.deer:
		check_pos("geyik", d, true)
	for a in g.wild:
		if a.pen == null:
			check_pos("yabani", a, true)
	for w in g.wolves:
		check_pos("kurt", w, true)
	for w in g.bears:
		check_pos("ayı", w, true)
	for w in g.raiders:
		check_pos("akıncı", w, true)
	for w in g.dogs:
		if not w.get("run", false):   # kovalarken düşmana doğrudan koşar
			check_pos("köpek", w, true)
	for k in g.st:
		var n = g.st[k]
		if (n is float or n is int) and (n < 0 or is_nan(float(n))):
			note("stok eksi: " + k, str(n))
	# takılı kalan köylü: aynı iş, aynı yer, 3 günden uzun
	for v in g.vil:
		var j = v.job
		var sig := "-" if j == null else "%s/%s" % [j.type, j.get("ph", "")]
		var id: int = v.get("id", 0)
		var L = last.get(id)
		if sig.begins_with("watch") or sig.begins_with("sleep"):
			continue   # kulede nöbet ve (hastanın) uykusu uzun sürer
		if L != null and L[0] == sig and absf(L[1] - v.x) < 0.05 and absf(L[2] - v.y) < 0.05 and sig != "-" and not v.get("hidden", false):
			L[3] += dt
			if L[3] > Game.DAY * 3 and not L[4]:
				L[4] = true
				note("takılı köylü", "%s iş=%s %.1f,%.1f yol=%d" % [v.name, sig, v.x, v.y, v.path.size()])
		else:
			last[id] = [sig, v.x, v.y, 0.0, false]

func run_map(mt: String, sd: int, df: int) -> void:
	g = Game.new()
	g.mtype = mt
	g.diff = df
	g.seed_override = sd
	g.fresh_game()
	last = {}
	g.st.w = 400
	g.st.s = 200
	g.kp = 80
	for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar", "kopek", "age1", "evcil", "yay", "cakmak", "kuyu", "ekmek"]:
		g.research(k)
	for k in ["ogut", "firin", "gergi", "odunluk", "store", "hut", "hut", "lodge", "fish", "pen", "well", "field", "field", "pottery"]:
		place_near(k)
	for i in 8:
		g.add_vil(Game.N / 2 + 0.5, Game.N / 2 + 1.5)
	g.want = {"wood": 2, "stone": 1, "gather": 2, "water": 2, "farm": 1, "hunt": 2, "fish": 1, "potter": 1, "tool": 0, "tailor": 0, "heal": 0, "herd": 1}
	g.assign_roles()
	var gun := int(Game.DAY / ADIM)
	for s in gun * 30:   # 30 gün
		g.update(ADIM)
		if s == int(gun * 1.1):
			g.mammoth_migration()
		if s == int(gun * 2.2):
			g.spawn_bear()
		if s == int(gun * 3.3) and df > 0:
			g.spawn_raid()
		if s % 5 == 0:
			check_all(5 * ADIM)
		if g.over:
			break
	print("%s/%d/%d: gün %d, köylü %d, geyik %d, yabani %d" % [mt, sd, df, g.day, g.vil.size(), g.deer.size(), g.wild.size()])

## -- 0 ya da -- 1: oyunların yalnız bir yarısı; -- tek <0-9>: tek oyun (on parça yan yana koşabilir)
func _init() -> void:
	var yari := OS.get_cmdline_user_args()
	var sd := 1000
	for mt in Game.MAPS:
		for k in 2:
			sd += 17
			var no := (sd - 1017) / 17
			if yari.is_empty() or (int(yari[1]) == no if yari[0] == "tek" else int(yari[0]) == k):
				run_map(mt, sd, 1 + k % 2)
	print("---- ihlaller ----")
	if bad.is_empty():
		print("HİÇ YOK: OK")
	for k in bad:
		print("%s: %d  (örnek: %s)" % [k, bad[k], sample[k]])
	quit()
