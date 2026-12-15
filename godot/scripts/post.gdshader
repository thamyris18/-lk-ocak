shader_type canvas_item;
// Tam ekran renk ayarı: doygunluk, karşıtlık, gölgede serin / ışıkta sıcak ton, kenar koyulaşması, sabah sisi.
// Dünya, gece ışıkları ve hava katmanının üstünde, arayüzün altında çalışır.
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
uniform float sat = 1.1;
uniform float con = 1.06;
uniform float vig = 0.3;
uniform float haze = 0.0;            // 0..1 sabah sisi
uniform vec3 haze_col = vec3(0.86, 0.84, 0.8);
uniform float aspect = 2.16;

void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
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
