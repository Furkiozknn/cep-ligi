shader_type spatial;
// Tribün: rastgele renkli seyirciler; 'coskun' artınca zıplarlar.
uniform float coskun = 0.0;
uniform float zaman = 0.0;
uniform vec3 taban : source_color = vec3(0.25, 0.27, 0.33);
varying vec3 dunya;
varying vec3 dnormal;
void vertex() {
	dunya = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dnormal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 hucre = floor(vec2(dunya.x + dunya.z, dunya.y) * vec2(2.2, 2.6));
	vec2 f = fract(vec2(dunya.x + dunya.z, dunya.y) * vec2(2.2, 2.6));
	float h = hash(hucre);
	float zip = coskun * max(sin(zaman * 9.0 + h * 6.28), 0.0) * 0.25;
	float kafa = 1.0 - smoothstep(0.18, 0.24, length(f - vec2(0.5, 0.62 + zip)));
	float govde = step(abs(f.x - 0.5), 0.24) * step(f.y, 0.45 + zip) ;
	vec3 renk = 0.55 + 0.45 * cos(6.28 * (h + vec3(0.0, 0.33, 0.67)));
	vec3 deri = mix(vec3(0.95, 0.78, 0.62), vec3(0.45, 0.3, 0.2), hash(hucre + 3.1));
	vec3 c = taban;
	if (h > 0.18) {
		c = mix(c, renk * 0.8, govde);
		c = mix(c, deri, kafa);
	}
	// basamakların üst yüzü düz beton
	c = mix(c, taban * 1.15, step(0.7, dnormal.y));
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
