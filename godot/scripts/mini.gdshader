// Küçük harita zemini: gerçek haritayla aynı renkler (ekran görüntüsünden ölçüldü), yuvarlak kıyı,
// yakında ağaçlar tek tek nokta, uzakta ortalama koyuluk.
shader_type canvas_item;

uniform sampler2D dm : filter_linear_mipmap, repeat_disable;   // r su, g tepe, b ağaç, a çiğnenmiş toprak
uniform sampler2D fogm : filter_linear, repeat_disable;
uniform bool has_fog = false;
uniform float n_tiles = 192.0;
uniform vec2 a0 = vec2(0.0);
uniform float en = 192.0;
uniform float w = 150.0;
uniform vec3 grass = vec3(0.385, 0.48, 0.14);
uniform vec3 tree = vec3(0.19, 0.28, 0.09);
uniform float snow = 0.0;

varying vec2 tp;

void vertex() {
	float k = w / (en * 2.0);
	float x = (VERTEX.x - w * 0.5) / k;
	float y = VERTEX.y * 2.0 / k;
	tp = vec2(y + x, y - x) * 0.5;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	if (tp.x < 0.0 || tp.y < 0.0 || tp.x > en || tp.y > en) {
		COLOR = vec4(0.16, 0.11, 0.07, 0.92);
	} else {
		vec2 p = tp + a0;
		vec2 uv = p / n_tiles;
		vec4 d = texture(dm, uv);
		float px = max(fwidth(p.x) + fwidth(p.y), 0.0001);   // bir pikselde kaç kare
		vec3 c = mix(grass, vec3(0.66, 0.66, 0.67), snow);
		c = mix(c, mix(vec3(0.44, 0.33, 0.225), vec3(0.58, 0.54, 0.52), snow), smoothstep(0.3, 0.7, d.a));
		c = mix(c, mix(vec3(0.475, 0.395, 0.285), vec3(0.59, 0.55, 0.52), snow), smoothstep(0.35, 0.65, d.g));
		vec3 tc = mix(tree, vec3(0.31, 0.34, 0.28), snow);
		// yakında: karenin ağacı küçük yuvarlak
		float dots = 0.0;
		if (px < 1.0) {
			vec2 q = floor(p);
			for (int y = -1; y <= 1; y++) {
				for (int x = -1; x <= 1; x++) {
					vec2 o = q + vec2(float(x), float(y));
					if (textureLod(dm, (o + 0.5) / n_tiles, 0.0).b > 0.5) {
						float r = 0.46 + 0.16 * hash(o);
						dots = max(dots, 1.0 - smoothstep(r - px * 0.6, r + px * 0.6, distance(p, o + 0.5)));
					}
				}
			}
		}
		float tk = mix(dots, min(1.0, d.b * 1.1), smoothstep(0.55, 1.0, px));
		c = mix(c, tc, tk * 0.92);
		float e = max(fwidth(d.r) * 0.8, 0.04);
		c = mix(c, mix(vec3(0.66, 0.58, 0.42), vec3(0.74, 0.74, 0.74), snow), smoothstep(0.22, 0.36, d.r) * (1.0 - smoothstep(0.7, 1.6, px)));
		c = mix(c, mix(vec3(0.13, 0.41, 0.54), vec3(0.62, 0.71, 0.77), snow), smoothstep(0.46 - e, 0.46 + e, d.r));
		if (has_fog) {
			float f = texture(fogm, uv).a / 0.95;
			c = mix(c, vec3(0.235, 0.17, 0.105), smoothstep(0.1, 0.9, f));
		}
		COLOR = vec4(c, 1.0);
	}
}
