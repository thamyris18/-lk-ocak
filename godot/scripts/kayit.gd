extends RefCounted
## Güvenli kayıt dosyası. Yazma: önce "x.tmp", denetim, eski dosya "x.bak" olur, yenisi yerine geçer.
## Hiçbir anda diskte sağlam kopyasız kalınmaz: yazarken uygulama kapansa da bir önceki kayıt durur.
## Okunamayan dosya silinmez, "x.bozuk" adıyla kenara alınır.

static func yaz(p: String, metin: String) -> bool:
	var tmp := p + ".tmp"
	var veri := metin.to_utf8_buffer()
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	var ok := f.store_buffer(veri)
	f.flush()
	ok = ok and f.get_error() == OK
	f.close()
	if ok:   # disk dolunca yazma yarım kalabilir: gerçekten hepsi yazıldı mı
		var r := FileAccess.open(tmp, FileAccess.READ)
		ok = r != null and r.get_length() == veri.size()
		if r != null:
			r.close()   # Windows açık dosyanın adını değiştirmez: kapanmazsa kayıt yazılamıyordu
	if not ok:
		DirAccess.remove_absolute(tmp)
		return false
	if FileAccess.file_exists(p):
		if FileAccess.file_exists(p + ".bak"):
			DirAccess.remove_absolute(p + ".bak")
		DirAccess.rename_absolute(p, p + ".bak")
	return DirAccess.rename_absolute(tmp, p) == OK

## okunacak dosyalar, yeniden eskiye. Asıl dosya yoksa (tam yer değiştirirken kapanmış) yeni yazılan tmp denenir
static func adaylar(p: String) -> Array:
	return [p if FileAccess.file_exists(p) else p + ".tmp", p + ".bak"].filter(func(q): return FileAccess.file_exists(q))

static func var_mi(p: String) -> bool:
	return not adaylar(p).is_empty()

## tek dosyayı çözer: sözlük değilse null
static func coz(p: String) -> Variant:
	return metin_coz(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else null

static func metin_coz(s: String) -> Variant:
	var js := JSON.new()
	return js.data if js.parse(s) == OK and typeof(js.data) == TYPE_DICTIONARY else null

## okunabilen ilk aday (yoksa null)
static func oku(p: String) -> Variant:
	for q in adaylar(p):
		var d = coz(q)
		if d != null:
			return d
	return null

static func sil(p: String) -> void:
	for q in [p, p + ".tmp", p + ".bak"]:
		if FileAccess.file_exists(q):
			DirAccess.remove_absolute(q)

## okunamayan asıl dosyayı kenara alır (sonraki kayıt sağlam yedeğin üstüne bozuğu taşımasın)
static func ayir(p: String) -> void:
	if FileAccess.file_exists(p):
		if FileAccess.file_exists(p + ".bozuk"):
			DirAccess.remove_absolute(p + ".bozuk")
		DirAccess.rename_absolute(p, p + ".bozuk")
