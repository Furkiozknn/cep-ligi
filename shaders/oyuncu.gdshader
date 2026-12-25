shader_type spatial;
render_mode unshaded;
// Oyuncunun birleşik gövdesi: parçaların rengi köşe renginde, kenar parlaması UV.x'te, seçim vurgusunun yeri UV.y'de.
// Işık toon.gdshader ile aynı; tek malzeme olduğu için oyuncu başına birkaç çizim yeter.
#include "res://shaders/isik.gdshaderinc"
uniform vec4 golge_renk : source_color = vec4(0.55, 0.6, 0.75, 1.0);
uniform float parlama = 0.0;   // seçili oyuncu vurgusu (yalnız forma)
varying vec3 renk;
varying vec3 gunes;

void vertex() {
	renk = COLOR.rgb;
	gunes = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
}

void fragment() {
	vec3 isik = toon_isik(dogrusal(renk), normalize(NORMAL), gunes, VIEW, golge_renk.rgb, UV.x);
	ALBEDO = ekrana(isik + dogrusal(renk * parlama * UV.y * 0.35));
}
