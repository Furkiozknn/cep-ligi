shader_type spatial;
render_mode unshaded;
// Top: hazır modelin dokusu (Loafbrr, CC0), toon ışık.
#include "res://shaders/isik.gdshaderinc"
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform float isi : hint_range(0.0, 1.0) = 0.0;  // pas zinciri: 1 = kor top
uniform int desen = 0;                            // market: 0 doku, 1 karpuz, 2 disko
varying vec3 yer;
varying vec3 gunes;

void vertex() {
	yer = VERTEX;
	gunes = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
}

void fragment() {
	vec3 renk = texture(doku, UV).rgb;
	float siyah = 1.0 - smoothstep(0.15, 0.4, max(renk.r, max(renk.g, renk.b)));
	if (desen > 0) {
		vec3 n = normalize(yer);
		float boylam = atan(n.z, n.x);
		float enlem = asin(clamp(n.y, -1.0, 1.0));
		if (desen == 1) {
			float s = sin(boylam * 8.0 + sin(enlem * 9.0) * 0.55);
			renk = mix(vec3(0.42, 0.72, 0.3), vec3(0.07, 0.28, 0.12), smoothstep(-0.1, 0.35, s));
			siyah = smoothstep(-0.1, 0.35, s);
		} else {
			vec2 h = vec2(boylam * 2.546, enlem * 3.82);
			vec2 i = floor(h);
			vec2 f = abs(fract(h) - 0.5);
			float r = fract(sin(dot(i, vec2(12.99, 78.23))) * 437.5);
			vec3 ayna = mix(vec3(0.6, 0.72, 0.95), vec3(1.0, 0.65, 0.88), r);
			renk = mix(ayna, vec3(0.16, 0.2, 0.34), step(0.42, max(f.x, f.y)));
			siyah = 0.0;
			renk += vec3(0.9) * step(0.8, fract(r + TIME * 0.7)) * step(max(f.x, f.y), 0.42);
		}
	}
	vec3 kor = mix(vec3(1.0, 0.35, 0.05) * 0.55, vec3(1.0, 0.75, 0.2) * 1.4, siyah) * isi * isi * (0.85 + 0.15 * sin(TIME * 14.0));
	vec3 a = dogrusal(mix(renk, renk * vec3(1.0, 0.62, 0.25), isi * 0.8));
	vec3 nrm = normalize(NORMAL);
	float d = dot(nrm, gunes);
	float bas = smoothstep(0.0, 0.08, d) * 0.65 + smoothstep(0.6, 0.66, d) * 0.35;
	vec3 isik = a * mix(vec3(0.55, 0.6, 0.72), vec3(1.0), bas) / 3.14159;
	float yansi = step(0.96, dot(nrm, normalize(gunes + VIEW))) * 0.25;
	ALBEDO = ekrana(a * (isik * gunes_renk + ortam_renk) + yansi * gunes_renk + dogrusal(kor));
}
