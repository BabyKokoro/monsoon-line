// Pieces of window glass: thin, see-through, and they catch the sky as they turn.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/sky.gdshaderinc"
varying vec3 world_pos;
varying vec3 world_normal;
varying float fade;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	fade = COLOR.a;
}
void fragment() {
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 n = dot(view, world_normal) > 0.0 ? -world_normal : world_normal;
	float fresnel = 0.10 + 0.90 * pow(1.0 - clamp(dot(-view, n), 0.0, 1.0), 3.0);
	vec3 r = reflect(view, n);
	float glint = pow(max(0.0, dot(r, normalize(vec3(0.55, 0.42, 0.72)))), 24.0);
	r.y = abs(r.y);
	// UV holds the distance to the nearest edge: broken edges look bright green.
	float edge = 1.0 - smoothstep(0.03, 0.13, min(UV.x, min(UV.y, 1.0 - UV.x - UV.y)));
	ALBEDO = mix(vec3(0.34, 0.42, 0.40), dusk(r, 1.0) * 1.5, fresnel) + vec3(1.0, 0.86, 0.66) * glint * 2.0 + vec3(0.40, 0.52, 0.48) * edge * 0.6;
	ALPHA = clamp(0.26 + fresnel * 0.6 + glint + edge * 0.4, 0.0, 0.95) * fade;
}
