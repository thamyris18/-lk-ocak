// Zemin: yumuşak kenarlı lekelerin rengi, dünyaya sabit dikişsiz bir ayrıntı dokusuyla çarpılır
// (R çimen, G toprak, B kar; 0.5 etkisiz). Böylece üst üste binen karolarda ayrıntı bulanmaz.
shader_type canvas_item;
uniform sampler2D detay : repeat_enable, filter_linear_mipmap;
uniform vec3 kanal = vec3(1.0, 0.0, 0.0);
uniform vec3 kazanc = vec3(1.0);
uniform float guc = 1.0;
varying vec2 w;
void vertex() { w = VERTEX; }
void fragment() {
	vec4 c = COLOR;
	float d = dot(texture(detay, w / 256.0).rgb, kanal) - 0.5;
	c.rgb *= kazanc * (1.0 + d * 1.8 * guc);
	COLOR = c;
}
