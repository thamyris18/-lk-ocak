extends SceneTree
## Ekransız simülasyon testi: godot --headless --path godot --script res://tests/sim_test.gd

var g: Game
var log := []

func place_near(k: String) -> Variant:
	var c := Game.N / 2
	for r in range(3, 16):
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

func run(sec: float) -> void:
	for step in int(sec / 0.05):
		g.update(0.05)
		if g.over:
			return

func _init() -> void:
	g = Game.new()
	g.toast.connect(func(m, w): log.append(m))
	g.fresh_game()
	g.st.w = 600
	g.st.s = 300
	g.kp = 40
	print("vahşi: ", _wild_count())
	for k in ["kemik", "deri", "kurutma", "otlar", "ruhlar", "kopek", "age1", "evcil", "yay", "cakmak"]:
		if not g.research(k):
			print("ARAŞTIRILAMADI: ", k, " ", g.tech_why(g.tech_def(k)))
	print("çağ ", Game.AGES[g.age], " alet seviyesi ", g.tool_tier, " bilgi ", g.kp, " vahşi: ", _wild_count())
	for k in ["lodge", "lodge", "fish", "store", "workshop", "tailor", "rack", "healer", "totem", "pen", "hut", "hut", "hut"]:
		if place_near(k) == null:
			print("KURULAMADI: ", k)
	print("köpek: ", g.dogs.size())
	for i in 6:
		g.add_vil(Game.N / 2 + 0.5, Game.N / 2 + 1.5)
	g.st.b = 6
	g.st.h = 6
	g.want = {"wood": 1, "stone": 1, "gather": 1, "farm": 0, "hunt": 4, "fish": 0, "potter": 0, "tool": 1, "tailor": 1, "heal": 1, "herd": 1}
	g.assign_roles()
	g.vil[0].sick = 1
	run(400)
	print("gün ", g.day, " köylü ", g.vil.size(), " yiyecek ", g.st.f, " alet ", g.st.t, " giysi ", g.st.c, " deri ", g.st.h, " kemik ", g.st.b, " evcil ", g.wild.filter(func(a): return a.pen != null).size(), " hasta ", g.vil.filter(func(v): return v.sick).size())
	g.spawn_bear()
	g.t = (g.day + 0.35) * Game.DAY
	g.spawn_raid()
	var tr := []
	for step in 2400:
		g.update(0.05)
		if step % 200 == 0:
			tr.append("%dayı/%dakın/%dköylü" % [g.bears.size(), g.raiders.size(), g.vil.size()])
		if g.over:
			break
	print("saldırı: ", " ".join(tr))
	g.kp += 20
	for k in ["kazik", "age2", "saban", "dokuma", "bakir"]:
		if not g.research(k):
			print("ARAŞTIRILAMADI: ", k, " ", g.tech_why(g.tech_def(k)))
	g.day = 59
	g.t = 60 * Game.DAY - 0.1
	run(1)
	print("çağ ", Game.AGES[g.age], " vahşi: ", _wild_count())
	var d := g.ser()
	var g2 := Game.new()
	print("kayıt-yükleme: ", g2.load_data(JSON.parse_string(JSON.stringify(d))), " köylü ", g2.vil.size(), " vahşi ", g2.wild.size(), " çağ ", g2.age, " köpek ", g2.dogs.size())
	var bad := log.filter(func(m): return "öldü" in m)
	print("ölümler: ", bad)
	print("bilgi kazancı: ", log.filter(func(m): return m.begins_with("+")).size(), " · son: ", log.slice(-6))
	quit()

func _wild_count() -> String:
	var c := {}
	for a in g.wild:
		c[a.t] = c.get(a.t, 0) + 1
	return str(c)
