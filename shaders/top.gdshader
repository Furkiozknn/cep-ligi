shader_type spatial;
// Top: ikosahedron köşelerinde siyah beşgenler, toon ışık.
varying vec3 yerel;
uniform float isi : hint_range(0.0, 1.0) = 0.0;  // pas zinciri: 1 = kor top
void vertex() { yerel = normalize(VERTEX); }
void fragment() {
	float p = 0.5257311;
	float q = 0.8506508;
	vec3 k[12] = vec3[](vec3(-p, q, 0), vec3(p, q, 0), vec3(-p, -q, 0), vec3(p, -q, 0),
		vec3(0, -p, q), vec3(0, p, q), vec3(0, -p, -q), vec3(0, p, -q),
		vec3(q, 0, -p), vec3(q, 0, p), vec3(-q, 0, -p), vec3(-q, 0, p));
	float en = 0.0;
	for (int i = 0; i < 12; i++) { en = max(en, dot(yerel, k[i])); }
	float siyah = smoothstep(0.935, 0.945, en);
	ALBEDO = mix(mix(vec3(0.97), vec3(1.0, 0.62, 0.25), isi * 0.8), vec3(0.08, 0.08, 0.1), siyah);
	EMISSION = mix(vec3(1.0, 0.35, 0.05) * 0.55, vec3(1.0, 0.75, 0.2) * 1.4, siyah) * isi * isi * (0.85 + 0.15 * sin(TIME * 14.0));
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float bas = smoothstep(0.0, 0.08, d) * 0.65 + smoothstep(0.6, 0.66, d) * 0.35;
	DIFFUSE_LIGHT += ALBEDO * mix(vec3(0.55, 0.6, 0.72), vec3(1.0), bas) * LIGHT_COLOR / 3.14159;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += step(0.96, dot(NORMAL, h)) * LIGHT_COLOR * 0.25;
}
