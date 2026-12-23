extends RefCounted
## Harita önizlemesi (Yeni kabile penceresi): seçilen tohum ve türün gerçek zeminini oyunu kurmadan üretir (tek=false: beş türü de, denetim için).
## Game.gen_world ile aynı sayı dizisini izler: görünen harita, oynanacak haritadır (fix_test bunu denetler).
## gen_world'de tür başına değişen yalnız eşiklerdir; pahalı gürültü bir kez hesaplanır. İş karelere bölünür, ekran donmaz.
## gen_world değişirse burası da değişmeli.

const N := 192            # Game.NEW_N
const ALAN := 112         # resimde görünen kenar: köyün çevresi (bütün harita küçükte hep aynı benek gibi duruyordu)
const DILIM := 9          # bir karede en az bu kadar ms; yavaş telefonda kare süresinin yarısı (en çok 45)
signal hazir(tur: String)
var im := {}              # tür -> Image (r su, g tepe, b ağaç, a kaya)
var say := {}             # tür -> görünen alandaki {w, tree, rock, bush}
var iptal := false

var _agac: SceneTree      # null ise beklemeden üretir (test)
var _t0 := 0
var _pay := DILIM

func _ara() -> void:
	if _agac != null and Time.get_ticks_msec() - _t0 >= _pay:
		await _agac.process_frame
		_pay = clampi(roundi(_agac.root.get_process_delta_time() * 500.0), DILIM, 45)
		_t0 = Time.get_ticks_msec()

func uret(tohum: int, once: String, agac: SceneTree = null, tek := false) -> void:
	_agac = agac
	_t0 = Time.get_ticks_msec()
	var durum := [tohum]
	var r := func() -> float:
		durum[0] = (durum[0] * 16807) % 2147483647
		return float(durum[0] - 1) / 2147483646.0
	var ns := []
	for q in 4:
		ns.append(Game.make_noise(r))
		await _ara()
	var n1: Callable = ns[0]
	var n2: Callable = ns[1]
	var n4: Callable = ns[3]
	var bas: int = durum[0]   # gürültüden sonraki yer: her tür buradan sürer
	var c := N / 2.0
	var E := PackedFloat64Array()
	var F := PackedFloat64Array()
	var H := PackedByteArray()
	E.resize(N * N)
	F.resize(N * N)
	H.resize(N * N)
	for j in N:
		for i in N:
			var d := Vector2(i - c, j - c).length()
			var e: float = n1.call(i, j, 7.0) * 0.5 + n2.call(i, j, 3.0) * 0.2 + n4.call(i + 300, j + 300, 18.0) * 0.3
			if d < 7:
				e += 0.3 * (1 - d / 7.0)
			var k := j * N + i
			E[k] = e
			F[k] = n4.call(i, j, 4.5)
			if d >= 24.0 and n1.call(i + 900, j + 900, 11.0) > 0.71 - minf(0.05, (d - 24.0) / 600.0):
				H[k] = 1
		if iptal:
			return
		await _ara()
	var sira := [once]
	for m in Game.MAPS:
		if m != once and not tek:
			sira.append(m)
	for m in sira:
		durum[0] = bas
		await _tur(m, r, n2, E, F, H)
		if iptal:
			return
		hazir.emit(m)

func _tur(mt: String, r: Callable, n2: Callable, E: PackedFloat64Array, F: PackedFloat64Array, H: PackedByteArray) -> void:
	var M: Dictionary = Game.MAPS[mt]
	var c := N / 2.0
	var s := PackedByteArray()   # 0 çimen, 1 su, 2 sığ geçit, 3 kum ya da köy toprağı
	s.resize(N * N)
	var es: float = M.w - 0.07
	for k in N * N:
		if E[k] < es:
			s[k] = 1
	await _ara()
	# küçük göletler kurur (Game._drop_ponds)
	var iz := PackedByteArray()
	iz.resize(N * N)
	for q0 in N * N:
		if s[q0] != 1 or iz[q0] == 1:
			continue
		var g := PackedInt32Array([q0])
		iz[q0] = 1
		var h := 0
		while h < g.size():
			var q := g[h]
			h += 1
			var x := q % N
			for m: int in [q - 1 if x > 0 else -1, q + 1 if x < N - 1 else -1, q - N, q + N]:
				if m >= 0 and m < N * N and iz[m] == 0 and s[m] == 1:
					iz[m] = 1
					g.append(m)
		if g.size() < 14:
			for q in g:
				s[q] = 0
	await _ara()
	# akarsu (Game._gen_river, sürüm 3)
	var yatay: bool = r.call() < 0.5
	var yan := 1.0 if r.call() < 0.5 else -1.0
	var off: float = yan * (15.0 + r.call() * 8.0)
	var ph: float = r.call() * TAU
	var amp: float = 6.0 + r.call() * 6.0
	var gecit := []
	var fk := 20 + int(r.call() * 15)
	while fk < N - 10:
		gecit.append(fk)
		fk += 35 + int(r.call() * 25)
	var ph2: float = r.call() * TAU
	for u in N:
		var mid: float = c + off + sin(u / 23.0 + ph) * amp + (n2.call(u, 50, 14.0) - 0.5) * 10.0 + sin(u / 8.5 + ph2) * 3.2
		var w: float = 1.0 + n2.call(u, 7, 7.0) * 2.4
		var gc := false
		for f in gecit:
			gc = gc or absi(u - f) <= 1
		for v in range(floori(mid - w), ceili(mid + w) + 1):
			var i: int = u if yatay else v
			var j: int = v if yatay else u
			if i < 0 or j < 0 or i >= N or j >= N or Vector2(i - c, j - c).length() < 11.0:
				continue
			s[j * N + i] = 2 if gc else 1
	await _ara()
	# tepeler su ve geçit dışında; suyun kıyısı kumdur, kaynak çıkmaz
	var kum := PackedByteArray()
	kum.resize(N * N)
	var su := 0
	var a0 := (N - ALAN) / 2
	var a1 := a0 + ALAN
	for k in N * N:
		if s[k] != 1:
			continue
		var x := k % N
		if x >= a0 and x < a1 and k / N >= a0 and k / N < a1:
			su += 1
		for b in range(-1, 2):
			for a in range(-1, 2):
				var m := k + b * N + a
				if x + a >= 0 and x + a < N and m >= 0 and m < N * N:
					kum[m] = 1
	await _ara()
	var px := PackedByteArray()
	px.resize(N * N * 4)
	var n := {"w": su, "tree": 0, "rock": 0, "bush": 0}
	for j in N:
		for i in N:
			var k := j * N + i
			if s[k] == 1:
				px[k * 4] = 255
				continue
			var tepe: bool = H[k] == 1 and s[k] != 2
			if tepe:
				px[k * 4 + 1] = 255
			if kum[k] == 1 or i < 1 or j < 1 or i >= N - 1 or j >= N - 1:
				continue
			var d := Vector2(i - c, j - c).length()
			if d < 3.2:
				continue
			var ne := ""
			if tepe:
				if r.call() < 0.22:
					ne = "rock"
				elif r.call() < 0.05:
					ne = "tree"
			elif F[k] > M.tt and r.call() < M.tp:
				ne = "tree"
			elif E[k] > M.rt and r.call() < M.rp:
				ne = "rock"
			elif r.call() < M.ts:
				ne = "tree"
			elif r.call() < (0.09 if F[k] > 0.45 else 0.04) * M.bm:
				ne = "bush"
			if ne != "":
				r.call()   # boy ve resim
				r.call()
				if i >= a0 and i < a1 and j >= a0 and j < a1:
					n[ne] += 1
				if ne != "bush":
					px[k * 4 + (2 if ne == "tree" else 3)] = 255
		if iptal:
			return
		await _ara()
	var g2 := Image.create_from_data(N, N, false, Image.FORMAT_RGBA8, px)
	g2.generate_mipmaps()
	im[mt] = g2
	say[mt] = n

## seçilen haritanın dökümü: [simge, ad, 0–1 doluluk]
func dokum(mt: String) -> Array:
	var n: Dictionary = say.get(mt, {})
	if n.is_empty():
		return []
	return [["ic_wood", "Odun", n.tree / 4100.0], ["ic_stone", "Taş", n.rock / 1450.0], ["ic_drop", "Su", n.w / 2500.0], ["ic_berry", "Meyve", n.bush / 440.0]]

## baklava biçiminde harita (oyundaki bakış açısı); ortasında köyün ateşi
class Resim extends Control:
	var en := 100.0
	var var_mi := false
	func _init(w: float) -> void:
		en = w
		custom_minimum_size = Vector2(w, w * 0.5)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		material = ShaderMaterial.new()
		material.shader = load("res://scripts/harita_on.gdshader")
		material.set_shader_parameter("w", w)
		material.set_shader_parameter("n_tiles", float(N))
		material.set_shader_parameter("en", float(ALAN))
	func ver(i: Image) -> void:
		var_mi = i != null
		if i != null:
			material.set_shader_parameter("dm", ImageTexture.create_from_image(i))
		material.set_shader_parameter("hazir", i != null)
		queue_redraw()
	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(en / 2, 0), Vector2(en, en / 4), Vector2(en / 2, en / 2), Vector2(0, en / 4)]), Color.WHITE)
