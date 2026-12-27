extends SceneTree
## Çeviri sınaması. DIL_EKSIK=<dosya> godot --headless --path . -s tests/dil_test.gd -- <dil> kalip | oyna <gün> <kayıt…> | yazi <dosya>
## yazi: dosyanın her satırındaki yazı (ilk sütun, satır sonu \\n) çevrilir, çevrilmeyen harfi kalanlar yazılır.
## kalip: sözlükteki her satır örnek değerlerle doldurulur, çevirici kendi karşılığını bulmalı.
## oyna: kayıtlı köyler yüklenir ve oynatılır; günlük, öykü, anı, haber ve olay kartlarında çevrilmeyen yazı aranır.
const Kayit := preload("res://scripts/kayit.gd")
const C := preload("res://scripts/ceviri.gd")
var gor := {}
func bak(s) -> void:
	if s is String and s != "" and not gor.has(s):
		gor[s] = 1
		C.o.but = C.BUTCE
		var r: Array = C.o._cev(s, 0)
		if r[1] > 0:
			C.o.eksik[s] = r[0]

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	C.kur(a[0])
	if a[1] == "kalip":
		var kotu := 0
		for i in C.o.K.size():
			var par := {}
			var s := ""
			for c: String in C.o.K[i]:
				var u := c.unicode_at(0)
				if u >= 0xE000 and u < 0xE200:
					par[u & 0xFF] = "7" if u < 0xE100 else "Arka"
					s += par[u & 0xFF]
				else:
					s += c
			if C.o.V[i] == "":
				continue
			C.o.but = C.BUTCE
			var r: Array = C.o._cev(s, 0)
			var b: String = C.o._doldur(C.o.V[i], par)
			if r[1] > 0 or r[0].to_lower() != b.to_lower():
				kotu += 1
				print("%d %d | %s | %s | %s" % [i, r[1], s, r[0], b])
		print("sonuç: %d/%d farklı" % [kotu, C.o.K.size()])
		C.kur("tr")
		quit.call_deferred()
		return
	if a[1] == "yazi":
		var kalan := 0
		for l in FileAccess.get_file_as_string(a[2]).split("\n", false):
			var k := l.get_slice("\t", 0).replace("\\n", "\n")
			C.o.but = C.BUTCE
			var r: Array = C.o._cev(k, 0)
			if r[1] > 0:
				kalan += 1
				print("%d | %s | %s" % [r[1], k.c_escape(), str(r[0]).c_escape()])
		print("sonuç: %d yazı kaldı" % kalan)
		C.kur("tr")
		quit.call_deferred()
		return
	for f in a.slice(3):
		var g = load("res://scripts/game.gd").new()
		g.toast.connect(func(m, _w = false, _x = null): bak(m))
		if not g.load_data(Kayit.oku(f)):
			print("yüklenmedi ", f)
		g.ad = g.ad
		tara(g)
		var son: int = g.day + int(a[2])
		while g.day < son:
			g.update(0.1)
			if g.event != null:
				var e: Dictionary = g.event
				for k in ["t", "d", "alt"]:
					bak(e.get(k))
				for o in e.get("o", []):
					bak(o if o is String else str(o))
				g.resolve_event(randi() % maxi(1, e.get("o", [0]).size()))
		tara(g)
	eksik()
	C.kur("tr")
	quit.call_deferred()

func tara(g) -> void:
	for e in g.elog:
		bak(str(e.m))
	for v in g.vil:
		for l in v.log:
			bak(l if l is String else str(l[1]))
		for m in v.mem:
			bak(str(m[3]))
	for o in g.oyku:
		bak(str(o[2]))

func eksik() -> void:
	print("yazı ", gor.size(), " eksik ", C.o.eksik.size())
	var f := FileAccess.open(OS.get_environment("DIL_EKSIK"), FileAccess.WRITE)
	for k in C.o.eksik:
		f.store_line(k.replace("\n", "\\n") + "\t" + str(C.o.eksik[k]).replace("\n", "\\n"))
