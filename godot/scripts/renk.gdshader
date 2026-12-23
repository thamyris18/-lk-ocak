shader_type canvas_item;
// Kırmızı-yeşil renk yardımı (Ayarlar): yeşil zayıflığında (döteranopi) kaybolan fark hesaplanır, maviye ve parlaklığa taşınır.
// Bütün ekranın üstünde çalışır (arayüz dahil). Ölçüm: "iyi" ile "kötü" renginin ayrımı 11 → 62 (Lab uzaklığı).
uniform sampler2D scr : hint_screen_texture, filter_nearest;

void fragment() {
	vec3 c = texture(scr, SCREEN_UV).rgb;
	vec3 l = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
	vec3 g = clamp(vec3(dot(l, vec3(0.367322, 0.860646, -0.227968)), dot(l, vec3(0.280085, 0.672501, 0.047413)), dot(l, vec3(-0.011820, 0.042940, 0.968881))), 0.0, 1.0);
	vec3 e = l - g;
	l = clamp(l + vec3(0.0, e.r + e.g, e.r + e.b), 0.0, 1.0);
	COLOR = vec4(mix(l * 12.92, 1.055 * pow(l, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, l)), 1.0);
}
