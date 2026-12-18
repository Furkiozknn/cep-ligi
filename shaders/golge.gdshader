shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
// Yumuşak daire gölge (topun yüksekliğini okumayı kolaylaştırır).
uniform float koyu = 0.45;
void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = koyu * (1.0 - smoothstep(0.35, 1.0, d));
}
