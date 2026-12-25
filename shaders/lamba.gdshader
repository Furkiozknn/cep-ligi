shader_type spatial;
render_mode unshaded;
// Projektör başlığı: gündüz açık renk boya, gece kendi ışığıyla parlar.
#include "res://shaders/isik.gdshaderinc"
uniform float guc = 0.0;
varying vec3 gunes;

void vertex() {
	gunes = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 a = dogrusal(vec3(0.9, 0.9, 0.85));
	// motorun hazır malzemesi dağınık ışığı Burley ile hesaplar; görüntü aynı kalsın diye farkı eklenir
	float nl = clamp(dot(n, gunes), 0.0, 1.0);
	float lh = clamp(dot(gunes, normalize(VIEW + gunes)), 0.0, 1.0);
	float fd = 2.0 * lh * lh - 0.5;
	float burley = (1.0 + fd * pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 5.0)) * (1.0 + fd * pow(1.0 - nl, 5.0));
	vec3 boya = mat_isik(a, n, gunes, VIEW, 1.0, 0.5) + a * nl / PI * gunes_renk * (burley - 1.0);
	ALBEDO = ekrana(boya + dogrusal(vec3(1.0, 0.97, 0.85) * guc));
}
