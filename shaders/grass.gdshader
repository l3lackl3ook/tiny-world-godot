shader_type spatial;
render_mode cull_disabled, diffuse_burley;

global uniform vec3 ant;
uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 thin : source_color = vec3(0.24, 0.35, 0.08);

void vertex() {
	vec3 here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 root = MODEL_MATRIX[3].xyz;
	float high = clamp((here.y - root.y) / 1.4, 0.0, 1.0);
	vec2 away = here.xz - ant.xz;
	float gap = length(away);
	float push = (1.0 - smoothstep(0.35, 1.7, gap)) * high * step(abs(ant.y - root.y), 3.0);
	here.xz += (gap > 0.01 ? away / gap : vec2(1.0, 0.0)) * push * 1.1;
	here.y -= push * 0.35 * (here.y - root.y);
	here.xz += vec2(sin(TIME * 1.1 + root.x * 0.4), cos(TIME * 0.9 + root.z * 0.5)) * high * high * 0.10;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(here, 1.0)).xyz;
}

void fragment() {
	vec3 tint = texture(picture, UV).rgb * COLOR.rgb;
	ALBEDO = tint;
	ROUGHNESS = 0.6;
	SPECULAR = 0.35;
	BACKLIGHT = thin * 0.8;
}
