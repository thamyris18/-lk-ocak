shader_type canvas_item;
// Dünya resimleri: küçültülmüş kopyanın yarım basamak keskini okunur. Sıradan süzgeç iki basamağın ortasını alıp yumuşatıyordu.
uniform float kay = -0.5;
varying vec4 renk;

void vertex() {
	renk = COLOR;
}

void fragment() {
	COLOR = texture(TEXTURE, UV, kay) * renk;
}
