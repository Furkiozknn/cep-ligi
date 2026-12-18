shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_opaque, unshaded;
// Kale ağı: ızgara deseni; gol olunca 'sallan' ile şişer.
uniform float sallan = 0.0;
uniform vec3 merkez = vec3(0.0);
uniform float goz = 6.0;
uniform vec4 renk : source_color = vec4(0.95, 0.95, 0.95, 0.85);
varying vec3 yerel;

void vertex() {
	yerel = VERTEX;
	vec3 dw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = length(dw - merkez);
	float etki = sallan * exp(-d * d * 0.5) * 0.35;
	VERTEX += NORMAL * etki;
}

void fragment() {
	vec2 uv = UV * vec2(goz * 2.0, goz);
	vec2 f = abs(fract(uv) - 0.5);
	vec2 w = fwidth(uv) * 1.1;
	float gx = 1.0 - smoothstep(0.0, w.x * 1.5, 0.5 - f.x);
	float gy = 1.0 - smoothstep(0.0, w.y * 1.5, 0.5 - f.y);
	float a = max(gx, gy);
	if (a < 0.1) { discard; }
	ALBEDO = renk.rgb;
	ALPHA = renk.a * a;
}
