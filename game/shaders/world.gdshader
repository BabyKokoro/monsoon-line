// Map surface: tiling colour, baked light, and a cheap wet reflection. No real-time lights.
shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/sky.gdshaderinc"
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable; // normal x, normal y, roughness
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform float shine : hint_range(0.0, 1.0) = 1.0;
uniform float light_gain = 2.4;
uniform float fill_gain = 1.0;
uniform bool floor_surface = false;
uniform vec3 lamps[9];
varying vec3 world_pos;
varying vec3 world_normal;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 base = texture(colour_map, UV).rgb;
	vec3 detail = texture(detail_map, UV).rgb;
	vec3 light = texture(light_map, UV2).rgb;
	// Open sky fills the shadows, so a character is never lost in black.
	vec3 fill = mix(vec3(0.30, 0.25, 0.23), vec3(0.40, 0.44, 0.50), world_normal.y * 0.5 + 0.5);
	light = light * light * 6.0 * light_gain + fill * fill_gain;
	vec2 bump = detail.xy * 2.0 - 1.0;
	vec3 lit = base * light * (1.0 + (bump.x * 0.5 + bump.y * 0.8) * 0.6);
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	if (shine > 0.0) {
		vec3 n = floor_surface ? normalize(vec3(bump.x, 1.6, -bump.y)) : world_normal;
		float gloss = 1.0 - detail.z;
		float fresnel = 0.03 + 0.97 * pow(1.0 - clamp(dot(-view, n), 0.0, 1.0), 5.0);
		vec3 r = reflect(view, n);
		r.y = abs(r.y);
		vec3 shone = dusk(r) * fresnel * gloss * gloss;
		if (floor_surface) {
			float sharp = mix(12.0, 420.0, gloss * gloss);
			for (int i = 0; i < 9; i++) {
				vec3 to_lamp = lamps[i] - world_pos;
				float d2 = dot(to_lamp, to_lamp);
				float s = max(dot(r, to_lamp * inversesqrt(d2)), 0.0);
				shone += vec3(1.0, 0.62, 0.26) * pow(s, sharp) * gloss * 9.0 / (4.0 + d2 * 0.12) * (0.25 + fresnel);
			}
		}
		lit += shone * shine;
	}
	float haze = 1.0 - exp(-distance(world_pos, CAMERA_POSITION_WORLD) * 0.006);
	ALBEDO = mix(lit, vec3(0.32, 0.20, 0.16), haze * 0.55);
}
