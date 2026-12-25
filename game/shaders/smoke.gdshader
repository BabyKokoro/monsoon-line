// One large puff of a smoke grenade. It thins out right before the eye, so standing inside costs little.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D puff : filter_linear_mipmap;
varying flat vec4 look; // x turn, y strength, z shade
varying flat float away;
void vertex() {
	look = INSTANCE_CUSTOM;
	float s = length(MODEL_MATRIX[0].xyz);
	away = distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV - 0.5;
	float c = cos(look.x);
	float s = sin(look.x);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
	float a = texture(puff, q * 0.80 + 0.5).a;
	float detail = texture(puff, vec2(-q.y, q.x) * 0.85 + 0.5).a * smoothstep(0.5, 0.2, length(q - vec2(0.12, 0.08)));
	float edge = 1.0 - smoothstep(0.30, 0.5, length(p));
	a = clamp(a * 2.4 + detail * 0.4, 0.0, 1.0) * edge * smoothstep(0.35, 1.7, away);
	vec3 low = vec3(0.30, 0.28, 0.30);
	vec3 high = vec3(0.80, 0.72, 0.68);
	ALBEDO = mix(low, high, clamp(0.22 + look.z * 0.55 - p.y * 0.85 + detail * 0.30, 0.0, 1.0));
	ALPHA = a * look.y;
}
