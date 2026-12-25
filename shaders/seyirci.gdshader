shader_type spatial;
render_mode unshaded;
// Tribün: rastgele renkli seyirciler; 'coskun' artınca zıplarlar.
#include "res://shaders/isik.gdshaderinc"
uniform float coskun = 0.0;
uniform float zaman = 0.0;
uniform vec3 taban : source_color = vec3(0.25, 0.27, 0.33);
// sınırlı kıyafet paleti (palet.gd'den)
uniform vec3 p0 : source_color = vec3(0.24, 0.43, 0.62);
uniform vec3 p1 : source_color = vec3(0.88, 0.38, 0.29);
uniform vec3 p2 : source_color = vec3(0.96, 0.93, 0.85);
uniform vec3 p3 : source_color = vec3(0.29, 0.35, 0.5);
uniform vec3 p4 : source_color = vec3(1.0, 0.82, 0.25);
uniform vec3 p5 : source_color = vec3(0.85, 0.78, 0.64);
varying vec3 dunya;
varying vec3 dnormal;
varying vec3 gunes;
void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	gunes = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 hucre = floor(vec2(dunya.x + dunya.z, dunya.y) * vec2(2.2, 2.6));
	vec2 f = fract(vec2(dunya.x + dunya.z, dunya.y) * vec2(2.2, 2.6));
	float h = hash(hucre);
	float zip = coskun * max(sin(zaman * 9.0 + h * 6.28), 0.0) * 0.25;
	float kafa = 1.0 - smoothstep(0.18, 0.24, length(f - vec2(0.5, 0.62 + zip)));
	float govde = step(abs(f.x - 0.5), 0.24) * step(f.y, 0.45 + zip) ;
	float s = fract(h * 7.31) * 6.0;
	vec3 renk = s < 1.0 ? p0 : (s < 2.0 ? p1 : (s < 3.0 ? p2 : (s < 4.0 ? p3 : (s < 4.6 ? p4 : p5))));
	vec3 deri = mix(vec3(0.95, 0.78, 0.62), vec3(0.45, 0.3, 0.2), hash(hucre + 3.1));
	vec3 c = taban;
	if (h > 0.18) {
		c = mix(c, renk * 0.9, govde);
		c = mix(c, deri, kafa);
	}
	// basamakların üst yüzü düz beton
	c = mix(c, taban * 1.15, step(0.7, dnormal.y));
	ALBEDO = ekrana(mat_isik(dogrusal(c), normalize(NORMAL), gunes, VIEW, 1.0, 0.5));
}
