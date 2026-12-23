shader_type canvas_item;
render_mode blend_add;
// Gökyüzü olayları (gok.gd): 0 gökkuşağı, 1 kuzey ışıklarının kara vuran perdeleri. Dünyanın üstünde, arayüzün altında.
uniform int tur = 0;
uniform float guc = 0.0;      // 0..1 belirme
uniform float zaman = 0.0;
uniform float en = 2.16;      // en / boy
uniform float kay = 0.0;      // kameranın hafif kayması

float h(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float g1(float x) { float i = floor(x); float f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(i), h(i + 1.0), f); }

vec3 tayf(float x) {   // 0 kırmızı … 1 mor
	vec3 c = clamp(vec3(1.5 - abs(4.0 * x - 0.2), 1.5 - abs(4.0 * x - 1.7), 1.5 - abs(4.0 * x - 3.1)), 0.0, 1.0);
	c.r += 0.45 * smoothstep(0.82, 1.0, x);
	return c;
}

void fragment() {
	vec2 p = vec2(UV.x * en, UV.y);
	vec3 c = vec3(0.0);
	if (tur == 0) {
		float r = distance(p, vec2(en * 0.56 + kay, 1.28));
		float x = (1.12 - r) / 0.105;
		float ic = smoothstep(0.0, 0.12, x) * smoothstep(1.0, 0.86, x);
		c = tayf(clamp(x, 0.0, 1.0)) * ic * 0.30;
		float y = (1.40 - r) / 0.10;   // soluk ikinci yay, renkleri ters
		c += tayf(1.0 - clamp(y, 0.0, 1.0)) * smoothstep(0.0, 0.2, y) * smoothstep(1.0, 0.8, y) * 0.07;
		c *= smoothstep(1.02, 0.55, UV.y);
	} else {
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float x = p.x * (0.9 + fk * 0.25) + kay + fk * 7.3;
			float al = 0.34 + fk * 0.33 - p.x * 0.10 + 0.20 * (g1(x * 1.2 + zaman * 0.09) - 0.5) + 0.035 * sin(x * 2.6 + zaman * 0.35);   // perdenin alt kenarı
			float d = al - UV.y;
			float per = smoothstep(-0.03, 0.03, d) * exp(-max(d, 0.0) * 6.5);
			float tel = 0.6 + 0.4 * g1(x * 13.0 + zaman * 0.6);
			vec3 r = mix(vec3(0.12, 0.95, 0.50), vec3(0.55, 0.25, 0.95), clamp(d * 4.6, 0.0, 1.0));
			c += r * per * tel * 0.40;
		}
	}
	COLOR = vec4(c * guc, 1.0);
}
