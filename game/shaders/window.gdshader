// Lit windows: warm rooms behind old glass, with the evening sky on the surface.
shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/sky.gdshaderinc"
uniform sampler2D smudge : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
varying vec3 world_normal;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	// Look a little way into the room, so the light moves behind the glass.
	vec3 inside = world_pos + view * 0.9 / max(0.25, abs(dot(view, world_normal)));
	vec2 room = abs(world_normal.x) > 0.5 ? inside.zy : inside.xy;
	float lamp = 0.5 + 0.5 * sin(room.x * 1.9 + floor(room.x * 0.21) * 2.4);
	float height = smoothstep(1.6, 4.6, room.y);
	vec3 warm = mix(vec3(0.42, 0.16, 0.05), vec3(1.05, 0.66, 0.30), lamp * 0.65 + height * 0.35);
	float dirt = texture(smudge, (abs(world_normal.x) > 0.5 ? world_pos.zy : world_pos.xy) * 0.45).r;
	warm *= 0.55 + dirt * 0.75;
	float fresnel = 0.05 + 0.95 * pow(1.0 - clamp(dot(-view, world_normal), 0.0, 1.0), 5.0);
	vec3 r = reflect(view, world_normal);
	r.y = abs(r.y);
	ALBEDO = warm * (1.0 - fresnel) + dusk(r, 1.0) * fresnel;
}
