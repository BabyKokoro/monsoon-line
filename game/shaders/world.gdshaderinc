// Map surface: tiling colour, fine grain up close, baked light, and wet reflections of the painted sky.
// Three shaders use it, so no pixel pays for what its surface does not do: world_dry, world_metal and world_floor.
#ifdef MIRRORS
#include "res://shaders/sky.gdshaderinc"
#endif
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_map : filter_linear_mipmap, repeat_enable; // normal x, normal y, roughness
uniform sampler2D grain_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float grain_mean = 0.2;
uniform float grain_scale = 4.7;
uniform float grain_amount = 0.4;
uniform sampler2D light_map : filter_linear, repeat_disable;
uniform float shine : hint_range(0.0, 1.0) = 1.0;
uniform float light_gain = 2.4;
uniform float fill_gain = 1.0;
uniform vec3 lamps[9];
uniform vec4 flash = vec4(0.0); // place and strength of the last muzzle flash
varying vec3 world_pos;
varying vec3 world_normal;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	float away = distance(world_pos, CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(3.0, 22.0, away);
	vec3 base = texture(colour_map, UV).rgb;
	vec3 detail = texture(detail_map, UV).rgb;
	if (near > 0.01) {
		vec2 g = UV * grain_scale;
		float fine = dot(texture(grain_map, g).rgb, vec3(0.3333)) / max(grain_mean, 0.01);
		base *= mix(1.0, clamp(fine, 0.45, 1.7), grain_amount * near);
	}
	// Open sky fills the shadows, so a character is never lost in black.
	vec3 fill = mix(vec3(0.30, 0.25, 0.23), vec3(0.38, 0.42, 0.50), world_normal.y * 0.5 + 0.5);
	vec3 light = texture(light_map, UV2).rgb;
	light = light * light * 6.0 * light_gain;
	float level = dot(light, vec3(0.3, 0.5, 0.2));
	// Bright spots under lamps keep their texture, dark rooms stay readable.
	light /= 1.0 + max(level - 0.9, 0.0) * 0.42;
	light += fill * fill_gain * mix(1.8, 1.0, smoothstep(0.0, 0.9, level));
	vec2 bump = detail.xy * 2.0 - 1.0;
	float relief = 1.0 + (bump.x * 0.55 + bump.y * 0.85) * mix(0.55, 1.15, near);
	if (flash.w > 0.0) {
		vec3 to_flash = flash.xyz - world_pos;
		light += vec3(1.0, 0.72, 0.40) * flash.w * max(dot(world_normal, normalize(to_flash)), 0.0) / (1.0 + dot(to_flash, to_flash) * 0.55);
	}
	vec3 lit = base * light * relief;
#ifdef MIRRORS
	if (shine > 0.0) {
		vec3 view = (world_pos - CAMERA_POSITION_WORLD) / max(away, 0.001);
#ifdef FLOOR
		vec3 n = normalize(vec3(bump.x, 1.7, -bump.y));
#else
		vec3 n = world_normal;
#endif
		float gloss = 1.0 - detail.z;
		float graze = 1.0 - clamp(dot(-view, n), 0.0, 1.0);
		float fresnel = 0.03 + 0.97 * graze * graze * graze * graze * graze;
		vec3 r = reflect(view, n);
		r.y = abs(r.y);
		vec3 shone = dusk(r, detail.z * 7.0) * fresnel * gloss * gloss;
#ifdef FLOOR
		{
			float sharp = mix(12.0, 420.0, gloss * gloss);
			for (int i = 0; i < 9; i++) {
				vec3 to_lamp = lamps[i] - world_pos;
				float d2 = dot(to_lamp, to_lamp);
				float s = max(dot(r, to_lamp * inversesqrt(d2)), 0.0);
				// Away from the mirror direction there is nothing to add, and the power is the costly part.
				if (s > 0.72) {
					shone += vec3(1.0, 0.62, 0.26) * pow(s, sharp) * gloss * 9.0 / (4.0 + d2 * 0.12) * (0.25 + fresnel);
				}
			}
		}
#else
		shone *= 0.55;
#endif
		lit += shone * shine;
	}
#endif
	float haze = 1.0 - exp(-away * 0.0055);
	ALBEDO = mix(lit, vec3(0.34, 0.22, 0.19), haze * 0.5);
}
