shader_type canvas_item;
// Dünya resimleri: küçültülmüş kopyanın yarım basamak keskini okunur. Sıradan süzgeç iki basamağın ortasını alıp yumuşatıyordu.
// Keskin okunan resim kıpırdarken kenarında pırıldar; bu yüzden köylü, hayvan ve silah sayfaları (hep hareketli) piksel başına
// dört noktadan okunur, ötekiler yalnız harita kayarken yumuşar (main._netlik).
uniform float kay = -0.5;
uniform vec2 canli = vec2(0.0);      // hareketli sayfaların yüksekliği (piksel)
varying vec4 renk;

void vertex() {
	renk = COLOR;
}

void fragment() {
	float h = 1.0 / TEXTURE_PIXEL_SIZE.y;
	vec2 x = dFdx(UV);
	vec2 y = dFdy(UV);
	vec4 c;
	if (min(abs(h - canli.x), abs(h - canli.y)) < 0.5) {
		vec4 a = texture(TEXTURE, UV + 0.125 * x + 0.375 * y, -0.5);
		vec4 b = texture(TEXTURE, UV - 0.125 * x - 0.375 * y, -0.5);
		vec4 d = texture(TEXTURE, UV + 0.375 * x - 0.125 * y, -0.5);
		vec4 e = texture(TEXTURE, UV - 0.375 * x + 0.125 * y, -0.5);
		c.a = a.a + b.a + d.a + e.a;
		c.rgb = (a.rgb * a.a + b.rgb * b.a + d.rgb * d.a + e.rgb * e.a) / max(c.a, 0.0001);      // saydam noktanın rengi karışmasın
		c.a *= 0.25;
	} else {
		c = texture(TEXTURE, UV, kay);
	}
	COLOR = c * renk;
}
