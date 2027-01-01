shader_type canvas_item;
// Karda ayak izi: bir parça = bir adım boyu yol. UV.x yol boyunca, UV.y sola-sağa. INSTANCE_CUSTOM: doğduğu saat, tür, uzunluk, tohum.
uniform float simdi = 0.0;
uniform float omur = 150.0;
uniform float kar = 1.0;
varying vec4 oz;
varying vec2 yer;
void vertex() {
	oz = INSTANCE_CUSTOM;
	yer = UV;
}
// eğik elips: 1 içinde, 0 dışında
float oval(vec2 p, vec2 c, vec2 r) {
	float d = length((p - c) / r);
	return 1.0 - smoothstep(0.62, 1.08, d);
}
float iz(vec2 p, float tur) {
	// p.x: 0–1 iki adımlık yol, p.y: -1…1
	float a = 0.0;
	for (int k = 0; k < 2; k++) {
		float s = k == 0 ? -1.0 : 1.0;
		vec2 c = vec2(0.27 + 0.47 * float(k), 0.46 * s);
		if (tur < 0.5) {          // ayak: topuk ve taban
			a = max(a, oval(p, c + vec2(0.045, 0.0), vec2(0.085, 0.27)));
			a = max(a, oval(p, c - vec2(0.065, 0.0), vec2(0.055, 0.21)));
		} else if (tur < 1.5) {   // çatal toynak
			a = max(a, oval(p, c + vec2(0.0, 0.15), vec2(0.075, 0.12)));
			a = max(a, oval(p, c - vec2(0.0, 0.15), vec2(0.075, 0.12)));
		} else if (tur < 2.5 || (tur > 3.5 && tur < 4.5)) {   // pati: taban ve parmaklar
			a = max(a, oval(p, c - vec2(0.03, 0.0), vec2(0.055, 0.22)));
			for (int q = -1; q <= 1; q++)
				a = max(a, oval(p, c + vec2(0.055 - 0.012 * abs(float(q)), 0.19 * float(q)), vec2(0.030, 0.10)));
		} else if (tur < 3.5) {   // mamut, gergedan
			a = max(a, oval(p, c, vec2(0.17, 0.40)));
		} else {                  // tavşan: arka ayaklar yan yana, öndekiler peş peşe
			a = max(a, oval(p, vec2(0.62, 0.45 * s), vec2(0.10, 0.20)));
			a = max(a, oval(p, vec2(0.28 + 0.12 * s, 0.10 * s), vec2(0.045, 0.14)));
		}
	}
	return a;
}
void fragment() {
	float yas = (simdi - oz.x) / omur;
	vec2 p = vec2(yer.x, (yer.y - 0.5) * 2.0);
	float a = iz(p, oz.y);
	float kn = iz(p - vec2(0.022, 0.085), oz.y);       // güneş sol üstten: izin sağ alt kenarı aydınlık
	float sol = smoothstep(1.0, 0.35, yas) * step(0.0, yas) * step(yas, 1.0) * kar;
	float golge = a;
	float isik = max(0.0, kn - a);
	vec3 c = mix(vec3(0.33, 0.41, 0.50), vec3(1.0), isik / max(0.001, golge + isik));
	COLOR = vec4(c, (golge * 0.60 + isik * 0.60) * sol);
}
