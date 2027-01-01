extends Node
## Sesler: müzik (mevsim, gece, metal çağı, şenlik, tehlike: `parcalar`), ortam (kuş, cırcırböceği, rüzgâr, yağmur; kameranın
## yanındaki dere, ocak ve sürü), olay efektleri. Oyun durumunu her karede yoklar; Game'e dokunmaz.
## Müzik, akşam ezgisi, dere, ateş ve sürü: tools/muzik_orkestra.py (gerçek çalgı kayıtları, stereo). Ötekiler: tools/ses_uret.py.

var main: Node
var S := {}
var mus: Array = []        # iki müzik çalar: geçişte biri kısılır biri açılır
var mus_cur := 0
var mus_k := ""            # çalan parça
var mus_onceki := []       # son çalanlar: aynı parça art arda gelmesin
var mus_gap := 8.0         # parça bitince bir süre sessizlik (ortam sesi sürer)
var amb := {}              # ad → çalar
var sfx: Array = []
var last := {}
var work_t := 0.0
var _cd := {}

const AMB := ["a_kus", "a_cekirge", "a_ruzgar", "a_yagmur", "a_dere", "a_ates", "a_suru"]
const VOL := [-80.0, -11.0, 0.0]

func _ready() -> void:
	for n in ["Music", "Sfx"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.bus_count += 1   # add_bus() KULLANMA: tarayıcıda yeni hat başa geçiyor, ana hattın hoparlöre giden yolu kopuyordu (oyun sessizdi)
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for f in ["m_gun", "m_ilkbahar", "m_yaz", "m_guz", "m_kis", "m_maden", "m_gece", "m_gece2", "m_senlik", "m_tehlike", "e_ezgi", "a_kus", "a_cekirge", "a_ruzgar", "a_yagmur", "a_dere", "a_ates", "a_suru", "s_tik", "s_insa", "s_balta", "s_tas", "s_olay", "s_boru", "s_kurt", "s_dogum", "s_olum", "s_cag", "s_bulus", "s_sicra"]:
		var p := "res://assets/ses/%s.ogg" % f
		if ResourceLoader.exists(p):
			S[f] = load(p)
	for k in 2:
		mus.append(_calar("Music"))
	for k in AMB:
		if not S.has(k):
			continue
		var st: AudioStreamOggVorbis = S[k]
		st.loop = true
		amb[k] = _calar("Sfx")
		amb[k].stream = st
	for k in 6:
		var pl := AudioStreamPlayer.new()
		pl.bus = "Sfx"
		add_child(pl)
		sfx.append(pl)
	apply_cfg()
	_hook_buttons(get_tree().root)
	get_tree().node_added.connect(_on_node)

## uzun sesler (müzik, ezgi, ortam) akıtılarak çalınır. Tarayıcının olağan "örnek" kipi parçayı bütünüyle belleğe açıyordu: parça başına
## 26 MB, ilk çalışta telefonda bir saniyeye varan takılma, döngü yerinde boşluk. Kısa efektler örnek kalır (dokunuşa gecikmesiz).
## Oyun takılınca müzik kesilmesin: project.godot › audio/driver/output_latency.web (yalnız akan sesleri geciktirir)
func _calar(hat: String) -> AudioStreamPlayer:
	var pl := AudioStreamPlayer.new()
	pl.bus = hat
	pl.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	pl.volume_db = -80
	add_child(pl)
	return pl

func apply_cfg() -> void:
	var c: Dictionary = main.cfg
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), VOL[int(c.get("music", 2))])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), int(c.get("music", 2)) == 0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), VOL[int(c.get("sfx", 2))])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Sfx"), int(c.get("sfx", 2)) == 0)

func _notification(what: int) -> void:
	# uygulamadan çıkınca sus (telefonda arka planda çalmasın)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		AudioServer.set_bus_mute(0, true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		AudioServer.set_bus_mute(0, false)

func _hook_buttons(n: Node) -> void:
	_on_node(n)
	for c in n.get_children():
		_hook_buttons(c)

func _on_node(n: Node) -> void:
	if n is BaseButton and not n.has_meta("snd"):
		n.set_meta("snd", true)
		n.pressed.connect(func(): play("s_tik", -6.0))

## tek seferlik efekt; aynı ses çok sık çalmaz
func play(k: String, db := 0.0, gap := 0.08) -> void:
	if not S.has(k):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_cd.get(k, -10.0)) < gap:
		return
	_cd[k] = now
	for pl in sfx:
		if not pl.playing:
			pl.stream = S[k]
			pl.volume_db = db
			pl.pitch_scale = randf_range(0.94, 1.06) if k in ["s_tik", "s_balta", "s_tas", "s_sicra"] else 1.0
			pl.play()
			return

func _process(dt: float) -> void:
	var g: Game = main.g
	if g == null or g.tiles.is_empty():
		return
	# ayardan kapatılan ses hiç çalıştırılmaz (kısılmış da olsa çözülür, pil yer)
	if int(main.cfg.get("music", 2)) > 0:
		_music(g, dt)
		_ezgi(g, dt)
	else:
		_sus(mus + [ezg])
		mus_k = ""
	if int(main.cfg.get("sfx", 2)) > 0:
		_ambience(g, dt)
	else:
		_sus(amb.values())
	_events(g)
	_work(g, dt)

func _sus(L: Array) -> void:
	for pl in L:
		if pl != null and pl.playing:
			pl.stop()

func _music(g: Game, dt: float) -> void:
	var danger: bool = g.horde_on or g.raiders.any(func(w): return not w.get("leave", false))
	var senlik: bool = not danger and g.senlik_vakti() and not g.is_night()
	var cur: AudioStreamPlayer = mus[mus_cur]
	# tehlike ve şenlik hemen girer, bitince hemen çıkar; ötekiler parça bitip sessizlik geçince değişir
	var ozel := "m_tehlike" if danger else ("m_senlik" if senlik else "")
	if ozel != "" and mus_k != ozel:
		_cal(ozel, true)
	elif ozel == "" and (mus_k == "" or DONGU.has(mus_k)):
		_cal(_sec(g), false)
	cur = mus[mus_cur]
	# yumuşak geçiş
	for k in 2:
		var pl: AudioStreamPlayer = mus[k]
		var target := (-16.0 if ezg != null and ezg.playing and k == mus_cur else 0.0) if k == mus_cur else -60.0   # ocak başında kaval çalarken müzik kısılır
		pl.volume_db = move_toward(pl.volume_db, target, dt * (20.0 if k == mus_cur else 12.0))
		if k != mus_cur and pl.playing and pl.volume_db <= -59.0:
			pl.stop()
	# parça bitti: 25–55 sn sessizlik, sonra yeniden
	if not cur.playing and mus_k != "":
		mus_gap += dt
		if mus_gap > 25.0 + float(hash(g.day) % 30):
			_cal(_sec(g), false)

const DONGU := ["m_tehlike", "m_senlik"]

## şimdi çalabilecek parçalar: gece iki parça; gündüz mevsiminki, eski günlerin ezgisi ve Bakır Çağı'ndan sonra metal çağı parçası
static func parcalar(sezon: int, gece: bool, cag: int) -> Array:
	if gece:
		return ["m_gece", "m_gece2"]
	var out := [["m_ilkbahar", "m_yaz", "m_guz", "m_kis"][sezon], "m_gun"]
	if cag >= 3:
		out.append("m_maden")
	return out

## en uzun süredir çalmayanı seçer: iki parça art arda aynı olmaz
func _sec(g: Game) -> String:
	var c: Array = parcalar(g.season(), g.is_night(), g.age).filter(func(k): return S.has(k))
	if c.is_empty():
		return ""
	c.sort_custom(func(a, b): return mus_onceki.rfind(a) < mus_onceki.rfind(b))
	return c[0]

func _cal(k: String, dongu: bool) -> void:
	mus_k = k
	mus_gap = 0.0
	mus_onceki.append(k)
	if mus_onceki.size() > 12:
		mus_onceki.pop_front()
	mus_cur = 1 - mus_cur
	var st: AudioStreamOggVorbis = S.get(k)
	if st == null:
		return
	st.loop = dongu
	mus[mus_cur].stream = st
	mus[mus_cur].volume_db = -30.0
	mus[mus_cur].play()

## ocak başında kaval ve davul (ezgi.gd): her akşam dört ezgiden biri; ocaktan uzaklaştıkça kısılır, hızlı oyunda çalmaz
const EZGI_SN := 18.0
var ezg: AudioStreamPlayer
var ezg_g := -1
func _ezgi(g: Game, dt: float) -> void:
	if not S.has("e_ezgi"):
		return
	if ezg == null:
		ezg = _calar("Music")
		ezg.stream = S["e_ezgi"]
	var cal: bool = not g.ezgi.is_empty() and main.sim_running()
	# akşam bitip herkes yatmaya giderken başlamış ezgi yarıda kesilmez, sonuna kadar biraz uzaktan gelir
	var bitsin: bool = not cal and ezg.playing and g.is_night() and main.sim_running() and not g.hostile_active() and g.wk() != "rain"
	var gun := g.day + (1 if g.day_frac() > 0.5 else 0)
	if cal and not ezg.playing and ezg_g != gun:
		ezg_g = gun
		ezg.volume_db = -30.0
		ezg.play(EZGI_SN * (gun % 4))
	if not ezg.playing:
		return
	var f := g.fire()
	var c: Vector2 = main.cam.position - Game.iso(f.i + 0.5, f.j + 0.5)
	var uzak: float = clampf(1.0 - (c.length() * main.cam.zoom.x - 260.0) / 700.0, 0.0, 1.0) * clampf((main.cam.zoom.x - 0.35) / 0.6, 0.35, 1.0)
	var hedef: float = linear_to_db(maxf(0.001, uzak)) - (5.0 if bitsin else 0.0) if cal or bitsin else -60.0
	ezg.volume_db = move_toward(ezg.volume_db, hedef, dt * (60.0 if cal else 30.0))
	var son := EZGI_SN * (ezg_g % 4 + 1)
	if ezg.volume_db <= -58.0 or ezg.get_playback_position() >= son - 0.05:
		ezg.stop()

## kameranın ortasına yakınlık (0 uzak … 1 yanı başında): dere, yanan ocak, dolu ağıl. Yarım saniyede bir bakılır.
var yakin := {"a_dere": 0.0, "a_ates": 0.0, "a_suru": 0.0}
var _yk_t := 0.0
func _yakin(g: Game, dt: float) -> void:
	_yk_t -= dt
	if _yk_t > 0.0 or main.cam == null:
		return
	_yk_t = 0.5
	var p: Vector2 = main.cam.get_screen_center_position()
	var ci := (p.x / 32.0 + p.y / 16.0) * 0.5
	var cj := (p.y / 16.0 - p.x / 32.0) * 0.5
	# su: en yakın su karesi, 9 kareye kadar
	var en := 99.0
	for r in 10:
		if float(r) > en:
			break
		for a in range(-r, r + 1):
			for q in ([[a, -r], [a, r]] if absi(a) == r else [[a, -r], [a, r], [-r, a], [r, a]]):
				var i := floori(ci) + int(q[0])
				var j := floori(cj) + int(q[1])
				if i >= 0 and j >= 0 and i < Game.N and j < Game.N and g.tiles[j * Game.N + i].t == "w":
					en = minf(en, Vector2(q[0], q[1]).length())
	yakin.a_dere = clampf(1.0 - maxf(0.0, en - 1.0) / 8.0, 0.0, 1.0)
	var f := g.fire()
	yakin.a_ates = 0.0 if g.sonuk() else clampf(1.0 - (Vector2(f.i + 0.5 - ci, f.j + 0.5 - cj).length() - 1.0) / 8.0, 0.0, 1.0)
	var su := 0.0
	for b in g.bld:
		if b.k == "pen" and b.done:
			var u := clampf(1.0 - (Vector2(b.i + 0.5 - ci, b.j + 0.5 - cj).length() - 1.0) / 9.0, 0.0, 1.0)
			if u > su and not Game.Agil.hayvan(g, b).is_empty():
				su = u
	yakin.a_suru = su

func _ambience(g: Game, dt: float) -> void:
	_yakin(g, dt)
	var s := g.season()
	var night := g.is_night()
	var rain: bool = g.weather != null and g.weather.k == "rain"
	var cz: float = main.cam.zoom.x if main.cam != null else 1.0
	var near := clampf((cz - 0.4) / 1.2, 0.35, 1.0)   # uzaktan bakınca doğa sesleri kısılır
	var want := {
		"a_kus": (-14.0 if not night and s != 3 and not rain else -80.0),
		"a_cekirge": (-16.0 if night and s < 2 else -80.0),
		"a_ruzgar": (-12.0 if s == 3 or (g.weather != null and g.weather.k == "harsh") else (-24.0 if s == 2 else -80.0)),
		"a_yagmur": (-10.0 if rain else -80.0),
	}
	# yanı başındaki sesler: dere kışın donuk (kısık), ocak akşam ve gece öne çıkar, sürü gündüz
	var kat := {"a_dere": -3.0 - (12.0 if s == 3 else 0.0) - (5.0 if rain else 0.0), "a_ates": 0.0 if night or g.hearth_time() else -7.0,
		"a_suru": -80.0 if night or rain else -4.0}
	for k in kat:
		want[k] = kat[k] + linear_to_db(maxf(0.0001, yakin[k])) if yakin[k] > 0.06 and kat[k] > -79.0 else -80.0   # daha uzağı duyulmaz: boşuna çözülmesin
	for k in amb:
		var pl: AudioStreamPlayer = amb[k]
		var t: float = want[k] + (linear_to_db(near) if want[k] > -79.0 and k != "a_yagmur" else 0.0)
		pl.volume_db = move_toward(pl.volume_db, t, dt * 15.0)
		if pl.volume_db > -70.0 and not pl.playing:
			pl.play()
		elif pl.volume_db <= -79.0 and pl.playing:
			pl.stop()

func _events(g: Game) -> void:
	var now := {
		"pop": g.vil.size(),
		"dead": int(g.stats.get("deaths", 0)),
		"age": g.age,
		"tech": g.tech.size(),
		"done": g.bld.reduce(func(a, b): return a + (1 if b.done else 0), 0),
		"ev": g.event != null,
		"raid": not g.raiders.is_empty() or g.horde_on,
		"wolf": not g.wolves.is_empty(),
		"fish": main.view.fishfx.size() if main.view != null else 0,
		"g": g,
		"sd": g.seed,
		"d": g.day,
	}
	# yeni oyun ya da yükleme (aynı Game nesnesi kullanılır: tohum ya da gün sıçraması bakılır): ilk karede ses yok
	if last.is_empty() or not is_same(last.g, g) or last.get("sd") != g.seed or absi(int(last.get("d", g.day)) - g.day) > 1:
		last = now   # yeni oyun ya da yükleme: ilk karede ses yok
		return
	if now.age > last.age:
		play("s_cag")
		main.titre(160)
	elif now.tech > last.tech:
		play("s_bulus", -4.0)
	if now.dead > last.dead:
		play("s_olum", -3.0, 2.0)
	elif now.pop > last.pop and g.day > 0:
		play("s_dogum", -6.0, 1.0)
	if now.done > last.done:
		play("s_insa", -6.0, 0.5)
	if now.ev and not last.ev:
		play("s_olay", -4.0)
		main.titre(35)
	if now.raid and not last.raid:
		play("s_boru", -2.0, 5.0)
		main.titre(320)
	if now.wolf and not last.wolf:
		play("s_kurt", -6.0, 8.0)
	if now.fish > last.fish:
		play("s_sicra", -14.0, 0.5)
	last = now

## ekrandaki odun kesen / taş kıran köylülerden ara sıra ses (kameraya uzaklığa göre)
func _work(g: Game, dt: float) -> void:
	work_t -= dt
	if work_t > 0.0 or main.cam == null or not main.sim_running():
		return
	work_t = 0.35
	var cam: Camera2D = main.cam
	var c := cam.get_screen_center_position()
	var half := get_viewport().get_visible_rect().size / cam.zoom * 0.5
	var best = null
	var bd := INF
	for v in g.vil:
		var j = v.get("job")
		if j == null or not j.get("ph", "") in ["work", "kir"] or not (j.ph == "kir" or j.type == "yar" or (j.type == "zin" and j.k == "ogut") or (j.type == "gather" and j.get("node") != null and j.node.k != "bush")):
			continue
		var p := Game.iso(v.x, v.y)
		var d := (p - c) / half
		if absf(d.x) > 1.0 or absf(d.y) > 1.0:
			continue
		var l := d.length()
		if l < bd:
			bd = l
			best = "tree" if j.type == "yar" else ("rock" if j.type == "zin" or j.ph == "kir" else j.node.k)
	if best != null and randf() < 0.6:
		var zoomdb := clampf(linear_to_db(clampf(cam.zoom.x / 1.6, 0.15, 1.0)), -18.0, 0.0)
		play("s_balta" if best == "tree" else "s_tas", -10.0 + zoomdb - bd * 6.0, 0.3)
