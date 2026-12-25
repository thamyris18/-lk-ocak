shader_type canvas_item;
// Tam ekran renk ayarı: kenar keskinliği, doygunluk, karşıtlık, gölgede serin / ışıkta sıcak ton, kenar koyulaşması, sabah sisi.
// Dünya, gece ışıkları ve hava katmanının üstünde, arayüzün altında çalışır.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform float kes = 0.14;            // kenar keskinliği (0 = yok); parlak ve koyu uçlarda kendiliğinden azalır
uniform float sat = 1.1;
uniform float con = 1.06;
uniform float vig = 0.3;
uniform float haze = 0.0;            // 0..1 sabah sisi
uniform vec3 haze_col = vec3(0.86, 0.84, 0.8);
uniform float aspect = 2.16;
// bulut gölgeleri: dünyayla birlikte kayar (kamera köşesi ve görünen alan dünya pikseliyle verilir)
uniform vec2 cam_tl = vec2(0.0);
uniform vec2 cam_sz = vec2(844.0, 390.0);
uniform float cloud = 0.0;
uniform float ctime = 0.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec3 c = textureLod(scr, SCREEN_UV, 0.0).rgb;
	vec2 px = SCREEN_PIXEL_SIZE;
	vec3 y1 = textureLod(scr, SCREEN_UV - vec2(0.0, px.y), 0.0).rgb;
	vec3 y2 = textureLod(scr, SCREEN_UV + vec2(0.0, px.y), 0.0).rgb;
	vec3 y3 = textureLod(scr, SCREEN_UV - vec2(px.x, 0.0), 0.0).rgb;
	vec3 y4 = textureLod(scr, SCREEN_UV + vec2(px.x, 0.0), 0.0).rgb;
	vec3 mn = min(c, min(min(y1, y2), min(y3, y4)));
	vec3 mx = max(c, max(max(y1, y2), max(y3, y4)));
	vec3 kw = -kes * sqrt(clamp(min(mn, 1.0 - mx) / max(mx, vec3(0.0001)), 0.0, 1.0));
	c = clamp((c + (y1 + y2 + y3 + y4) * kw) / (1.0 + 4.0 * kw), 0.0, 1.0);
	if (cloud > 0.001) {
		vec2 w = cam_tl + SCREEN_UV * cam_sz;
		vec2 q = w * vec2(0.0016, 0.0032) + vec2(ctime * 0.010, ctime * 0.004);
		float n = vnoise(q) * 0.6 + vnoise(q * 2.13 + 7.1) * 0.3 + vnoise(q * 4.7 + 3.3) * 0.1;
		c *= 1.0 - 0.32 * cloud * smoothstep(0.44, 0.66, n);
	}
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, sat);
	c = (c - 0.5) * con + 0.5;
	// ayrık tonlama: açık yerler hafif sıcak, koyu yerler hafif serin
	c += vec3(0.025, 0.012, -0.02) * smoothstep(0.45, 1.0, l);
	c += vec3(-0.012, 0.0, 0.022) * (1.0 - smoothstep(0.0, 0.35, l));
	// sis: ekranın üstüne (uzağa) doğru daha yoğun
	c = mix(c, haze_col, haze * (0.12 + 0.2 * (1.0 - SCREEN_UV.y)));
	vec2 d = (SCREEN_UV - 0.5) * vec2(aspect, 1.0) / (0.5 * aspect);
	c *= 1.0 - vig * smoothstep(0.55, 1.25, length(d));
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}
