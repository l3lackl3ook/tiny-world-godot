shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 edge : source_color = vec3(0.02, 0.36, 0.34);
uniform vec3 core : source_color = vec3(0.72, 1.0, 0.90);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	ALBEDO = mix(core, edge, smoothstep(0.12, 0.62, d));
	ALPHA = smoothstep(1.0, 0.35, d) * COLOR.a * 0.9;
}
