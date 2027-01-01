shader_type canvas_item;

uniform sampler2D plan : filter_linear, repeat_disable;
uniform vec2 centre = vec2(0.5);
uniform vec2 span = vec2(0.2, 0.5);
uniform float disc = 1.0;
uniform vec3 floor_tone : source_color = vec3(0.90, 0.80, 0.62);
uniform vec3 under_tone : source_color = vec3(0.66, 0.50, 0.35);
uniform vec3 wall_tone : source_color = vec3(0.25, 0.15, 0.09);
uniform vec3 water_tone : source_color = vec3(0.22, 0.52, 0.52);
uniform vec3 far_tone : source_color = vec3(0.13, 0.08, 0.05);

void fragment() {
	vec2 p = UV - 0.5;
	vec2 at = centre + p * span;
	vec4 k = texture(plan, at);
	float soft = fwidth(at.x) * 380.0 * 0.6 + 0.02;
	vec3 tone = mix(floor_tone, under_tone, smoothstep(0.5 - soft, 0.5 + soft, k.g));
	tone = mix(tone, water_tone, smoothstep(0.5 - soft, 0.5 + soft, k.b));
	tone = mix(tone, wall_tone, smoothstep(0.5 - soft, 0.5 + soft, k.r));
	vec2 within = step(vec2(0.0), at) * step(at, vec2(1.0));
	float inside = within.x * within.y;
	vec3 unseen = mix(far_tone, floor_tone, 0.13 * smoothstep(0.1, 0.3, k.a) * inside);
	tone = mix(unseen, tone, smoothstep(0.45, 0.85, k.a) * inside);
	float rim = length(p) * 2.0;
	float cut = fwidth(rim) * 1.2;
	COLOR = vec4(tone, mix(1.0, 1.0 - smoothstep(1.0 - cut, 1.0, rim), disc) * 0.94 * COLOR.a);
}
