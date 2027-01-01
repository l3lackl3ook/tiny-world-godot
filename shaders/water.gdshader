shader_type spatial;
render_mode depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear_mipmap;

varying vec2 place;

float swell(vec2 p) {
	return sin(p.x * 1.7 + TIME * 0.9) * sin(p.y * 1.3 - TIME * 0.7) + 0.5 * sin(p.x * 3.9 - p.y * 2.7 + TIME * 1.6);
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float deep = COLOR.r;
	vec2 e = vec2(0.08, 0.0);
	vec2 slope = vec2(swell(place + e.xy) - swell(place - e.xy), swell(place + e.yx) - swell(place - e.yx));
	vec3 tilt = normalize(NORMAL + (VIEW_MATRIX * vec4(slope.x, 0.0, slope.y, 0.0)).xyz * 0.045 * deep);
	NORMAL = tilt;
	vec3 below = textureLod(behind, SCREEN_UV + tilt.xy * 0.012 * deep, deep * 0.8).rgb;
	ALBEDO = vec3(0.0);
	EMISSION = below * mix(vec3(1.0), vec3(0.72, 0.76, 0.72), deep);
	ROUGHNESS = 0.03;
	SPECULAR = 0.6;
	METALLIC = 0.0;
	ALPHA = smoothstep(0.0, 0.35, deep);
}
