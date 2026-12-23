// Yeni kabile penceresindeki harita resmi (harita_on.gd). Renkler küçük haritayla aynı (mini.gdshader).
shader_type canvas_item;

uniform sampler2D dm : filter_linear_mipmap, repeat_disable;   // r su, g tepe, b ağaç, a kaya
uniform float n_tiles = 192.0;
uniform float en = 112.0;     // görünen kenar (kare), harita ortasında
uniform float w = 100.0;
uniform bool hazir = false;

varying vec2 tp;

void vertex() {
	float k = w / (en * 2.0);
	float x = (VERTEX.x - w * 0.5) / k;
	float y = VERTEX.y * 2.0 / k;
	tp = vec2(y + x, y - x) * 0.5;
}

void fragment() {
	vec2 uv = (tp + (n_tiles - en) * 0.5) / n_tiles;
	vec3 c = vec3(0.20, 0.145, 0.095);
	vec2 o = tp - vec2(en * 0.5);
	float orta = length(vec2(o.x - o.y, (o.x + o.y) * 0.5)) * w / (en * 2.0);   // ortadan uzaklık (arayüz pikseli)
	float px = max(fwidth(tp.x) + fwidth(tp.y), 0.0001);
	if (hazir) {
		vec4 d = texture(dm, uv, -0.6);
		c = vec3(0.385, 0.48, 0.14);
		c = mix(c, vec3(0.475, 0.395, 0.285), smoothstep(0.3, 0.7, d.g));
		c = mix(c, vec3(0.17, 0.26, 0.08), min(1.0, d.b * 1.25) * 0.95);
		c = mix(c, vec3(0.66, 0.65, 0.62), min(1.0, d.a * 1.9) * 0.9);
		c = mix(c, vec3(0.13, 0.41, 0.54), smoothstep(0.30, 0.55, d.r));
		// köyün ateşi: ortada turuncu nokta, koyu halka
		float R = w > 150.0 ? 3.4 : 2.0;
		c = mix(c, vec3(0.10, 0.06, 0.03), 1.0 - smoothstep(R + 1.0, R + 2.0, orta));
		c = mix(c, vec3(1.0, 0.66, 0.18), 1.0 - smoothstep(R - 0.5, R + 0.5, orta));
	}
	// kenar çizgisi
	float kn = min(min(tp.x, tp.y), min(en - tp.x, en - tp.y));
	c = mix(vec3(0.62, 0.45, 0.27), c, smoothstep(px * 0.8, px * 1.8, kn));
	COLOR = vec4(c, 1.0);
}
