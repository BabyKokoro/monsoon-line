shader_type spatial;
render_mode unshaded;
#include "res://shaders/sky.gdshaderinc"
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world_pos.xz;
	float near = exp(-distance(world_pos, CAMERA_POSITION_WORLD) * 0.02);
	vec2 wave = vec2(sin(p.x * 0.9 + TIME * 0.8) + sin(p.x * 0.37 + p.y * 1.3 - TIME * 0.6), cos(p.y * 1.1 + TIME * 0.7) + sin(p.x * 1.4 - p.y * 0.5 + TIME)) * 0.045 * near;
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	vec3 n = normalize(vec3(wave.x, 1.0, wave.y));
	vec3 r = reflect(view, n);
	r.y = abs(r.y);
	float f = 0.04 + 0.96 * pow(1.0 - clamp(dot(-view, n), 0.0, 1.0), 4.0);
	ALBEDO = mix(vec3(0.008, 0.035, 0.035), dusk(r), f);
}
