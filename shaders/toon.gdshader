shader_type spatial;
// Basamaklı (toon) ışık + kenar parlaması. Oyuncular, top, direkler.
uniform vec4 renk : source_color = vec4(1.0);
uniform vec4 golge_renk : source_color = vec4(0.55, 0.6, 0.75, 1.0);
uniform float kenar = 0.35;
uniform float parlama = 0.0;   // seçili oyuncu vurgusu

void fragment() {
	ALBEDO = renk.rgb;
	EMISSION = renk.rgb * parlama * 0.35;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float bas = smoothstep(0.0, 0.05, d) * 0.65 + smoothstep(0.55, 0.6, d) * 0.35;
	vec3 isik = mix(golge_renk.rgb, vec3(1.0), bas);
	DIFFUSE_LIGHT += ALBEDO * isik * LIGHT_COLOR * ATTENUATION / 3.14159;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += vec3(rim * kenar) * LIGHT_COLOR * 0.12 * step(0.0, d + 0.3);
}
