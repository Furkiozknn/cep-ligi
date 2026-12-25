shader_type spatial;
render_mode cull_disabled, unshaded;
// Çim: biçilmiş şeritler, çizgiler ve hafif gürültü. Çizgiler mesafe fonksiyonlarıyla çizilir.
#include "res://shaders/isik.gdshaderinc"
uniform vec2 yari = vec2(20.0, 12.0);
uniform float kale_z = 2.6;
uniform vec3 cim1 : source_color = vec3(0.24, 0.55, 0.22);
uniform vec3 cim2 : source_color = vec3(0.30, 0.63, 0.26);
uniform vec3 cizgi_renk : source_color = vec3(0.98, 0.965, 0.93);
uniform float gece = 0.0;
varying vec3 dunya;
varying vec3 gunes;

void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	gunes = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float cizgi(float d, float k) {
	float w = fwidth(d) * 1.2;
	return 1.0 - smoothstep(k - w, k + w, abs(d));
}

void fragment() {
	vec2 p = dunya.xz;
	float serit = step(0.5, fract(p.x / 4.0));
	vec3 c = mix(cim1, cim2, serit);
	float g = hash(floor(p * 7.0)) * 0.06 + hash(floor(p * 1.3)) * 0.04;
	c *= 0.95 + g;
	float k = 0.06;
	float l = 0.0;
	vec2 a = abs(p);
	// dış çizgi
	if (a.x < yari.x + 0.1 && a.y < yari.y + 0.1) {
		l = max(l, cizgi(a.x - (yari.x - 0.3), k) * step(a.y, yari.y - 0.3));
		l = max(l, cizgi(a.y - (yari.y - 0.3), k) * step(a.x, yari.x - 0.3));
	}
	// orta çizgi ve orta yuvarlak
	l = max(l, cizgi(p.x, k) * step(a.y, yari.y - 0.3));
	l = max(l, cizgi(length(p) - 4.0, k));
	l = max(l, 1.0 - smoothstep(0.14, 0.2, length(p)));
	// ceza sahaları
	float ceza_x = yari.x - 0.3 - 6.0;
	float ceza_z = 7.0;
	l = max(l, cizgi(a.x - ceza_x, k) * step(a.y, ceza_z));
	l = max(l, cizgi(a.y - ceza_z, k) * step(ceza_x, a.x) * step(a.x, yari.x - 0.3));
	float kale_alan_x = yari.x - 0.3 - 2.4;
	l = max(l, cizgi(a.x - kale_alan_x, k) * step(a.y, kale_z + 1.4));
	l = max(l, cizgi(a.y - (kale_z + 1.4), k) * step(kale_alan_x, a.x) * step(a.x, yari.x - 0.3));
	l = max(l, 1.0 - smoothstep(0.12, 0.17, length(vec2(a.x - (yari.x - 0.3 - 4.5), p.y))));
	// ceza yayı
	float yay = length(vec2(a.x - (yari.x - 0.3 - 4.5), p.y)) - 3.6;
	l = max(l, cizgi(yay, k) * step(a.x, ceza_x));
	// kale çizgisinin arkası (ağ içi) koyu
	float ag = step(yari.x, a.x);
	c = mix(c, c * 0.7, ag);
	c = mix(c, cizgi_renk, l * 0.9);
	ALBEDO = ekrana(mat_isik(dogrusal(c), normalize(NORMAL), gunes, VIEW, 0.95, 0.1));
}
