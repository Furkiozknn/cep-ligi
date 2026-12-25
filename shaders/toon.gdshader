shader_type spatial;
render_mode unshaded;
// Basamaklı (toon) ışık + kenar parlaması. Oyuncular, top, direkler.
#include "res://shaders/isik.gdshaderinc"
uniform vec4 renk : source_color = vec4(1.0);
uniform vec4 golge_renk : source_color = vec4(0.55, 0.6, 0.75, 1.0);
uniform float kenar = 0.35;
uniform float parlama = 0.0;   // seçili oyuncu vurgusu
varying vec3 gunes;

void vertex() {
	gunes = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
}

void fragment() {
	vec3 isik = toon_isik(dogrusal(renk.rgb), normalize(NORMAL), gunes, VIEW, golge_renk.rgb, kenar);
	ALBEDO = ekrana(isik + dogrusal(renk.rgb * parlama * 0.35));
}
