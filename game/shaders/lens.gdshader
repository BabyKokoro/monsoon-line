// The rear lens of a scope, seen from outside: a bright round picture of what lies ahead, floating in a dark tube, under coated glass.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/sky.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
varying flat vec2 ahead;      // where the scope points on the screen
varying flat vec3 look_from;  // the eye, seen from the lens
varying flat mat3 to_world;
void vertex() {
	mat4 all = PROJECTION_MATRIX * MODELVIEW_MATRIX;
	vec4 far = all * vec4(0.0, 0.0, -400.0, 1.0);
	ahead = far.w > 0.0 ? far.xy / far.w * 0.5 + 0.5 : vec2(0.5);   // y counts downwards on the screen texture
	look_from = normalize((inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	to_world = mat3(MODEL_MATRIX);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float r = length(p);
	if (r > 1.0) discard;
	// The bright disc slides away when the eye is not straight behind the lens.
	vec2 off = look_from.xy / max(look_from.z, 0.2);
	vec2 q = p + off * 0.62;
	float disc = 1.0 - smoothstep(0.66, 0.80, length(q));
	float aspect = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec3 seen = texture(screen, clamp(ahead + vec2(q.x, -q.y) * vec2(0.075 / aspect, 0.075), 0.002, 0.998)).rgb;
	float wire = min(abs(q.x), abs(q.y));
	seen = mix(seen, vec3(0.01), (1.0 - smoothstep(0.012, 0.030, wire)) * 0.85);
	vec3 c = mix(vec3(0.006, 0.009, 0.012), seen * 0.92, disc);
	// Coated glass: a cool sheen and the evening sky, stronger towards the rim.
	vec3 n = normalize(vec3(p * 0.55, 1.0));
	vec3 back = normalize(to_world * reflect(-look_from, n));
	float rim = 0.05 + 0.40 * pow(1.0 - clamp(dot(look_from, n), 0.0, 1.0), 2.5);
	c += dusk(back, 3.0) * vec3(0.55, 0.85, 1.0) * rim;
	c += vec3(0.05, 0.10, 0.13) * smoothstep(0.55, 1.0, r) * 0.5;
	ALBEDO = c * (1.0 - smoothstep(0.90, 1.0, r) * 0.8);
}
