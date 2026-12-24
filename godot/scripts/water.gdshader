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

// hücre sınırına yaklaşık uzaklık (düz kenarlı çokgenler)
float catlak(vec2 p) {
	vec2 g = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = g + o;
			vec2 r = o + 0.15 + 0.7 * vec2(hash(h + 0.31), hash(h * 1.7 + 11.13)) - f;
			float d = length(r);
			if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
		}
	}
	return (b - a) * 0.5;
}

void fragment() {
	// alan 8 bit: komşu örneklerin ortalaması basamakları siler, kıyı pürüzsüz akar
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 s = textureLod(field_tex, SCREEN_UV, 0.0);
	if (s.r > 0.06) {   // sudan uzak piksellerde ek okuma yapma
		s *= 0.28;
		s += textureLod(field_tex, SCREEN_UV + px * vec2(3.5, 1.5), 0.0) * 0.18;
		s += textureLod(field_tex, SCREEN_UV + px * vec2(-1.5, 3.5), 0.0) * 0.18;
		s += textureLod(field_tex, SCREEN_UV + px * vec2(-3.5, -1.5), 0.0) * 0.18;
		s += textureLod(field_tex, SCREEN_UV + px * vec2(1.5, -3.5), 0.0) * 0.18;
	}
	float fld = s.r;
	float aa = max(fwidth(fld) * 1.3, 0.006);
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
				vec3 ic = vec3(0.72, 0.82, 0.88) + (noise(wpos / 60.0) - 0.5) * 0.10;
				ic = mix(ic, ic * vec3(0.84, 0.92, 0.97), depth * 0.7);
				// düz kenarlı, kırık kırık çatlaklar: büyük buz levhaları ve daha soluk küçükler
				vec2 cw = wpos * vec2(1.0, 1.9) + (noise(wpos / 9.0) - 0.5) * 5.0;
				float c1 = catlak(cw / 120.0) * 120.0;
				float c2 = catlak(cw / 47.0 + 3.7) * 47.0;
				float m1 = smoothstep(0.30, 0.55, noise(wpos / 70.0 + 5.0));
				float m2 = smoothstep(0.52, 0.72, noise(wpos / 38.0));
				ic += vec3(0.13, 0.11, 0.09) * (1.0 - smoothstep(0.0, 5.0, c1)) * m1 * 0.6;   // çatlak boyunca beyaz kırılma
				ic -= vec3(0.20, 0.15, 0.11) * (1.0 - smoothstep(0.4, 1.5, c1)) * m1;
				ic -= vec3(0.12, 0.09, 0.06) * (1.0 - smoothstep(0.3, 1.1, c2)) * m2;
				// rüzgârın yığdığı ince kar
				float kr = noise(wpos / vec2(46.0, 15.0)) * 0.65 + noise(wpos / vec2(15.0, 6.0) + 8.0) * 0.35;
				ic = mix(ic, vec3(0.90, 0.93, 0.95), smoothstep(0.50, 0.74, kr) * 0.75);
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
				// ince dalga çizgileri: iki kayan gürültünün kesiştiği yerler ışıldar
				vec2 rp = mix(vec2(wpos.x / 26.0, wpos.y / 9.0), vec2(q.x / 34.0 - t * 0.55, q.y / 8.0), rv);
				float ra = noise(rp + vec2(t * 0.16, t * 0.10));
				float rb = noise(rp * 1.23 + vec2(4.7 - t * 0.13, 9.1 + t * 0.12));
				float line = smoothstep(0.90, 1.0, 1.0 - abs(ra - rb));
				float msk = smoothstep(0.35, 0.75, noise(wpos / 48.0 + vec2(t * 0.05, 0.0)));
				col += vec3(0.75, 0.95, 1.0) * line * (0.05 + 0.13 * msk) * (1.0 - depth * 0.45);
				// tek tük güneş pırıltısı
				float gl = noise(vec2(wpos.x / 5.0, wpos.y / 2.2) + vec2(t * 0.5, -t * 0.3)) * line * msk;
				col += smoothstep(0.62, 0.85, gl) * 0.35;
				// kıyı köpüğü
				// (kıyıya uzaklık oyun biriminde: selde sığ ve geniş kıyıda köpük kare kare yayılmasın, ince bir çizgi kalsın)
				float kyu = (fld - thr) * fwidth(wpos.x) / max(fwidth(fld), 0.0015);
				vec2 kw = vec2(wpos.x * 0.8 + wpos.y * 0.6, wpos.y * 1.6 - wpos.x * 0.3);
				float kn = noise(kw / 7.0 + vec2(t * 0.3, 0.0)) * 0.6 + noise(kw / 3.3 + vec2(-t * 0.2, t * 0.1)) * 0.4;
				float foam = (1.0 - smoothstep(0.0, 0.35, sh)) * (1.0 - smoothstep(2.0, 6.5, kyu)) * smoothstep(0.36, 0.70, kn);
				col = mix(col, vec3(0.92, 0.96, 0.94), foam * 0.5);
			}
			vec4 o = mix(sand, vec4(col, mix(0.9, 0.97, sh)), inside);
			COLOR = vec4(o.rgb * tint, o.a);
		}
	}
}
