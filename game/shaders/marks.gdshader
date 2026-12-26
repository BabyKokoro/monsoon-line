// Bullet holes, cracks and splatter. One draw call: each instance names its cell in the atlas.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;
#include "res://shaders/sky.gdshaderinc"
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : source_color, filter_linear_mipmap_anisotropic;   // cells 16 to 23, 4 x 2
varying flat vec4 pick;   // cell, strength, wet
varying flat vec3 tint;
varying vec3 world_pos;
varying vec3 world_normal;
void vertex() {
	pick = INSTANCE_CUSTOM;
	tint = COLOR.rgb;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec2 cell = vec2(mod(pick.x, 4.0), floor(pick.x / 4.0));
	vec2 at = clamp(UV, 0.01, 0.99);
	vec4 c = pick.x < 15.5 ? texture(atlas, (cell + at) * 0.25) : texture(scratches, (cell - vec2(0.0, 4.0) + at) * vec2(0.25, 0.5));
	vec3 seen = c.rgb * tint;
	if (pick.z > 0.0) {
		// Wet: thick places are dark and mirror the sky.
		float thick = (1.0 - smoothstep(0.02, 0.30, c.r)) * smoothstep(0.55, 0.95, c.a);
		vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
		vec3 n = normalize(world_normal + vec3(sin(world_pos.x * 31.0 + world_pos.z * 17.0), 0.0, cos(world_pos.z * 29.0 - world_pos.x * 13.0)) * 0.035);
		float fresnel = 0.035 + 0.965 * pow(1.0 - clamp(dot(-view, n), 0.0, 1.0), 5.0);
		vec3 r = reflect(view, n);
		r.y = abs(r.y);
		seen += dusk(r, 3.0) * fresnel * (0.15 + 0.85 * thick) * pick.z * min(tint, vec3(1.0));
	}
	ALBEDO = seen;
	ALPHA = c.a * pick.y;
}
