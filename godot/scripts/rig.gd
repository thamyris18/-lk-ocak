class_name Rig
## Eklemli köylü: baş, gövde, üst kol, alt kol, üst bacak, alt bacak parçaları kemiklere takılır.
## Pozlar açılarla tanımlanır (0 = aşağı sarkık, + = baktığı yöne doğru). Kalça yüksekliği, en alttaki
## ayak yere değecek şekilde hesaplanır; böylece adımda iniş çıkış ve çömelme kendiliğinden doğar.
## Parça resimleri: <ön ek>_head, _body, _uarm, _farm, _thigh, _shin (kollar ve bacaklar dik sarkık çizilir).

# kemik boyları (oyun pikseli, yetişkin; çocuk 0.68 katı)
const SHIN := 8.6
const THIGH := 7.4
const TORSO := 10.0
const HEAD := 8.4
const UARM := 5.3     # kol boyları tools/insan.py ile aynı olmalı (parça enleri ona göre)
const FARM := 6.4
const FAR := Color(0.74, 0.72, 0.7)   # arkadaki kol ve bacak biraz koyu

## faz ve kos: yol alan kişinin bacak döngüsü (Game.adimla): faz radyan, kos 0 yürüyüş – 1 koşu. faz < 0: yerinde, döngü t'den.
## boy: bir döngüde yerde alınan yol (kemik ölçüsüyle); basan ayak buna göre geri gider, yerde kaymaz.
static func pose(kind: String, t: float, faz := -1.0, kos := 0.0, boy := 30.0) -> Dictionary:
	# açı sözlüğü: lean (gövde), thn/thf (üst bacak: yakın/uzak), knn/knf (diz bükümü), uan/uaf (üst kol),
	# eln/elf (dirsek bükümü), hd (baş eğimi), hop (zıplama), tool (elde tutulan şeyin açısı, kola göre)
	var P := {"lean": 0.03, "thn": 0.04, "thf": -0.04, "knn": 0.06, "knf": 0.06, "uan": 0.06, "uaf": -0.04,
		"eln": 0.18, "elf": 0.18, "hd": 0.0, "hop": 0.0, "tool": 1.4, "tw": 0.0}
	match kind:
		"idle":
			var b := sin(t * 1.6)
			P.uan = 0.06 + 0.03 * b
			P.uaf = -0.04 - 0.03 * b
			P.hd = 0.03 * sin(t * 0.7)
		"walk", "elder", "carry", "carryb", "spear", "dance", "cek", "sabanla":
			var ph := t * (5.2 if kind == "elder" else 7.0)
			if kind == "dance":
				_legs(P, ph, 0.42)
			else:
				if faz >= 0.0:
					ph = faz
				else:
					kos = 0.0
					boy = 21.0 if kind == "elder" else 27.0
				_adim(P, ph, boy, 0.25 if kind == "elder" else 0.0)
				# tam koşuda geniş açılan, topuğu arkaya savrulan adım: orada ayak zaten yola yetişir
				var ko := 0.0 if kind == "elder" else smoothstep(0.55, 0.95, kos)
				if ko > 0.0:
					var Q := P.duplicate()
					_kosu(Q, ph, kos * (0.8 if kind.begins_with("carry") else 1.0))
					for q in BACAKLAR:
						P[q] = lerpf(P[q], Q[q], ko)
			# kollar bacaklara karşı savrulur; omuz bacaktan, dirsek omuzdan biraz geç gelir (kolun ağırlığı)
			var s := sin(ph - OMUZ_GEC)
			var sd := sin(ph - OMUZ_GEC - DIRSEK_GEC)
			# koşarken dirsekler kırık, kollar geniş savrulur, gövde öne yatar, baş ileri bakar
			P.uan = lerpf(-0.36 * s, -0.74 * s - 0.08, kos)
			P.uaf = lerpf(0.36 * s, 0.74 * s - 0.08, kos)
			P.eln = lerpf(0.39 - 0.15 * sd, 1.38 - 0.22 * sd, kos)
			P.elf = lerpf(0.39 + 0.15 * sd, 1.38 + 0.22 * sd, kos)
			P.lean = 0.07 + 0.13 * kos
			P.hd = -0.09 * kos
			P.tw = -0.9 * s   # omuzlar kalçaya karşı döner: yakın bacak öndeyken yakın omuz geride
			if kind == "elder":
				P.lean = 0.3
				P.uan = 0.55
				P.eln = 0.6
				P.hd = 0.15
			elif kind == "carry":
				P.uan = 0.38
				P.uaf = 0.38
				P.eln = 1.35
				P.elf = 1.35
				P.lean = -0.04 + 0.12 * kos
			elif kind == "carryb":
				P.uan = -0.15
				P.uaf = -0.15
				P.eln = 2.1
				P.elf = 2.1
				P.lean = 0.2 + 0.08 * kos
			elif kind == "cek":   # araba çeker: kolları geride, iki elinde birer kol
				P.uan = -0.2 - 0.03 * s
				P.uaf = -0.2 + 0.03 * s
				P.eln = 0.3
				P.elf = 0.3
				P.lean = 0.17 + 0.1 * kos
			elif kind == "sabanla":   # iki eli sabanın sapında, öne yüklenir
				P.uan = 0.55 + 0.03 * s
				P.uaf = 0.62 + 0.03 * s
				P.eln = 0.38
				P.elf = 0.3
				P.lean = 0.22
			elif kind == "spear":
				P.uan = 0.25 - (0.1 + 0.14 * kos) * s
				P.eln = 1.45
			elif kind == "dance":
				P.uan = 2.5 + 0.35 * sin(t * 6.0)
				P.uaf = 2.5 - 0.35 * sin(t * 6.0)
				P.eln = 0.5
				P.elf = 0.5
				P.hop = absf(sin(ph)) * 2.2
				P.hd = 0.12 * sin(t * 3.0)
				P.tw = 0.0
			if kind in ["carry", "carryb", "cek", "sabanla"]:
				P.tw *= 0.4   # iki eli dolu: gövde az döner
			if kind != "dance":   # gövde her adımda hafifçe öne yaylanır, baş yerinde kalır
				var yay := 0.022 * cos(2.0 * ph)
				P.lean += yay
				P.hd -= yay
		"chop", "mine":
			# kaldır (yavaş), indir (hızlı), toparlan
			var u := fmod(t / (0.95 if kind == "chop" else 0.8), 1.0)
			var a: float
			if u < 0.55:
				a = lerpf(0.7, 2.85, _ease(u / 0.55))
			elif u < 0.68:
				a = lerpf(2.85, 0.75, (u - 0.55) / 0.13)
			else:
				a = 0.75 - 0.05 * (1.0 - (u - 0.68) / 0.32)
			P.uan = a
			P.uaf = a - 0.15
			P.eln = 0.35 if u < 0.55 else 0.1
			P.elf = P.eln + 0.2
			P.lean = 0.12 + (0.38 if u >= 0.55 and u < 0.8 else 0.0)
			P.thn = 0.3
			P.thf = -0.28
			P.knn = 0.25
			P.knf = 0.15
			P.tool = 1.45
			if kind == "mine":
				P.thn = 0.85
				P.knn = 1.55
				P.thf = 0.15
				P.knf = 1.75
				P.lean = 0.35 + (0.3 if u >= 0.55 and u < 0.8 else 0.0)
		"bend":
			# yerden toplama, ekin, öğütme: eğilip uzanma
			var w := sin(t * 3.2)
			P.lean = 1.05 + 0.08 * w
			P.thn = 0.38
			P.thf = -0.05
			P.knn = 0.45
			P.knf = 0.3
			P.uan = 0.5 + 0.3 * w
			P.uaf = 0.6 - 0.3 * w
			P.eln = 0.25
			P.elf = 0.3
			P.hd = 0.25
		"kneel":
			# diz çöküp el işi (şifa, çömlek, gömme)
			var w2 := sin(t * 2.6)
			P.thn = 1.2
			P.knn = 2.2
			P.thf = 0.1
			P.knf = 1.95
			P.lean = 0.42
			P.uan = 0.9 + 0.25 * w2
			P.uaf = 0.75 - 0.2 * w2
			P.eln = 0.6
			P.elf = 0.7
			P.hd = 0.2
		"sit":
			# oturup dikme ya da alet yapma
			var w3 := sin(t * 4.0)
			P.thn = 1.5
			P.thf = 1.4
			P.knn = 1.55
			P.knf = 1.45
			P.lean = 0.22
			P.uan = 0.55 + 0.12 * w3
			P.uaf = 0.6 - 0.12 * w3
			P.eln = 1.1
			P.elf = 1.2
			P.hd = 0.18
		"otur", "masal", "asik", "yont":   # boşta oturanlar (bos.gd)
			P.thn = 1.5
			P.thf = 1.4
			P.knn = 1.55
			P.knf = 1.45
			match kind:
				"otur":   # elleri dizinde, çevresine bakar
					P.lean = 0.10 + 0.02 * sin(t * 1.4)
					P.uan = 0.38
					P.uaf = 0.48
					P.eln = 0.56
					P.elf = 0.50
					P.hd = 0.10 * sin(t * 0.6)
				"masal":   # kollarıyla anlatır
					P.lean = 0.06 + 0.10 * sin(t * 0.9)
					P.uan = 1.25 + 0.65 * sin(t * 1.7)
					P.eln = 0.65 + 0.25 * sin(t * 2.3)
					P.uaf = 1.05 - 0.55 * sin(t * 1.7 + 0.8)
					P.elf = 0.7
					P.hd = 0.10 * sin(t * 1.3)
				"yont":   # bir elinde dal, ötekiyle çakmaktaşı
					var yo := sin(t * 6.0)
					P.lean = 0.24
					P.uan = 0.50 + 0.10 * yo
					P.eln = 1.30 - 0.18 * yo
					P.uaf = 0.62
					P.elf = 1.15
					P.hd = 0.26
				_:   # kemikleri avucunda sallar, öne atar
					var ua := fmod(t / 3.2, 1.0)
					var at := sin(PI * clampf((ua - 0.40) / 0.22, 0.0, 1.0))
					P.lean = 0.20 + 0.22 * at
					P.uan = 0.55 + 0.75 * at + (0.10 * sin(t * 16.0) if ua < 0.40 else 0.0)
					P.eln = 1.35 - 0.95 * at
					P.uaf = 0.66
					P.elf = 0.62
					P.hd = 0.20
		"anlat":   # ayakta konuşurken eliyle anlatır
			P.uan = 0.62 + 0.32 * sin(t * 2.9)
			P.eln = 1.35 + 0.30 * sin(t * 2.1 + 1.0)
			P.uaf = 0.20 + 0.12 * sin(t * 1.7)
			P.elf = 0.75
			P.lean = 0.05 + 0.03 * sin(t * 1.9)
			P.hd = 0.07 * sin(t * 2.6)
		"kurek":   # kayıkta kürek
			P.thn = 1.5
			P.thf = 1.4
			P.knn = 1.55
			P.knf = 1.45
			var ku := t * 4.0
			P.lean = 0.16 - 0.16 * cos(ku)
			P.uan = 0.75 + 0.35 * cos(ku)
			P.uaf = 0.95 + 0.35 * cos(ku)
			P.eln = 0.7
			P.elf = 0.6
			P.hd = 0.1
		"uzan":   # daldan elma koparır
			var uz := sin(t * 3.0)
			P.uan = 2.5 + 0.18 * uz
			P.eln = 0.3
			P.uaf = 0.9
			P.elf = 0.8
			P.lean = -0.05
			P.hd = -0.35
			P.thn = 0.08
			P.thf = -0.1
			P.knn = 0.05
			P.knf = 0.1
		"eltut":   # düğün: karşılıklı el ele, hafifçe salınır
			var se := sin(t * 1.9)
			P.uan = 0.95 + 0.06 * se
			P.uaf = 0.85 + 0.06 * se
			P.eln = 0.35
			P.elf = 0.4
			P.lean = 0.02 + 0.03 * se
			P.hd = 0.06 * se
		"at":   # kartopu: t bir atışın kesri (0–1)
			var ka := lerpf(-0.9, 2.7, clampf((t - 0.55) / 0.35, 0.0, 1.0)) if t > 0.55 else lerpf(1.9, -0.9, clampf(t / 0.12, 0.0, 1.0))
			P.uan = ka
			P.eln = 0.5 if t > 0.55 and t < 0.95 else 0.25
			P.uaf = 0.35
			P.elf = 0.6
			P.lean = -0.12 if t > 0.75 else 0.14
			P.thn = 0.32
			P.thf = -0.26
			P.knn = 0.2
			P.knf = 0.15
		"kaval", "davul":   # ocak başında oturup çalma
			P.thn = 1.5
			P.thf = 1.4
			P.knn = 1.55
			P.knf = 1.45
			P.lean = 0.06 + 0.05 * sin(t * 2.6)
			P.hd = 0.10 + 0.07 * sin(t * 2.6)
			if kind == "kaval":
				P.uan = 1.34 + 0.03 * sin(t * 9.0)   # yakın el kavalın ortasında, uzak el ucunda
				P.eln = 0.98
				P.uaf = 0.95 - 0.03 * sin(t * 9.0)
				P.elf = 1.05
			else:
				var u6 := sin(t * 8.0)
				P.uan = 0.75 + 0.38 * u6
				P.eln = 0.95
				P.uaf = 0.75 - 0.38 * u6
				P.elf = 0.95
		"fish":
			var pull := 1.0 if fmod(t, 4.8) > 3.9 else 0.0
			P.uan = 0.85 + 0.5 * pull
			P.uaf = 0.75 + 0.45 * pull
			P.eln = 0.55 - 0.3 * pull
			P.elf = 0.6
			P.lean = 0.05 - 0.12 * pull
			P.thn = 0.18
			P.thf = -0.15
			P.tool = 1.1
		"fight":
			var u2 := fmod(t / 0.7, 1.0)
			var thrust := 1.0 if u2 > 0.6 and u2 < 0.8 else 0.0
			P.thn = 0.4 + 0.15 * thrust
			P.thf = -0.38
			P.knn = 0.35
			P.knf = 0.2
			P.lean = 0.12 + 0.2 * thrust
			P.uan = 0.3 + 0.7 * thrust
			P.eln = 1.45 - 1.2 * thrust
			P.uaf = 0.6
			P.elf = 1.0
			P.tool = 1.57 - 0.4 * thrust
		"durus":   # silahı elinde, ucu yukarıda bekler
			P.uan = 0.34 + 0.02 * sin(t * 1.6)
			P.eln = 1.0
			P.hd = 0.04 * sin(t * 0.7)
			P.tool = PI - 1.34
		"mizrakla":   # iki elle ileri dürter
			var u3 := fmod(t / 0.8, 1.0)
			var it := _ease(clampf((u3 - 0.45) / 0.13, 0.0, 1.0)) * (1.0 - _ease(clampf((u3 - 0.68) / 0.32, 0.0, 1.0)))
			P.thn = 0.3 + 0.35 * it
			P.thf = -0.4
			P.knn = 0.3 + 0.25 * it
			P.knf = 0.25
			P.lean = 0.08 + 0.26 * it
			P.uan = -0.35 + 1.25 * it
			P.eln = 1.45 - 0.95 * it
			P.tool = 1.62 - P.uan - P.eln
		"okla":   # yayı gerer, bırakır
			var u4 := fmod(t / 0.9, 1.0)
			P.cek = _ease(clampf(u4 / 0.55, 0.0, 1.0)) if u4 < 0.72 else 0.0
			P.thn = 0.3
			P.thf = -0.28
			P.knn = 0.12
			P.knf = 0.1
			P.lean = -0.02
			P.uan = 1.42
			P.eln = 0.12
			P.tool = PI - 1.54
		"vur":   # topuz: kaldır, indir
			var u5 := fmod(t / 0.8, 1.0)
			var kal := lerpf(1.0, 2.7, _ease(u5 / 0.5)) if u5 < 0.5 else (lerpf(2.7, 0.75, (u5 - 0.5) / 0.13) if u5 < 0.63 else lerpf(0.75, 1.0, (u5 - 0.63) / 0.37))
			var ind := 1.0 if u5 >= 0.5 and u5 < 0.75 else 0.0
			P.thn = 0.35
			P.thf = -0.32
			P.knn = 0.3
			P.knf = 0.2
			P.lean = 0.06 + 0.24 * ind
			P.uan = kal
			P.eln = 0.5 - 0.3 * ind
			P.uaf = 0.75
			P.elf = 1.1
			P.tool = 0.95
		"savur":   # sapanı başının üstünde çevirir
			P.thn = 0.25
			P.thf = -0.25
			P.knn = 0.15
			P.knf = 0.1
			P.uan = 2.5 + 0.12 * sin(t * 14.0)
			P.eln = 0.35
			P.uaf = 0.9
			P.elf = 0.4
			P.tool = fmod(t * 14.0, TAU)
	# iki elle tutulan işler: arka el sapı ya da yükü tutar (açısı draw içinde hesaplanır)
	P.two = kind in ["chop", "mine", "fish", "fight", "carry", "mizrakla", "okla"]
	return P

static func _legs(P: Dictionary, ph: float, amp: float) -> void:
	# yürüyüş: bacaklar karşılıklı salınır; öne gelen bacağın dizi bükülür, arkadaki gerilir
	P.thn = amp * sin(ph)
	P.thf = amp * sin(ph + PI)
	P.knn = 0.08 + 0.95 * pow(maxf(0.0, cos(ph)), 1.6)
	P.knf = 0.08 + 0.95 * pow(maxf(0.0, cos(ph + PI)), 1.6)

const BACAKLAR := ["thn", "thf", "knn", "knf", "hop"]

## koşu: bacaklar geniş açılır, öne savrulanın dizi iyice bükülür, iki adım arasında ayaklar yerden kesilir
static func _kosu(P: Dictionary, ph: float, kos: float) -> void:
	var a := 0.48 * (1.0 + 0.70 * kos)
	P.thn = a * sin(ph) + 0.10 * kos
	P.thf = -a * sin(ph) + 0.10 * kos
	var kn := 0.08 + 0.20 * kos
	var kk := 0.95 + 0.50 * kos
	var us := 1.6 - 0.35 * kos
	P.knn = kn + kk * pow(maxf(0.0, cos(ph + 0.25 * kos)), us)
	P.knf = kn + kk * pow(maxf(0.0, -cos(ph + 0.25 * kos)), us)
	var boy := maxf(THIGH * cos(P.thn) + SHIN * cos(P.thn - P.knn), THIGH * cos(P.thf) + SHIN * cos(P.thf - P.knf))
	P.hop = kos * 0.72 * maxf(0.0, 15.4 - boy)

const OMUZ_GEC := 0.22     # radyan
const DIRSEK_GEC := 0.50
const BASIS_YOL := 17.0   # basan ayağın önden arkaya en çok gidebileceği yol (bacak boyu 16)
const BASIS_EN_AZ := 0.18  # koşuda bile döngünün en az bu kadarında ayak yerdedir

## döngünün ne kadarında bir ayak yerde: kısa adımda yarısı (yürüyüş), uzadıkça azalır (koşu, iki adım arası havada)
static func basis(boy: float) -> float:
	return clampf(BASIS_YOL / maxf(1.0, boy), BASIS_EN_AZ, 0.5)

## yol alırken bacaklar. Önce ayağın yeri bulunur, kalça ve diz açısı ondan hesaplanır (iki kemikli IK):
## basan ayak gövde ne kadar ilerlerse o kadar geri gider, yani yerde durur; öteki kalkıp öne geçer.
## Yakın ayak ph = PI/2'de basar. cok: dizler ne kadar kırık (yaşlı).
static func _adim(P: Dictionary, ph: float, boy: float, cok: float) -> void:
	var d := basis(boy)
	var yari := minf(d * boy, BASIS_YOL) * 0.5
	var kos := clampf((0.5 - d) / 0.26, 0.0, 1.0)
	var kay := -0.5 * kos          # koşan ayağını gövdesinin altına basar, arkadan iter
	var uc := yari + absf(kay)
	var alt := sqrt(BACAK * BACAK - uc * uc) - cok   # iki ayak açıkken kalça alçak, tek ayak üstünde yüksek
	var u := fposmod(ph / TAU - 0.25, 1.0)
	var yu := fmod(u, 0.5)
	var h: float
	if yu < d:
		h = alt + (BACAK - 0.1 - cok - alt) * lerpf(1.0, 0.8, kos) * pow(maxf(0.0, sin(PI * yu / d)), 0.7)
	else:
		var w := (yu - d) / (0.5 - d)
		h = alt + 7.0 * (0.5 - d) * 4.0 * w * (1.0 - w)   # iki adım arasında havada
	var n := _ayak(u, d, yari, kay, h, kos)
	var f := _ayak(fmod(u + 0.5, 1.0), d, yari, kay, h, kos)
	P.thn = n.x
	P.knn = n.y
	P.thf = f.x
	P.knf = f.y
	var iner := maxf(THIGH * cos(n.x) + SHIN * cos(n.x - n.y), THIGH * cos(f.x) + SHIN * cos(f.x - f.y))
	P.hop = maxf(0.0, h - iner)

const BACAK := 15.6   # kemiklerin toplamından (16) kısa: diz kilitlenmez, açılırken de sıçramaz

## bir ayağın döngüdeki yeri (u: 0 basar, d kalkar) -> [üst bacak açısı, diz bükümü]
static func _ayak(u: float, d: float, yari: float, kay: float, h: float, kos: float) -> Vector2:
	var x: float
	var y := h
	if u < d:
		x = yari * (1.0 - 2.0 * u / d)
	else:
		var w := (u - d) / (1.0 - d)
		var m := -minf(2.0 * yari / d * (1.0 - d), 3.0 * yari)   # yerden kalkarken ve basarken hızı yerle aynı
		var w2 := w * w
		var w3 := w2 * w
		x = -yari * (2.0 * w3 - 3.0 * w2 + 1.0) + m * (w3 - 2.0 * w2 + w) + yari * (3.0 * w2 - 2.0 * w3) + m * (w3 - w2)
		y -= lerpf(2.4, 4.6, kos) * maxf(0.0, sin(PI * pow(w, 0.75)))   # önce topuk kalkar, öne gelirken ayak alçalır
	return _iki_kemik(x + kay, y)

## kalçaya göre (ileri, aşağı) noktasına basan bacağın açıları; diz hep öne kırılır
static func _iki_kemik(x: float, y: float) -> Vector2:
	var u2 := minf(x * x + y * y, BACAK * BACAK)
	var q := acos(clampf((u2 - THIGH * THIGH - SHIN * SHIN) / (2.0 * THIGH * SHIN), -1.0, 1.0))
	q = minf(q, DIZ_EN)
	return Vector2(atan2(x, y) + atan2(SHIN * sin(q), THIGH + SHIN * cos(q)), q)

const DIZ_EN := 2.4   # dizin en çok bükümü

## iki duruş arası (u 0–1): durup işe başlarken, otururken, kalkarken kol ve bacak bir anda sıçramasın
const KARIS := ["lean", "thn", "thf", "knn", "knf", "uan", "uaf", "eln", "elf", "hd", "hop", "tool", "tw"]
static func karistir(a: Dictionary, b: Dictionary, u: float) -> void:
	for q in KARIS:
		b[q] = lerpf(a[q], b[q], u)

static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)

static func _dir(a: float) -> Vector2:
	return Vector2(sin(a), cos(a))

## Köylüyü çizer. pre: parça ön eki (ör. "pm03"). f: 1 sağa, -1 sola bakar. k: boy katı.
## Dönüş: başın tepesi (rol işareti için).
static func draw(ci: CanvasItem, tex: Texture2D, sp: Dictionary, pre: String, P: Dictionary, p: Vector2, f: float, k: float, col: Color, prop: String, tp: float, ek := {}) -> Vector2:
	var yon: int = ek.get("yon", 0)   # 1 önden, -1 arkadan (tools/yon.py resimleri)
	if yon != 0:
		var Y = _kayit_y.get(pre)
		if Y == null:
			Y = _yon_parcalar(sp, pre)
		if not Y.is_empty():
			return _draw_yon(ci, tex, sp, pre, Y[0 if yon > 0 else 1], P, p, f, k, col, prop, tp, ek, yon)
	var thn: float = P.thn
	var thf: float = P.thf
	var shn := thn - float(P.knn)
	var shf := thf - float(P.knf)
	# kalça yüksekliği: en alttaki ayak yerde
	var dn := THIGH * cos(thn) + SHIN * cos(shn)
	var df := THIGH * cos(thf) + SHIN * cos(shf)
	var hip := Vector2(0, -maxf(dn, df) - float(P.hop))
	var lean: float = P.lean
	var up := Vector2(sin(lean), -cos(lean))
	var neck := hip + up * TORSO
	# omuz: giysideki kol deliği (gövde kaydının 9. ve 10. alanı); uzak omuz gövdenin öbür yanında
	var sh := hip + up * (TORSO - 1.3)
	var shf_ := sh
	var K = _kayit.get(pre)
	if K == null:
		K = _parcalar(sp, pre)
	if K[6] != null:
		var o: Vector2 = K[6]
		sh = hip + o.rotated(lean)
		shf_ = hip + (o + Vector2(4.0, 0)).rotated(lean)
	sh.x += float(P.tw)
	shf_.x -= float(P.tw)
	var uan: float = P.uan
	var uaf: float = P.uaf
	var fan := uan + float(P.eln)
	var faf := uaf + float(P.elf)
	var el_n := sh + _dir(uan) * UARM
	var hand := el_n + _dir(fan) * (FARM - 1.2)
	if P.get("two", false) and prop != "":
		var hedef := hand + (Vector2(1.6, 0.3) if prop.begins_with("c_") else _dir(fan + tp) * (4.2 if prop.begins_with("sl_") else 2.2))
		if prop == "sl_yay":
			hedef = hand + Vector2(-3.3 - 4.2 * float(P.get("cek", 0.0)), 0.0)   # kirişi tutan el
		var d := hedef - shf_
		var b := FARM - 1.2
		var l := clampf(d.length(), 3.0, UARM + b - 0.05)
		uaf = atan2(d.x, d.y) - acos(clampf((UARM * UARM + l * l - b * b) / (2.0 * UARM * l), -1.0, 1.0))
		var e: Vector2 = shf_ + _dir(uaf) * UARM
		var kalan := shf_ + d.normalized() * l - e
		faf = atan2(kalan.x, kalan.y)
	var el_f := shf_ + _dir(uaf) * UARM
	var kn_n := hip + _dir(thn) * THIGH
	var kn_f := hip + _dir(thf) * THIGH
	var dark := Color(col.r * FAR.r, col.g * FAR.g, col.b * FAR.b, col.a)
	# arka kol, arka bacak, gövde, ön bacak, baş, ön kol
	var kurk: bool = ek.get("kurk", false)   # kışlık: kürk kollar ve paçalar
	var kum = ek.get("kum")   # işinin rengi: boyalı giysi; zırh ya da kürk giyende kuşak
	_part(ci, tex, K[0], shf_, -uaf, UARM, p, f, k, dark)
	if kum != null and not kurk:
		_part(ci, tex, K[8], shf_, -uaf, UARM, p, f, k, dark * (kum as Color))
	_part(ci, tex, K[1], el_f, -faf, FARM, p, f, k, dark)
	if kurk:
		Props.draw(ci, tex, sp, "sl_kol2", el_f, -faf, p, f, k, dark)
		Props.draw(ci, tex, sp, "sl_kol", shf_, -uaf, p, f, k, dark)
	_part(ci, tex, K[2], hip, -thf, THIGH, p, f, k, dark)
	if kurk:
		Props.draw(ci, tex, sp, "sl_paca", hip, -thf, p, f, k, dark)
	_part(ci, tex, K[3], kn_f, -shf, SHIN, p, f, k, dark)
	var kal: int = ek.get("kal", 0)   # kalkan: 1 sırtta, 2 kolda
	if kal == 1:
		Props.draw(ci, tex, sp, "sl_kalkan", hip + up * 6.4 + Vector2(-5.4, 0), lean, p, f * 0.6, k)
	_part(ci, tex, K[4], hip, lean, TORSO, p, f, k, col)
	if kum != null and not ek.has("zir"):
		_part(ci, tex, K[7], hip, lean, TORSO, p, f, k, col * (kum as Color))
	if ek.has("zir") and not kurk:
		Props.draw(ci, tex, sp, ek.zir, hip, lean, p, f * float(ek.get("en", 1.0)), k)
		if kum != null:
			Props.draw(ci, tex, sp, KUSAK[ek.zir][0], hip, lean, p, f * float(ek.get("en", 1.0)), k, kum)
	_part(ci, tex, K[2], hip, -thn, THIGH, p, f, k, col)
	_part(ci, tex, K[3], kn_n, -shn, SHIN, p, f, k, col)
	if kurk:
		Props.draw(ci, tex, sp, "sl_paca", hip, -thn, p, f, k)
		if ek.has("zir"):
			Props.draw(ci, tex, sp, ek.zir, hip, lean, p, f * float(ek.get("en", 1.0)), k)
			if kum != null:
				Props.draw(ci, tex, sp, KUSAK[ek.zir][0], hip, lean, p, f * float(ek.get("en", 1.0)), k, kum)
	var ha := lean + float(P.hd)
	_part(ci, tex, K[5], neck, ha, HEAD, p, f, k, col)
	if ek.has("ak"):   # ağaran saç (tools/ak_sac.py)
		_part(ci, tex, K[9], neck, ha, HEAD, p, f, k, Color(col, col.a * float(ek.ak)))
	if kal == 2:
		Props.draw(ci, tex, sp, "sl_kalkan", el_f + _dir(faf) * 4.0 + Vector2(1.2, 0), 0.06, p, f, k)
	if prop == "sl_yay":
		_kiris(ci, hand, -(fan + tp), float(P.get("cek", -1.0)), p, f, k, str(ek.get("ok", "sl_ok0")))
	if prop != "" and prop.begins_with("b_"):
		Props.draw(ci, tex, sp, prop, hip + up * (TORSO - 1.3) + Vector2(-3.0, 1.0), lean, p, f, k)   # sırtta
	_part(ci, tex, K[0], sh, -uan, UARM, p, f, k, col)
	if kum != null and not kurk:
		_part(ci, tex, K[8], sh, -uan, UARM, p, f, k, col * (kum as Color))
	_part(ci, tex, K[1], el_n, -fan, FARM, p, f, k, col)
	if kurk:
		Props.draw(ci, tex, sp, "sl_kol2", el_n, -fan, p, f, k)
		Props.draw(ci, tex, sp, "sl_kol", sh, -uan, p, f, k)
	if prop != "" and not prop.begins_with("b_"):
		Props.draw(ci, tex, sp, prop, hand, -(fan + tp), p, f, k)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var top := neck + Vector2(sin(ha), -cos(ha)) * HEAD
	return p + Vector2(top.x * f, top.y) * k

## yayın kirişi (cek 0–1 gerginlik, -1 boşta) ve gerilen ok
static func _kiris(ci: CanvasItem, at: Vector2, r: float, cek: float, p: Vector2, f: float, k: float, ok: String) -> void:
	var yer := func(q: Vector2) -> Vector2:
		var v := at + q.rotated(r)
		return p + Vector2(v.x * f, v.y) * k
	# resim ucu aşağı paketli: gövde -x yanında, uçlar (3.3, ±9.8)
	var orta := Vector2(3.3 + 4.2 * maxf(0.0, cek), 0)
	var c := Color(0.86, 0.78, 0.62)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	if absf(f * k) > 0.01:
		ci.draw_polyline(PackedVector2Array([yer.call(Vector2(3.3, -9.7)), yer.call(orta), yer.call(Vector2(3.3, 9.7))]), c, 0.45 * k, true)
	if cek > 0.02:
		Props.draw(ci, null, {}, ok, at + (orta + Vector2(-6.0, 0)).rotated(r), r + PI * 0.5, p, f, k)

static var _kayit := {}   # ön ek -> altı parçanın hazır ölçüleri (her karede ad birleştirip aramamak için)

## Parçaların kaynak dikdörtgeni, dönme noktasına göre yeri ve boy katı: üst kol, alt kol, üst bacak, alt bacak
## (el ve ayak ucu), gövde (kalçadan yukarı), baş (boyundan yukarı). Resmi olmayan parça null. Son sıra omuz yeri.
static func _parcalar(sp: Dictionary, pre: String) -> Array:
	var K := []
	for q in [["_uarm", 1], ["_farm", 2], ["_thigh", 1], ["_shin", 2], ["_body", 3], ["_head", 4]]:
		var n: String = pre + q[0]
		if not sp.has(n):
			K.append(null)
			continue
		var s: Array = sp[n]
		var w: float = s[2]
		var h: float = s[3]
		var ax := w * 0.5
		var ay: float
		var src: float
		match q[1]:
			1:   # iki uçta eklem
				ay = w * 0.42
				src = h - w * 0.84
			2:   # tek eklem
				ay = w * 0.42
				src = h - w * 0.42
			3:
				ay = h - w * 0.22
				src = h - w * 0.38
			_:
				ax = w * 0.45
				ay = h - w * 0.06
				src = h - w * 0.06
		if s.size() > 7:   # gerçek parça: dönme noktası ve eklem uzunluğu kayıtta
			ax = s[4]
			ay = s[5]
			src = s[7]
		K.append([Rect2(s[0], s[1], w, h), Rect2(-ax, -ay, w, h), 1.0 / maxf(1.0, src)])
	var bs: Array = sp.get(pre + "_body", [])   # kalçaya göre omuz yeri (yalnız gerçek parçada)
	K.append(Vector2(float(bs[8]) - float(bs[4]), float(bs[9]) - float(bs[5])) * (TORSO / float(bs[7])) if bs.size() > 9 else null)
	K.append(_kum(sp, pre + "_kum"))
	K.append(_kum(sp, pre + "_yen"))
	K.append(_kum(sp, pre + "_ak"))
	_kayit[pre] = K
	return K

## boyalı kumaş (tools/boya.py): gövdeyle aynı ölçüde gri resim; yoksa null (çocuk)
static func _kum(sp: Dictionary, n: String):
	var s: Array = sp.get(n, [])
	return [Rect2(s[0], s[1], s[2], s[3]), Rect2(-float(s[4]), -float(s[5]), s[2], s[3]), 1.0 / float(s[7])] if s.size() > 7 else null

## zırh ve kürk üstüne kuşak: yandan, önden, arkadan
const KUSAK := {"sl_kurk": ["sl_kurk_k", "sl_kurk_f_k", "sl_kurk_b_k"], "sl_zirh0": ["sl_zirh0_k", "sl_zirh0_f_k", "sl_zirh0_b_k"], "sl_zirh1": ["sl_zirh1_k", "sl_zirh1_f_k", "sl_zirh1_b_k"]}

## Bir parçayı döndürüp çizer. Dörtgeni elde üçgenlemek yerine dönüşümle resim çizilir: ekran kartı bütün
## köylülerin parçalarını tek seferde alır (kalabalık köyde yüzlerce ayrı çizim komutu yerine).
## Çizim bitince dönüşümü Rig.draw sıfırlar.
static func _part(ci: CanvasItem, tex: Texture2D, q, at: Vector2, r: float, ln: float, p: Vector2, f: float, k: float, col: Color) -> void:
	if q == null:
		return
	var sc: float = ln * q[2] * k
	if absf(sc * f) < 0.0001:
		return   # sıfır boyda parça (ör. dönerken yüz 0)
	var cr := cos(r) * sc
	var sr := sin(r) * sc
	ci.draw_set_transform_matrix(Transform2D(Vector2(cr * f, sr), Vector2(-sr * f, cr), Vector2(p.x + at.x * k * f, p.y + at.y * k)))
	ci.draw_texture_rect_region(tex, q[1], q[0], col)


# ---- önden ve arkadan görünüş ----
# Köylü 52 derece dönmüştür: ileri yön (baktığı yer) hem yana hem izleyiciye doğrudur. Eklemler yan duruşun
# açılarından hesaplanıp bu görünüşe izdüşürülür; kısalan kol ve bacak kendiliğinden kısalır.
const DC := 0.616    # cos 52
const DS := 0.788    # sin 52
const EG := 0.34     # izleyiciye yaklaşan nokta ekranda bu kadar aşağı iner
const KALCA := 1.45  # kalça eklemlerinin ortadan uzaklığı

static var _kayit_y := {}   # ön ek -> [önden, arkadan]; her biri [üst bacak, alt bacak, gövde, baş, yakın omuz, uzak omuz]

static func _yon_parcalar(sp: Dictionary, pre: String) -> Array:
	var S := []
	for y in ["f", "b"]:
		var K := []
		for n in ["_thigh", "_shin", "_body", "_head"]:
			if not sp.has(pre + n + y):
				_kayit_y[pre] = []
				return []
			var s: Array = sp[pre + n + y]
			K.append([Rect2(s[0], s[1], s[2], s[3]), Rect2(-float(s[4]), -float(s[5]), s[2], s[3]), 1.0 / float(s[7])])
		var b: Array = sp[pre + "_body" + y]
		var o := TORSO / float(b[7])
		# omuzlar gövdenin iki yanında: yan resimdeki kol deliği geride kaldıkça ikisi birden bir yana kayıyor,
		# uzak kol göğsün ortasından çıkıyordu; ikilinin ortası gövdenin ortasına çekilir
		var kay := clampf(float(b[2]) * 0.5 - (float(b[8]) + float(b[10])) * 0.5, -2.25 * float(b[6]), 2.25 * float(b[6]))
		for q in [8, 10]:
			K.append(Vector2(float(b[q]) + kay - float(b[4]), float(b[9]) - float(b[5])) * o)
		K.append(_kum(sp, pre + "_kum" + y))
		K.append(_kum(sp, pre + "_ak" + y))
		S.append(K)
	_kayit_y[pre] = S
	return S

## yan duruştaki nokta (ileri, aşağı) ve yana kayma -> ekran
static func _iz(ileri: float, asagi: float, yan: float, yon: float) -> Vector2:
	return Vector2(ileri * DC - yan * DS * yon, asagi + EG * (ileri * DS * yon + yan * DC))

## parçayı iki eklem arasına koyar: eni değişmez, boyu eklem aralığına uyar
static func _ara(ci: CanvasItem, tex: Texture2D, q, a: Vector2, b: Vector2, ln: float, p: Vector2, f: float, k: float, col: Color) -> void:
	if q == null or absf(f * k) < 0.0001:
		return
	var d := b - a
	var u := d.length()
	if u < 0.01:
		return
	var e: float = q[2] * ln * k
	var boy: float = q[2] * maxf(u, ln * 0.55) * k
	d /= u
	ci.draw_set_transform_matrix(Transform2D(Vector2(d.y * e * f, -d.x * e), Vector2(d.x * boy * f, d.y * boy), Vector2(p.x + a.x * k * f, p.y + a.y * k)))
	ci.draw_texture_rect_region(tex, q[1], q[0], col)

static func _aci(a: Vector2, b: Vector2) -> float:
	return -atan2(b.x - a.x, b.y - a.y)

static func _draw_yon(ci: CanvasItem, tex: Texture2D, sp: Dictionary, pre: String, Y: Array, P: Dictionary, p: Vector2, f: float, k: float, col: Color, prop: String, tp: float, ek: Dictionary, yon: int) -> Vector2:
	var K = _kayit.get(pre)
	if K == null:
		K = _parcalar(sp, pre)
	var yn := float(yon)
	var thn: float = P.thn
	var thf: float = P.thf
	var shn := thn - float(P.knn)
	var shf := thf - float(P.knf)
	var boy := maxf(THIGH * cos(thn) + SHIN * cos(shn), THIGH * cos(thf) + SHIN * cos(shf)) + float(P.hop)
	var lean: float = P.lean
	var hip := Vector2(0, -boy)
	# bacaklar
	var hn := _iz(0, -boy, KALCA, yn)
	var hf := _iz(0, -boy, -KALCA, yn)
	var kn := _iz(THIGH * sin(thn), -boy + THIGH * cos(thn), KALCA, yn)
	var kf := _iz(THIGH * sin(thf), -boy + THIGH * cos(thf), -KALCA, yn)
	var an := _iz(THIGH * sin(thn) + SHIN * sin(shn), -boy + THIGH * cos(thn) + SHIN * cos(shn), KALCA, yn)
	var af := _iz(THIGH * sin(thf) + SHIN * sin(shf), -boy + THIGH * cos(thf) + SHIN * cos(shf), -KALCA, yn)
	# gövde
	var neck := _iz(TORSO * sin(lean), -boy - TORSO * cos(lean), 0, yn)
	var gr := atan2(neck.x - hip.x, hip.y - neck.y)
	var sn: Vector2 = hip + (Y[4] as Vector2).rotated(gr)
	var sf: Vector2 = hip + (Y[5] as Vector2).rotated(gr)
	var don := _iz(P.tw, 0, 0, yn)
	sn += don
	sf -= don
	# kollar: omuzdan sarkar, açıları yan duruştaki gibi
	var uan: float = P.uan
	var uaf: float = P.uaf
	var fan := uan + float(P.eln)
	var faf := uaf + float(P.elf)
	var en := sn + _iz(UARM * sin(uan), UARM * cos(uan), 0, yn)
	var ef := sf + _iz(UARM * sin(uaf), UARM * cos(uaf), 0, yn)
	var yuk := prop.begins_with("c_")
	var icn := -1.9 if yuk else 0.0     # yükü iki elle ortada tutar
	var dis := 3.6 if yon > 0 and prop != "" and not yuk and not prop.begins_with("b_") else 0.0   # mızrak, değnek yüzü kapatmasın
	var wn := en + _iz((FARM - 1.2) * sin(fan), (FARM - 1.2) * cos(fan), icn + dis, yn)
	var wf := ef + _iz((FARM - 1.2) * sin(faf), (FARM - 1.2) * cos(faf), -icn, yn)
	var elf := UARM * sin(uaf) + FARM * sin(faf)     # el ne kadar ileride
	var eln := UARM * sin(uan) + FARM * sin(fan)
	var dark := Color(col.r * 0.88, col.g * 0.87, col.b * 0.86, col.a)
	var kurk: bool = ek.get("kurk", false)
	var kum = ek.get("kum")
	var ze := "_f" if yon > 0 else "_b"
	var uzak_once := not (yon > 0 and elf > 3.0)     # önden: öne uzanan uzak kol göğsün önünde
	var yakin_once := yon < 0 and eln > 3.0 and yuk    # arkadan: kucağındaki yük gövdenin ardında
	var el := (wn + wf) * 0.5 + Vector2(0, 0.6) if yuk else wn
	var kal: int = ek.get("kal", 0)
	if kal == 1 and yon > 0:
		Props.draw(ci, tex, sp, "sl_kalkan", hip + Vector2(-1.4, -7.4), gr, p, f, k, dark)
	if prop.begins_with("b_") and yon > 0:
		Props.draw(ci, tex, sp, prop, _iz(-3.4, -boy - TORSO + 1.6, 0, yn), gr, p, f, k)
	if uzak_once:
		_kol_yon(ci, tex, sp, K, sf, ef, wf, kurk, p, f, k, dark, kum)
	if yakin_once:
		if yuk:
			Props.draw(ci, tex, sp, prop, el, 0.0, p, f, k)
		_kol_yon(ci, tex, sp, K, sn, en, wn, kurk, p, f, k, col, kum)
	# öne uzanan uyluk (oturma): önden gövdenin önünde, arkadan ardında
	var otur := thn > 0.8 or thf > 0.8
	var B := [hf, kf, af, hn, kn, an]
	if not (otur and yon > 0):
		_bacak_yon(ci, tex, sp, Y, B, yon, kurk, p, f, k, col, dark)
	if ek.has("tabure"):
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		(ek.tabure as Callable).call()
	_part(ci, tex, Y[2], hip, gr, TORSO, p, f, k, col)
	if kum != null and not ek.has("zir"):
		_part(ci, tex, Y[6], hip, gr, TORSO, p, f, k, col * (kum as Color))
	if otur and yon > 0:
		_bacak_yon(ci, tex, sp, Y, B, yon, kurk, p, f, k, col, dark)
	if ek.has("zir"):
		Props.draw(ci, tex, sp, str(ek.zir) + ze, hip, gr, p, f * float(ek.get("en", 1.0)), k)
		if kum != null:
			Props.draw(ci, tex, sp, KUSAK[ek.zir][1 if yon > 0 else 2], hip, gr, p, f * float(ek.get("en", 1.0)), k, kum)
	if not uzak_once:
		_kol_yon(ci, tex, sp, K, sf, ef, wf, kurk, p, f, k, col, kum)
	var ha := gr + float(P.hd) * DC
	_part(ci, tex, Y[3], neck, ha, HEAD, p, f, k, col)
	if ek.has("ak"):
		_part(ci, tex, Y[7], neck, ha, HEAD, p, f, k, Color(col, col.a * float(ek.ak)))
	if kal == 1 and yon < 0:
		Props.draw(ci, tex, sp, "sl_kalkan", hip + Vector2(-0.6, -6.6), gr, p, f * 0.9, k)
	if prop.begins_with("b_") and yon < 0:
		Props.draw(ci, tex, sp, prop, _iz(-2.6, -boy - TORSO + 1.8, 0, yn), gr, p, f, k)
	var r := 0.0
	if prop != "" and not prop.begins_with("b_") and not yuk:
		var ta := fan + tp
		r = _aci(Vector2.ZERO, _iz(sin(ta), cos(ta), 0, yn))
	if yuk and not yakin_once:
		Props.draw(ci, tex, sp, prop, el, 0.0, p, f, k)
	if prop == "sl_yay":
		_kiris(ci, el, r, float(P.get("cek", -1.0)), p, f, k, str(ek.get("ok", "sl_ok0")))
	if not yakin_once:
		_kol_yon(ci, tex, sp, K, sn, en, wn, kurk, p, f, k, col, kum)
	if prop != "" and not prop.begins_with("b_") and not yuk:
		Props.draw(ci, tex, sp, prop, el, r, p, f, k)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	var top := neck + Vector2(sin(ha), -cos(ha)) * HEAD
	return p + Vector2(top.x * f, top.y) * k

static func _kol_yon(ci: CanvasItem, tex: Texture2D, sp: Dictionary, K: Array, s: Vector2, e: Vector2, w: Vector2, kurk: bool, p: Vector2, f: float, k: float, col: Color, kum = null) -> void:
	_ara(ci, tex, K[0], s, e, UARM, p, f, k, col)
	if kum != null and not kurk:
		_ara(ci, tex, K[8], s, e, UARM, p, f, k, col * (kum as Color))
	var u := w - e
	_ara(ci, tex, K[1], e, e + u * (FARM / (FARM - 1.2)), FARM, p, f, k, col)
	if kurk:
		Props.draw(ci, tex, sp, "sl_kol2", e, _aci(e, w), p, f, k, col)
		Props.draw(ci, tex, sp, "sl_kol", s, _aci(s, e), p, f, k, col)

## iki bacak: önden ayak bileği üstte, arkadan uyluk (etek) üstte kalır
static func _bacak_yon(ci: CanvasItem, tex: Texture2D, sp: Dictionary, Y: Array, B: Array, yon: int, kurk: bool, p: Vector2, f: float, k: float, col: Color, dark: Color) -> void:
	for q in [0, 3]:
		var c := dark if q == 0 else col
		if yon < 0:
			_ara(ci, tex, Y[1], B[q + 1], B[q + 2], SHIN, p, f, k, c)
			_ara(ci, tex, Y[0], B[q], B[q + 1], THIGH, p, f, k, c)
		else:
			_ara(ci, tex, Y[0], B[q], B[q + 1], THIGH, p, f, k, c)
			_ara(ci, tex, Y[1], B[q + 1], B[q + 2], SHIN, p, f, k, c)
	if kurk:
		Props.draw(ci, tex, sp, "sl_paca", B[0], _aci(B[0], B[1]), p, f, k, dark)
		Props.draw(ci, tex, sp, "sl_paca", B[3], _aci(B[3], B[4]), p, f, k)
