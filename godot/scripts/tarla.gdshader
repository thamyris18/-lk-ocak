// Tarla toprağı: kare başına bir noktalı harita (r tarla var mı, g verim, b dinleniyor, a yapım ilerlemesi)
// doğrusal okunur; kenar gürültüyle bozulup yumuşar, komşu tarlalar kendiliğinden birleşir.
// Saban izleri i yönünde, karede 3 sıra: tools/ekin.py'deki ekin sıraları sırtlara denk gelir.
shader_type canvas_item;

uniform sampler2D fmap : filter_linear, repeat_disable;
uniform sampler2D smap : filter_nearest, repeat_disable;   // komşu tarla sınırları (tarla.gd _sinir)
uniform float n_tiles = 192.0;
uniform float snow = 0.0;
uniform float wet = 0.0;

varying vec2 tp;

void vertex() {
	tp = vec2(VERTEX.x / 32.0 + VERTEX.y / 16.0, VERTEX.y / 16.0 - VERTEX.x / 32.0) * 0.5;
}

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 wob = vec2(noise(tp * 2.3), noise(tp * 2.3 + 17.0)) - 0.5;
	vec4 m = texture(fmap, (tp + wob * 0.16) / n_tiles);
	float n1 = noise(tp * 7.0);
	float n2 = noise(tp * vec2(9.0, 24.0));
	float n3 = noise(tp * 31.0);
	float ed = m.r + (n1 - 0.5) * 0.16 + (n3 - 0.5) * 0.08;
	float a = smoothstep(0.36, 0.52, ed);
	// iki tarlanın arasında dar, girintili ot şeridi (yer yer silik; karın altında görünmez)
	float serit = 0.0;
	int sb = int(texture(smap, (floor(tp) + 0.5) / n_tiles).r * 255.0 + 0.5);
	if (sb > 0) {
		vec2 sf = fract(tp);
		float sd = 1.0;
		if ((sb & 1) != 0) sd = min(sd, sf.x);
		if ((sb & 2) != 0) sd = min(sd, 1.0 - sf.x);
		if ((sb & 4) != 0) sd = min(sd, sf.y);
		if ((sb & 8) != 0) sd = min(sd, 1.0 - sf.y);
		float sn = noise(tp * 1.1 + 40.0);
		serit = (1.0 - smoothstep(0.02, 0.12, sd + (n1 - 0.5) * 0.15 + (n3 - 0.5) * 0.09)) * (1.0 - snow) * (0.35 + 0.65 * smoothstep(0.25, 0.65, sn));
	}
	if (a <= 0.003) {
		COLOR = vec4(0.0);
	} else {
		vec3 st = m.gba / max(m.r, 0.05);
		// yapılırken toprak yer yer açılır
		float pr = clamp(st.z, 0.0, 1.0);
		a *= pr >= 0.995 ? 1.0 : smoothstep(-0.12, 0.12, pr * 1.15 + 0.12 - (n1 * 0.7 + n2 * 0.3));
		// saban izi: sırt açık, karık koyu; uzaktan düzleşir
		float w = tp.y * 3.0 + (noise(vec2(tp.x * 1.7, floor(tp.y * 3.0))) - 0.5) * 0.12;
		float fade = 1.0 - smoothstep(0.35, 1.1, fwidth(tp.y * 3.0));
		float ridge = 0.5 - 0.5 * cos(6.28318 * w);
		float slope = sin(6.28318 * w);
		vec3 poor = vec3(0.66, 0.54, 0.38);
		vec3 rich = vec3(0.52, 0.375, 0.24);
		vec3 c = mix(poor, rich, clamp(st.x * 1.15, 0.0, 1.0));
		float lum = 0.86 + (ridge - 0.5) * 0.27 * fade + slope * 0.11 * fade;
		lum += (noise(tp * 0.45 + 3.0) - 0.5) * 0.16;   // yer yer açık ve koyu toprak
		lum += (n2 - 0.5) * 0.22 + (n3 - 0.5) * 0.20 * fade;
		c *= lum;
		// tek tük kesek ve taş
		float cl = smoothstep(0.86, 0.93, noise(tp * 13.0 + 5.0)) * fade;
		c = mix(c, c * 1.35 + 0.03, cl * 0.6);
		c *= mix(1.0, 0.72, wet);
		// nadas: otlar bürür
		float ot = clamp(st.y, 0.0, 1.0) * smoothstep(0.34, 0.62, n1 * 0.55 + n2 * 0.45);
		c = mix(c, vec3(0.36, 0.43, 0.17) * (0.75 + n3 * 0.5), ot * 0.85);
		// kenarda otla karışan sürülmemiş şerit
		c = mix(mix(c, vec3(0.44, 0.45, 0.22), 0.55) * (0.86 + n3 * 0.2), c, smoothstep(0.5, 0.74, ed));
		// kar önce karıklarda birikir; tam karda tarla da ak örtünün altında kalır, saban izi yer yer silinmiş hafif bir kabartıdır
		float kar = clamp(snow * 1.75 - ridge * 0.34 - n1 * 0.24, 0.0, 1.0);
		vec3 ak = vec3(0.795, 0.835, 0.820) * (0.92 + 0.16 * noise(tp * 0.9 + 9.0) + (n1 - 0.5) * 0.06);
		float iz = smoothstep(0.30, 0.72, noise(tp * vec2(0.55, 1.1) + 31.0));
		ak *= 1.0 + (slope * 0.066 + (ridge - 0.5) * 0.070) * fade * mix(0.25, 1.0, iz);
		ak = mix(ak, c * 1.25, smoothstep(0.84, 0.97, n2 * 0.7 + ridge * 0.3) * 0.30 * fade * iz);   // sırtlarda tek tük toprak
		c = mix(c, ak, kar * 0.97);
		c = mix(c, c * vec3(0.62, 0.78, 0.42), serit * 0.8);   // sınırda toprak otla karışık, koyu
		a *= 1.0 - 0.55 * smoothstep(0.75, 1.0, kar);   // tam karda altındaki kar örtüsünün dokusu tarlada da görünür
		COLOR = vec4(c, a * (1.0 - serit * 0.55));
	}
}
