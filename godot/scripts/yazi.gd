## Yazı boyu (Ayarlar › Yazı; ilk açılışta Küçük, kullanıcı isteği): küçük yazılar büyür ya da küçülür, başlıklar ve
## üst şerit olduğu gibi kalır (yer dar). kat: -1 küçük, 0 normal, 1 büyük, 2 çok büyük.
## Her Label, Button ve RichTextLabel sahneye girince ele alınır; asıl boy `yb` bilgisinde saklanır.
const EK := {-1: -1, 0: 0, 1: 2, 2: 4}
const EN_AZ := 12        # bundan küçük yazı telefonda okunmaz
const AD := {"Label": "font_size", "Button": "font_size", "RichTextLabel": "normal_font_size"}
var kat := 0
var ui: CanvasLayer

func _init(u: CanvasLayer, k: int) -> void:
	ui = u
	kat = clampi(k, -1, 2)
	ui.get_tree().node_added.connect(_geldi)

static func _tur(n: Node) -> String:
	return "font_size" if n is Label or n is Button else ("normal_font_size" if n is RichTextLabel else "")

func _geldi(n: Node) -> void:
	if kat != 0 and _tur(n) != "":
		_ayarla.call_deferred(n)

func _ayarla(n) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree() or not ui.is_ancestor_of(n) or ui.ust_bar.is_ancestor_of(n) or (n.has_meta("yz_sabit") or n.get_parent().has_meta("yz_sabit")):
		return
	if n.has_meta("sig"):   # dar satır: istenen boy büyür, sığmazsa kendisi küçülür
		if not n.has_meta("sig0"):
			n.set_meta("sig0", n.get_meta("sig"))
		n.set_meta("sig", maxi(EN_AZ, int(n.get_meta("sig0")) + EK[kat]))
		ui.Stil.sig_ayar(n)
		return
	if n.has_meta("dsig"):
		if not n.has_meta("sig0"):
			n.set_meta("sig0", n.get_meta("dsig"))
		n.set_meta("dsig", maxi(EN_AZ, int(n.get_meta("sig0")) + EK[kat]))
		ui.Stil.dugme_ayar(n)
		return
	var a := _tur(n)
	if not n.has_meta("yb"):
		if kat == 0:
			return
		n.set_meta("yb", n.get_theme_font_size(a))
	var b: int = n.get_meta("yb")
	if n is Label and (n.clip_text or n.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
		n.add_theme_font_size_override(a, maxi(mini(b, EN_AZ), b + clampi(kat, -1, 1)) if b <= 15 else b)   # dar kutuda kesilmesin
		return
	n.add_theme_font_size_override(a, boy(b))

func boy(b: int) -> int:
	if kat < 0:
		return maxi(mini(b, EN_AZ), b - 1) if b <= 17 else b
	return b + (EK[kat] if b <= 15 else (ceili(EK[kat] * 0.5) if b <= 17 else 0))

## boyu oyun sırasında değişen yazı (bilgi kartının başlığı): asıl boy her seferinde söylenir
func ver(n: Control, b: int) -> void:
	n.set_meta("yb", b)
	n.add_theme_font_size_override(_tur(n), boy(b))

func sec(k: int) -> void:
	kat = clampi(k, -1, 2)
	var s := [ui]
	while not s.is_empty():
		var n: Node = s.pop_back()
		s.append_array(n.get_children())
		if _tur(n) != "":
			_ayarla(n)
