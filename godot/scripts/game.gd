class_name Game
extends RefCounted
## Oyunun tüm durumu ve simülasyonu. Çizim ve arayüz bu sınıfı okur.

signal toast(msg: String, warn: bool)
signal jobs_changed

const N := 128
const DAY := 30.0
const SDAYS := 5
const GROW := 2.0
const YEAR := DAY * SDAYS * 4
const SEASONS := ["İlkbahar", "Yaz", "Sonbahar", "Kış"]
const NAMES := ["Arka", "Tuna", "Ulu", "Kaya", "Ayla", "Bora", "Sungur", "Altay", "Yaren", "Toygar", "Ilgın", "Börü", "Aras", "Gökçe", "Tolun", "Elçin", "Oruç", "Suna", "Batu", "Ece", "Kartal", "Nehir", "Alp", "Dolun", "Yaz", "Atlas", "Umay", "Kopuz", "Çağa", "Tarkan"]
const BD := {
	"hut": {"name": "Kulübe", "cost": {"w": 20, "s": 5}, "work": 10.0, "desc": "Nüfus kapasitesini 3 artırır."},
	"field": {"name": "Tarla", "cost": {"w": 10, "s": 0}, "work": 4.0, "desc": "Çiftçiler eker ve hasat eder. Kışın ekim olmaz."},
	"store": {"name": "Depo", "cost": {"w": 15, "s": 0}, "work": 6.0, "desc": "Toplayıcılar kaynakları buraya da bırakır."},
	"fire": {"name": "Ocak", "cost": {"w": 0, "s": 0}, "work": 0.0, "desc": "Kabilenin kalbi."},
}
const BORDER := ["hut", "field", "store"]
const ROLES := [
	{"k": "wood", "name": "Oduncu", "note": "Ağaç keser"},
	{"k": "stone", "name": "Taşçı", "note": "Kaya kırar"},
	{"k": "gather", "name": "Toplayıcı", "note": "Çalılardan meyve toplar"},
	{"k": "farm", "name": "Çiftçi", "need": "field", "per": 2, "note": "Tarlaları eker, hasat eder"},
]
const ROLE_KIND := {"wood": "tree", "stone": "rock", "gather": "bush"}
const SKILL := {"wood": "wood", "stone": "stone", "gather": "gather", "farm": "farm"}
const KIND_SKILL := {"tree": "wood", "rock": "stone", "bush": "gather"}
const SKN := {"wood": "Odun", "stone": "Taş", "gather": "Toplama", "farm": "Tarım", "build": "İnşaat"}
const GT := {"tree": 2.6, "rock": 3.2, "bush": 2.0}
const CARRY := {"tree": 3, "rock": 2, "bush": 2}
const RK := {"tree": "w", "rock": "s", "bush": "f"}
const TUNIC := ["8a5a32", "a06a3a", "6e4a2c", "9b7b4e", "7d5a3c", "b07a48"]
const DIRS4 := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var seed := 1
var t := 0.0
var day := 0
var st := {}
var want := {}
var speed := 1
var name_idx := 0
var over := false
var first := {}
var food_today := {}
var food_yest := {}
var res: Array = []
var bld: Array = []
var vil: Array = []
var tiles: Array = []
var res_at: Array = []
var bld_at: Array = []
var shore: Array = []
var wd := PackedFloat32Array()


# ---------------- yardımcılar ----------------
static func iso(x: float, y: float) -> Vector2:
	return Vector2((x - y) * 32.0, (x + y) * 16.0)

func inb(i: int, j: int) -> bool:
	return i >= 0 and j >= 0 and i < N and j < N

func T(i: int, j: int) -> Dictionary:
	return tiles[j * N + i]

func is_water(i: int, j: int) -> bool:
	return inb(i, j) and T(i, j).t == "w"

static func d2(ax: float, ay: float, bx: float, by: float) -> float:
	return (ax - bx) * (ax - bx) + (ay - by) * (ay - by)

func season() -> int:
	return int(day / SDAYS) % 4

func day_frac() -> float:
	return fmod(t / DAY, 1.0)

func is_night() -> bool:
	var f := day_frac()
	return f >= 0.86 or f < 0.14

func count(k: String) -> int:
	var n := 0
	for b in bld:
		if b.k == k and b.done:
			n += 1
	return n

func cap() -> int:
	return 2 + 3 * count("hut")

func fire() -> Dictionary:
	return bld[0]

func lvl(v: Dictionary, k: String) -> int:
	return mini(5, int(floor(sqrt(float(v.xp.get(k, 0)) / 3.0))))

func xp_add(v: Dictionary, k: String, n := 1) -> void:
	var before := lvl(v, k)
	v.xp[k] = v.xp.get(k, 0) + n
	var now := lvl(v, k)
	if now > before and now >= 2:
		toast.emit("%s %s becerisinde %d. seviyeye çıktı." % [v.name, SKN[k].to_lower(), now], false)

func mult(v: Dictionary, k: String) -> float:
	return (1.0 + 0.1 * lvl(v, k)) * (1.1 if v.hap > 70 else (0.8 if v.hap < 30 else 1.0)) * (0.85 if v.age >= 55 else 1.0)

func best_skill(v: Dictionary) -> String:
	var b := ""
	var bl := 0
	for k in SKN:
		var l := lvl(v, k)
		if l > bl:
			bl = l
			b = k
	return "%s %d" % [SKN[b], bl] if b != "" else "henüz beceri yok"

static func mood_word(h: float) -> String:
	if h >= 75: return "çok mutlu"
	if h >= 55: return "mutlu"
	if h >= 35: return "durgun"
	if h >= 15: return "mutsuz"
	return "çok mutsuz"

func avg_hap() -> float:
	if vil.is_empty():
		return 0.0
	var s := 0.0
	for v in vil:
		s += v.hap
	return s / vil.size()

func role_def(k: String) -> Dictionary:
	for R in ROLES:
		if R.k == k:
			return R
	return {}

func slots(r: String) -> int:
	var R := role_def(r)
	return R.per * count(R.need) if R.has("need") else 99

func adults() -> Array:
	return vil.filter(func(v): return not v.child)

func free_count() -> int:
	return adults().filter(func(v): return v.role == "").size()

func assign_roles() -> void:
	for R in ROLES:
		want[R.k] = mini(want.get(R.k, 0), slots(R.k))
	var cnt := {}
	for R in ROLES:
		cnt[R.k] = 0
	for v in vil:
		if v.child:
			v.role = ""
			continue
		if v.role != "" and cnt[v.role] < want[v.role]:
			cnt[v.role] += 1
		elif v.role != "":
			v.role = ""
	for R in ROLES:
		while cnt[R.k] < want[R.k]:
			var c := adults().filter(func(v): return v.role == "")
			if c.is_empty():
				break
			var sk: String = SKILL[R.k]
			c.sort_custom(func(a, b): return lvl(a, sk) > lvl(b, sk))
			c[0].role = R.k
			cnt[R.k] += 1


# ---------------- dünya ----------------
static func rng_from(s: int) -> Callable:
	var state := [s]
	return func() -> float:
		state[0] = (state[0] * 16807) % 2147483647
		return float(state[0] - 1) / 2147483646.0

static func make_noise(r: Callable) -> Callable:
	var g := PackedFloat32Array()
	for i in 4096:
		g.append(r.call())
	return func(x: float, y: float, sc: float) -> float:
		x /= sc
		y /= sc
		var xi := floori(x)
		var yi := floori(y)
		var xf := x - xi
		var yf := y - yi
		var sx := xf * xf * (3.0 - 2.0 * xf)
		var sy := yf * yf * (3.0 - 2.0 * yf)
		var a := g[posmod(xi, 64) * 64 + posmod(yi, 64)]
		var b := g[posmod(xi + 1, 64) * 64 + posmod(yi, 64)]
		var c := g[posmod(xi, 64) * 64 + posmod(yi + 1, 64)]
		var d := g[posmod(xi + 1, 64) * 64 + posmod(yi + 1, 64)]
		return (a * (1 - sx) + b * sx) * (1 - sy) + (c * (1 - sx) + d * sx) * sy

func gen_world(sd: int) -> void:
	var r := rng_from(sd)
	var n1 := make_noise(r)
	var n2 := make_noise(r)
	var n3 := make_noise(r)
	var n4 := make_noise(r)
	var c := N / 2.0
	tiles = []
	for j in N:
		for i in N:
			var d := Vector2(i - c, j - c).length()
			var e: float = n1.call(i, j, 7.0) * 0.5 + n2.call(i, j, 3.0) * 0.2 + n4.call(i + 300, j + 300, 18.0) * 0.3
			if d < 7:
				e += 0.3 * (1 - d / 7.0)
			tiles.append({"t": "w" if e < 0.34 else "g", "n": n3.call(i, j, 1.6), "e": e})
	for j in N:
		for i in N:
			var tt := T(i, j)
			if tt.t != "g":
				continue
			for a in range(-1, 2):
				for b in range(-1, 2):
					if is_water(i + a, j + b):
						tt.t = "s"
	for j in N:
		for i in N:
			if T(i, j).t == "g" and Vector2(i - c, j - c).length() < 2.3:
				T(i, j).t = "d"
	shore = []
	for j in N:
		for i in N:
			if is_water(i, j):
				continue
			for dv: Vector2i in DIRS4:
				if is_water(i + dv.x, j + dv.y):
					shore.append({"i": i, "j": j, "wa": dv.x, "wb": dv.y})
					break
	wd = PackedFloat32Array()
	wd.resize(N * N)
	var q: Array[int] = []
	for j in N:
		for i in N:
			if is_water(i, j):
				wd[j * N + i] = 99.0
			else:
				wd[j * N + i] = 0.0
				q.append(j * N + i)
	var h := 0
	while h < q.size():
		var n := q[h]
		h += 1
		var x := n % N
		var y := n / N
		for dv: Vector2i in DIRS4:
			if inb(x + dv.x, y + dv.y):
				var m := (y + dv.y) * N + x + dv.x
				if wd[m] > wd[n] + 1:
					wd[m] = wd[n] + 1
					q.append(m)
	res = []
	res_at = []
	res_at.resize(N * N)
	var add := func(k: String, i: int, j: int) -> void:
		if res_at[j * N + i] != null:
			return
		var mx := 12 if k == "tree" else (20 if k == "rock" else 6)
		var o := {"k": k, "i": i, "j": j, "amt": mx, "max": mx, "sz": 0.85 + r.call() * 0.35, "v": 0 if r.call() < 0.55 else 1, "cl": 0, "rg": 0, "bad": 0.0}
		res.append(o)
		res_at[j * N + i] = o
	for j in range(1, N - 1):
		for i in range(1, N - 1):
			var tt := T(i, j)
			var d := Vector2(i - c, j - c).length()
			if tt.t != "g" or d < 3.2:
				continue
			var f: float = n4.call(i, j, 4.5)
			if f > 0.56 and r.call() < 0.6:
				add.call("tree", i, j)
			elif tt.e > 0.66 and r.call() < 0.2:
				add.call("rock", i, j)
			elif r.call() < 0.025:
				add.call("tree", i, j)
			elif r.call() < (0.09 if f > 0.45 else 0.04):
				add.call("bush", i, j)
	for spec in [["rock", 4, 4.0, 8.0], ["bush", 9, 3.5, 8.0], ["tree", 8, 4.0, 7.0]]:
		var left: int = spec[1]
		var tries := 0
		while left > 0 and tries < 400:
			tries += 1
			var a: float = r.call() * TAU
			var dd: float = spec[2] + r.call() * (spec[3] - spec[2])
			var i := roundi(c + cos(a) * dd)
			var j := roundi(c + sin(a) * dd)
			if inb(i, j) and T(i, j).t == "g" and res_at[j * N + i] == null:
				add.call(spec[0], i, j)
				left -= 1


func fresh_game() -> void:
	seed = int(Time.get_unix_time_from_system() * 1000.0) % 2147483000 + 1
	t = DAY * 0.3
	day = 0
	st = {"w": 25, "s": 8, "f": 30}
	want = {"wood": 1, "stone": 0, "gather": 1, "farm": 0}
	speed = 1
	name_idx = 0
	over = false
	first = {}
	food_today = {}
	food_yest = {"berry": 1}
	bld = []
	vil = []
	gen_world(seed)
	bld_at = []
	bld_at.resize(N * N)
	var c := N / 2
	add_bld("fire", c, c, true)
	add_bld("hut", c + 2, c - 1, true)
	var ks := SKN.keys()
	for k in 5:
		var v := add_vil(c + 0.5 + cos(k * 1.3) * 1.4, c + 0.5 + sin(k * 1.3) * 1.4)
		for n in 2:
			var s: String = ks[randi() % ks.size()]
			v.xp[s] = v.xp.get(s, 0) + 3 + randi() % 10
	assign_roles()

func add_bld(k: String, i: int, j: int, done: bool) -> Dictionary:
	var b := {"k": k, "i": i, "j": j, "prog": BD[k].work if done else 0.0, "done": done, "stage": "empty", "g": 0.0, "cl": 0}
	bld.append(b)
	bld_at[j * N + i] = b
	return b

func add_vil(x: float, y: float, child := false) -> Dictionary:
	var v := {"name": NAMES[name_idx % NAMES.size()], "x": x, "y": y, "job": null, "path": [], "carry": null, "timer": 0.0,
		"hunger": 0, "cool": randf(), "role": "", "hidden": false, "an": randf() * 5, "face": 1,
		"color": TUNIC[(name_idx + 1) % TUNIC.size()], "age": 0.0 if child else 18.0 + randi() % 16,
		"child": child, "grow": 0.0, "hp": 100, "hap": 60.0, "xp": {}}
	name_idx += 1
	vil.append(v)
	return v


# ---------------- yol bulma ----------------
func walk(i: int, j: int) -> bool:
	if not inb(i, j) or T(i, j).t == "w":
		return false
	var b = bld_at[j * N + i]
	return b == null or b.k == "field"

func astar(si: int, sj: int, ti: int, tj: int) -> Variant:
	if not inb(ti, tj) or T(ti, tj).t == "w":
		return null
	si = clampi(si, 0, N - 1)
	sj = clampi(sj, 0, N - 1)
	var S := sj * N + si
	var E := tj * N + ti
	if S == E:
		return []
	var g := PackedFloat32Array()
	g.resize(N * N)
	g.fill(1e9)
	var came := PackedInt32Array()
	came.resize(N * N)
	came.fill(-1)
	var cl := PackedByteArray()
	cl.resize(N * N)
	var heap: Array = []  # [f, n] min-yığın
	var hf := func(n: int) -> float:
		var dx: int = absi(n % N - ti)
		var dy: int = absi(n / N - tj)
		return maxi(dx, dy) + 0.41 * mini(dx, dy)
	g[S] = 0
	_hpush(heap, hf.call(S), S)
	var it := 0
	while not heap.is_empty() and it < 20000:
		it += 1
		var n: int = _hpop(heap)
		if n == E:
			break
		if cl[n]:
			continue
		cl[n] = 1
		var x := n % N
		var y := n / N
		for a in range(-1, 2):
			for b in range(-1, 2):
				if a == 0 and b == 0:
					continue
				var nx := x + a
				var ny := y + b
				if not inb(nx, ny):
					continue
				var m := ny * N + nx
				if m != E and not walk(nx, ny):
					continue
				if a != 0 and b != 0 and (not walk(x + a, y) or not walk(x, y + b)):
					continue
				var ng := g[n] + (1.414 if a != 0 and b != 0 else 1.0)
				if ng < g[m]:
					g[m] = ng
					came[m] = n
					_hpush(heap, ng + hf.call(m), m)
	if came[E] < 0:
		return null
	var p: Array = []
	var k := E
	while k != S:
		p.append(Vector2(k % N + 0.5, k / N + 0.5))
		k = came[k]
	p.reverse()
	return p

static func _hpush(h: Array, f: float, n: int) -> void:
	h.append([f, n])
	var k := h.size() - 1
	while k > 0:
		var p := (k - 1) >> 1
		if h[p][0] <= h[k][0]:
			break
		var tmp = h[p]
		h[p] = h[k]
		h[k] = tmp
		k = p

static func _hpop(h: Array) -> int:
	var top = h[0]
	var l = h.pop_back()
	if not h.is_empty():
		h[0] = l
		var k := 0
		while true:
			var a := 2 * k + 1
			var b := a + 1
			var m := k
			if a < h.size() and h[a][0] < h[m][0]: m = a
			if b < h.size() and h[b][0] < h[m][0]: m = b
			if m == k: break
			var tmp = h[m]
			h[m] = h[k]
			h[k] = tmp
			k = m
	return top[1]

func go_to(v: Dictionary, i: int, j: int) -> bool:
	var p = astar(floori(v.x), floori(v.y), i, j)
	if p == null:
		return false
	v.path = p
	return true

func step_path(o: Dictionary, dt: float, spd: float) -> bool:
	if o.path.is_empty():
		return true
	var sp := spd * dt
	while sp > 0 and not o.path.is_empty():
		var tg: Vector2 = o.path[0]
		var dx: float = tg.x - o.x
		var dy: float = tg.y - o.y
		var d := sqrt(dx * dx + dy * dy)
		if absf(dx - dy) > 0.01:
			o.face = 1 if dx - dy > 0 else -1
		if d <= sp:
			o.x = tg.x
			o.y = tg.y
			o.path.pop_front()
			sp -= d
		else:
			o.x += dx / d * sp
			o.y += dy / d * sp
			sp = 0
	o.an += dt
	return o.path.is_empty()

func move(v: Dictionary, dt: float) -> bool:
	var sp := (1.25 if v.hunger > 0 else 1.7) * (0.85 if season() == 3 else 1.0) * (0.85 if v.age >= 55 else 1.0) * (0.8 if v.child else 1.0)
	return step_path(v, dt, sp)


# ---------------- işler ----------------
func pick_kinds() -> Array:
	var pop := maxi(1, vil.size())
	var s := season()
	var w := 1.0 + maxf(0, 40 - st.w) / 40.0 + (0.7 if s >= 2 else 0.0)
	var r := 0.45 + maxf(0, 20 - st.s) / 25.0
	var f := 1.0 + maxf(0, pop * 6 - st.f) / (pop * 6) * 1.6 + (0.6 if s == 2 else 0.0)
	var x := randf() * (w + r + f)
	var fst := "tree" if x < w else ("rock" if x < w + r else "bush")
	var out := [fst]
	for k in ["bush", "tree", "rock"]:
		if k != fst:
			out.append(k)
	return out

func find_node(v: Dictionary, k: String) -> Variant:
	var lim := 1 if k == "bush" else 2
	var c := res.filter(func(o): return o.k == k and o.amt > 0 and o.cl < lim and o.bad < t)
	c.sort_custom(func(a, b): return d2(a.i, a.j, v.x, v.y) < d2(b.i, b.j, v.x, v.y))
	for n in mini(3, c.size()):
		var o = c[n]
		if go_to(v, o.i, o.j):
			return o
		o.bad = t + 20
	return null

func nearest_drop(v: Dictionary) -> Variant:
	var best = null
	var bd := 1e9
	for b in bld:
		if not b.done or (b.k != "fire" and b.k != "store"):
			continue
		var d := d2(b.i + 0.5, b.j + 0.5, v.x, v.y)
		if d < bd:
			bd = d
			best = b
	return best

func try_build(v: Dictionary) -> bool:
	var open := bld.filter(func(b): return not b.done and vil.filter(func(o): return o.job != null and o.job.type == "build" and o.job.b == b).size() < 2)
	open.sort_custom(func(a, b): return d2(a.i, a.j, v.x, v.y) < d2(b.i, b.j, v.x, v.y))
	if not open.is_empty() and go_to(v, open[0].i, open[0].j):
		v.job = {"type": "build", "b": open[0], "ph": "go"}
		return true
	return false

func try_gather(v: Dictionary, kinds: Array) -> bool:
	for k in kinds:
		var o = find_node(v, k)
		if o != null:
			o.cl += 1
			v.job = {"type": "gather", "node": o, "ph": "go"}
			return true
	return false

func try_farm(v: Dictionary) -> bool:
	var s := season()
	var c := bld.filter(func(b): return b.k == "field" and b.done and b.cl < 1 and (b.stage == "ripe" or (b.stage == "empty" and s != 3)))
	c.sort_custom(func(a, b): return (-50.0 if a.stage == "ripe" else 0.0) + d2(a.i, a.j, v.x, v.y) < (-50.0 if b.stage == "ripe" else 0.0) + d2(b.i, b.j, v.x, v.y))
	for f in c:
		if go_to(v, f.i, f.j):
			f.cl += 1
			v.job = {"type": "farm", "b": f, "ph": "go"}
			return true
	return false

func go_home(v: Dictionary) -> bool:
	var home = null
	var bd := 1e9
	for b in bld:
		if not b.done or (b.k != "hut" and b.k != "fire"):
			continue
		var d := d2(b.i + 0.5, b.j + 0.5, v.x, v.y) + (30.0 if b.k == "fire" else 0.0)
		if d < bd:
			bd = d
			home = b
	if home != null and go_to(v, home.i, home.j):
		v.job = {"type": "sleep", "b": home, "ph": "go"}
		return true
	return false

func decide(v: Dictionary) -> void:
	if is_night():
		if not go_home(v):
			v.cool = 2.0
		return
	if v.child:
		var f := fire()
		if go_to(v, floori(f.i + 0.5 + (randf() - 0.5) * 5), floori(f.j + 0.5 + (randf() - 0.5) * 5)):
			v.job = {"type": "wander", "ph": "go"}
		v.cool = 3.0
		return
	var r: String = v.role
	if r == "farm":
		if try_farm(v):
			return
		if season() != 3 and bld.any(func(b): return b.k == "field" and b.done and b.stage == "growing"):
			v.cool = 2.5
			return
	if ROLE_KIND.has(r):
		if free_count() == 0 and (r == "wood" or r == "stone") and try_build(v):
			return
		if try_gather(v, [ROLE_KIND[r]]):
			return
	if try_build(v):
		return
	if try_gather(v, pick_kinds()):
		return
	var c := N / 2.0
	if go_to(v, floori(c + (randf() - 0.5) * 6), floori(c + (randf() - 0.5) * 6)):
		v.job = {"type": "wander", "ph": "go"}
	v.cool = 2.0

func release(v: Dictionary) -> void:
	var j = v.job
	if j == null or j.get("rel", false):
		return
	j.rel = true
	if j.has("node"):
		j.node.cl = maxi(0, j.node.cl - 1)
	if j.type == "farm":
		j.b.cl = maxi(0, j.b.cl - 1)

func to_drop(v: Dictionary) -> void:
	var b = nearest_drop(v)
	if b != null and go_to(v, b.i, b.j):
		v.job = {"type": "carry", "b": b, "ph": "go"}
	else:
		deposit(v)
		v.job = null

func deposit(v: Dictionary) -> void:
	var c = v.carry
	v.carry = null
	if c == null or not st.has(c.r):
		return
	st[c.r] += c.n
	if c.r == "f":
		food_today[c.get("k", "berry")] = 1

func kill_vil(v: Dictionary, why: String) -> void:
	release(v)
	if v.role != "":
		want[v.role] = maxi(0, want[v.role] - 1)
	var i := vil.find(v)
	if i < 0:
		return
	vil.remove_at(i)
	for o in vil:
		o.hap = maxf(0, o.hap - 10)
	toast.emit("%s %s." % [v.name, why], true)
	assign_roles()
	jobs_changed.emit()
	if vil.is_empty():
		over = true

func built(b: Dictionary) -> void:
	toast.emit("%s tamamlandı." % BD[b.k].name, false)
	assign_roles()
	jobs_changed.emit()

func update_v(v: Dictionary, dt: float) -> void:
	if v.child:
		v.grow += dt / YEAR
		if v.grow >= 1:
			v.child = false
			v.age = 14.0
			toast.emit("%s büyüdü, artık çalışabilir." % v.name, false)
			jobs_changed.emit()
	else:
		v.age += dt / YEAR
	v.cool -= dt
	var j = v.job
	if j == null:
		if v.cool <= 0:
			decide(v)
		return
	match j.type:
		"gather":
			var nd = j.node
			if j.ph == "go":
				if nd.amt <= 0:
					release(v)
					v.job = null
					return
				if move(v, dt):
					j.ph = "work"
					v.timer = GT[nd.k] / mult(v, KIND_SKILL[nd.k])
			else:
				v.timer -= dt
				v.an += dt
				if v.timer <= 0:
					var n := mini(nd.amt, CARRY[nd.k])
					nd.amt -= n
					if nd.amt <= 0:
						nd.rg = 0
					release(v)
					xp_add(v, KIND_SKILL[nd.k])
					if n > 0:
						v.carry = {"r": RK[nd.k], "n": n, "k": "berry" if nd.k == "bush" else ""}
						to_drop(v)
					else:
						v.job = null
		"carry":
			if move(v, dt):
				deposit(v)
				v.job = null
				v.cool = 0.2
		"build":
			var b = j.b
			if b.done or not bld.has(b):
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					j.ph = "work"
			else:
				v.an += dt
				b.prog += dt * mult(v, "build")
				if b.prog >= BD[b.k].work:
					b.done = true
					xp_add(v, "build")
					built(b)
					v.job = null
		"sleep":
			if j.ph == "go":
				if move(v, dt):
					j.ph = "z"
					v.hidden = j.b.k == "hut"
			elif not is_night():
				v.hidden = false
				v.job = null
				v.cool = randf() * 1.5
		"farm":
			var f = j.b
			if not bld.has(f):
				v.job = null
				return
			if j.ph == "go":
				if move(v, dt):
					if f.stage == "growing" or (f.stage == "empty" and season() == 3):
						release(v)
						v.job = null
						return
					j.ph = "work"
					j.what = "harvest" if f.stage == "ripe" else "plant"
					v.timer = (4.0 if j.what == "harvest" else 3.5) / mult(v, "farm")
			else:
				v.timer -= dt
				v.an += dt
				if v.timer <= 0:
					release(v)
					xp_add(v, "farm")
					if j.what == "plant":
						f.stage = "growing"
						f.g = 0.0
						v.job = null
						v.cool = 0.3
					else:
						f.stage = "empty"
						f.g = 0.0
						v.carry = {"r": "f", "n": 12, "k": "grain"}
						if not first.has("harvest"):
							first.harvest = 1
							toast.emit("İlk hasat yapıldı: 12 yiyecek.", false)
						to_drop(v)
		"wander":
			if move(v, dt):
				v.job = null
				v.cool = 1.0 + randf() * 2


# ---------------- gün ----------------
func new_day() -> void:
	var s := season()
	var pop := vil.size()
	if day % SDAYS == 0:
		toast.emit("Kış geldi. Kabile her gün odun yakacak." if s == 3 else "%s başladı." % SEASONS[s], false)
		if s == 3:
			var lost := 0
			for b in bld:
				if b.k == "field" and b.stage != "empty":
					lost += 1
					b.stage = "empty"
					b.g = 0.0
			if lost:
				toast.emit("Hasat edilmeyen ekinler dondu.", true)
	var kids := vil.filter(func(v): return v.child).size()
	var need := ceili((pop - kids + kids * 0.5) * (1.5 if s == 3 else 1.0))
	var hungry := false
	var cold := false
	if st.f >= need:
		st.f -= need
		for v in vil:
			v.hunger = maxi(0, v.hunger - 1)
	else:
		st.f = 0
		hungry = true
		for v in vil:
			v.hunger += 1
		toast.emit("Yiyecek bitti. Kabile aç!", true)
	if s == 3:
		var wn := ceili(pop * 0.5)
		if st.w >= wn:
			st.w -= wn
		else:
			st.w = 0
			cold = true
			for v in vil:
				v.hunger += 1
			toast.emit("Odun bitti. Kabile üşüyor!", true)
	var rate := 0.1 if s == 1 else (0.02 if s == 3 else 0.06)
	var loss := floori(st.f * rate)
	if loss > 0:
		st.f -= loss
		if not first.has("decay") or loss >= 6:
			first.decay = 1
			toast.emit("%d yiyecek bozuldu." % loss, false)
	var variety := 0
	for k in food_today:
		variety += 1
	for k in food_yest:
		if not food_today.has(k):
			variety += 1
	var shelter := pop <= cap()
	for v in vil:
		if v.hunger == 0:
			v.hp = mini(100, v.hp + 25)
		var target: float = 40 + variety * 8 + (8 if shelter else -12) - v.hunger * 15 - (15 if cold else 0) + (6 if st.f > pop * 6 else 0) + (5 if v.child else 0)
		v.hap = clampf(v.hap + (target - v.hap) * 0.35, 0, 100)
	food_yest = food_today
	food_today = {}
	for v in vil.duplicate():
		if v.hunger >= 3:
			kill_vil(v, "soğuktan öldü" if cold and not hungry else "açlıktan öldü")
			break
	if over:
		return
	for v in vil.duplicate():
		if not v.child and v.age >= 60 and randf() < 0.03:
			kill_vil(v, "yaşlılıktan öldü")
			break
	if over:
		return
	var ah := avg_hap()
	if vil.size() < cap() and st.f >= vil.size() * 4 and day % 2 == 0 and ah >= 40:
		var f := fire()
		var v := add_vil(f.i + 0.5, f.j + 1.2, true)
		toast.emit("Yeni bir bebek doğdu: %s" % v.name, false)
		jobs_changed.emit()
	elif vil.size() >= cap() and day % 3 == 0:
		toast.emit("Yeni doğum için kulübe gerek.", false)
	for o in res:
		if o.k == "bush" and s != 3:
			o.amt = mini(o.max, o.amt + (1 if s == 2 else 2))
		if o.k == "tree" and o.amt <= 0:
			o.rg += 1
			if o.rg >= 10 and s != 3:
				o.amt = o.max

func update(dt: float) -> void:
	t += dt
	var d := int(t / DAY)
	if d != day:
		day = d
		new_day()
		if over:
			return
	if season() != 3:
		for b in bld:
			if b.k == "field" and b.stage == "growing":
				b.g += dt / DAY
				if b.g >= GROW:
					b.stage = "ripe"
	for v in vil.duplicate():
		update_v(v, dt)
		if over:
			return


# ---------------- inşa ----------------
func can_place(i: int, j: int) -> bool:
	return inb(i, j) and T(i, j).t != "w" and res_at[j * N + i] == null and bld_at[j * N + i] == null

func afford(k: String) -> bool:
	var c: Dictionary = BD[k].cost
	return st.w >= c.w and st.s >= c.s

func place(k: String, i: int, j: int) -> Variant:
	if not can_place(i, j):
		toast.emit("Buraya inşa edilemez.", false)
		return null
	if not afford(k):
		toast.emit("Yeterli kaynak yok.", false)
		return null
	st.w -= BD[k].cost.w
	st.s -= BD[k].cost.s
	var b := add_bld(k, i, j, false)
	if k != "field":
		for v in vil:
			if v.path.is_empty() or v.job == null or v.job.type == "sleep":
				continue
			var last: Vector2 = v.path[v.path.size() - 1]
			go_to(v, floori(last.x), floori(last.y))
	return b


# ---------------- kayıt ----------------
func ser() -> Dictionary:
	var rr := []
	for o in res:
		rr.append([o.amt, o.rg])
	var bb := []
	for b in bld:
		bb.append({"k": b.k, "i": b.i, "j": b.j, "prog": b.prog, "done": b.done, "stage": b.stage, "g": b.g})
	var vv := []
	for v in vil:
		vv.append({"name": v.name, "x": v.x, "y": v.y, "hunger": v.hunger, "role": v.role, "color": v.color, "carry": v.carry,
			"age": v.age, "child": v.child, "grow": v.grow, "hp": v.hp, "hap": v.hap, "xp": v.xp})
	return {"v": 2, "seed": seed, "t": t, "day": day, "st": st, "want": want, "speed": speed, "name_idx": name_idx,
		"first": first, "food_today": food_today, "food_yest": food_yest, "res": rr, "bld": bb, "vil": vv}

func load_data(d: Dictionary) -> bool:
	if d.get("v", 0) != 2 or not d.has("seed"):
		return false
	seed = int(d.seed)
	t = d.t
	day = int(d.day)
	st = {"w": 0, "s": 0, "f": 0}
	for k in d.st:
		st[k] = int(d.st[k])
	want = {"wood": 0, "stone": 0, "gather": 0, "farm": 0}
	for k in d.want:
		want[k] = int(d.want[k])
	speed = int(d.speed)
	name_idx = int(d.name_idx)
	first = d.first
	food_today = d.food_today
	food_yest = d.food_yest
	over = false
	gen_world(seed)
	for k in res.size():
		if k < d.res.size():
			res[k].amt = int(d.res[k][0])
			res[k].rg = int(d.res[k][1])
	bld = []
	bld_at = []
	bld_at.resize(N * N)
	for b in d.bld:
		var n := add_bld(b.k, int(b.i), int(b.j), b.done)
		n.prog = b.prog
		n.stage = b.stage
		n.g = b.g
	vil = []
	for x in d.vil:
		var v := add_vil(x.x, x.y, x.child)
		for k in ["name", "role", "color", "age", "grow", "hap", "xp"]:
			v[k] = x[k]
		v.hunger = int(x.hunger)
		v.hp = int(x.hp)
		v.carry = x.carry
		if v.carry != null:
			v.carry.n = int(v.carry.n)
	if vil.is_empty():
		return false
	assign_roles()
	return true
