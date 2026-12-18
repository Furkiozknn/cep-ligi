shader_type spatial;
render_mode unshaded, cull_front;
// Ters kabuk kontur: toon malzemesinin ikinci geçişi. Oyuncular ve top için kalın lacivert çizgi.
uniform vec4 renk : source_color = vec4(0.12, 0.17, 0.28, 1.0);
uniform float kalinlik = 0.035;

void vertex() {
	VERTEX += NORMAL * kalinlik;
}

void fragment() {
	ALBEDO = renk.rgb;
}
