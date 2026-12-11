// Su: CanvasGroup içindeki yumuşak lekelerin toplamı (alan) bir eşikten geçirilir,
// böylece kıyı kare kare değil yuvarlak çıkar. Kırmızı kanal alan, yeşil derinlik, mavi akarsu payı.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D field_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec3 c_shallow = vec3(0.27, 0.58, 0.64);
uniform vec3 c_deep = vec3(0.07, 0.26, 0.40);
uniform vec3 c_shore = vec3(0.52, 0.74, 0.67);
uniform vec3 c_sand = vec3(0.74, 0.66, 0.50);
uniform float ice = 0.0;
uniform vec3 tint = vec3(1.0);            // gece/tutulma ışığı (CanvasModulate bu katmana uygulanmıyor)
uniform vec2 flow = vec2(0.894, 0.447);   // akarsuyun ekrandaki yönü
uniform float thr = 0.275;                // kıyı eşiği (lekeler 0.25 ağırlıkla toplanır)

varying vec2 wpos;

void vertex() {
	wpos = VERTEX;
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
	vec4 s = textureLod(field_tex, SCREEN_UV, 0.0);
	float fld = s.r;
	float aa = fwidth(fld) * 1.2 + 0.002;
	float inside = smoothstep(thr - aa, thr + aa, fld);
	float t = TIME;
	// suyun dışında ince, yuvarlak kıyı şeridi (kum); dışa doğru çimene karışır
	float beach = smoothstep(thr * 0.42, thr * 0.62, fld);
	if (beach <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		float gr = noise(wpos / 5.0) * 0.6 + noise(wpos / 17.0) * 0.4;
		vec3 sc = c_sand * (0.9 + gr * 0.18);
		float wet = smoothstep(thr * 0.75, thr, fld);   // suya yakın kum ıslak, koyu
		sc = mix(sc, sc * 0.78, wet * (1.0 - ice));
		vec4 sand = vec4(sc, beach * 0.95);
		if (inside <= 0.001) {
			COLOR = vec4(sand.rgb * tint, sand.a);
		} else {
			float depth = clamp(s.g / max(fld, 0.0001), 0.0, 1.0);
			float rv = clamp(s.b / max(fld, 0.0001), 0.0, 1.0);
			float sh = clamp((fld - thr) / (thr * 0.6), 0.0, 1.0);   // kıyıda 0, içeride 1
			vec3 col = mix(c_shore, c_shallow, smoothstep(0.0, 1.0, sh));
			col = mix(col, c_deep, depth * 0.85);
			if (ice > 0.5) {
				// donmuş: akış yok, buz çatlakları
				vec3 ic = vec3(0.78, 0.86, 0.90) + (noise(wpos / 60.0) - 0.5) * 0.08;
				float cr = abs(noise(wpos / 26.0) - 0.5);
				ic -= (1.0 - smoothstep(0.0, 0.03, cr)) * 0.16;
				col = mix(ic * 0.93, ic, sh);
			} else {
				vec2 fd = normalize(flow);
				vec2 pp = vec2(-fd.y, fd.x);
				vec2 q = vec2(dot(wpos, fd), dot(wpos, pp));
				// akarsuda akış yönünde uzayan çizgiler, gölde yavaş kıpırtı
				vec2 uvr = vec2(q.x / 70.0 - t * 0.35, q.y / 14.0);
				vec2 uvl = wpos / 55.0 + vec2(t * 0.04, t * 0.025);
				vec2 uv = mix(uvl, uvr, rv);
				float n1 = noise(uv) * 0.6 + noise(uv * 2.3 + vec2(t * 0.1, -t * 0.07)) * 0.4;
				col += (n1 - 0.5) * 0.11;
				// güneş parıltısı
				float sp = noise(vec2(wpos.x / 11.0, wpos.y / 4.0) + vec2(t * (0.2 + 0.7 * rv), t * 0.15)) * noise(wpos / 23.0 - vec2(t * 0.1, 0.0));
				col += smoothstep(0.42, 0.62, sp) * 0.16 * (1.0 - depth * 0.6);
				// kıyı köpüğü
				float foam = (1.0 - smoothstep(0.0, 0.35, sh)) * smoothstep(0.35, 0.75, noise(wpos / 7.0 + vec2(t * 0.3, 0.0)));
				col = mix(col, vec3(0.92, 0.96, 0.94), foam * 0.5);
			}
			vec4 o = mix(sand, vec4(col, mix(0.9, 0.97, sh)), inside);
			COLOR = vec4(o.rgb * tint, o.a);
		}
	}
}
