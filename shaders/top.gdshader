shader_type spatial;
// Top: hazır modelin dokusu (Loafbrr, CC0), toon ışık.
uniform sampler2D doku : source_color, filter_linear_mipmap;
uniform float isi : hint_range(0.0, 1.0) = 0.0;  // pas zinciri: 1 = kor top
void fragment() {
	vec3 renk = texture(doku, UV).rgb;
	float siyah = 1.0 - smoothstep(0.15, 0.4, max(renk.r, max(renk.g, renk.b)));
	ALBEDO = mix(renk, renk * vec3(1.0, 0.62, 0.25), isi * 0.8);
	EMISSION = mix(vec3(1.0, 0.35, 0.05) * 0.55, vec3(1.0, 0.75, 0.2) * 1.4, siyah) * isi * isi * (0.85 + 0.15 * sin(TIME * 14.0));
}
void light() {
	float d = dot(NORMAL, LIGHT);
	float bas = smoothstep(0.0, 0.08, d) * 0.65 + smoothstep(0.6, 0.66, d) * 0.35;
	DIFFUSE_LIGHT += ALBEDO * mix(vec3(0.55, 0.6, 0.72), vec3(1.0), bas) * LIGHT_COLOR / 3.14159;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += step(0.96, dot(NORMAL, h)) * LIGHT_COLOR * 0.25;
}
