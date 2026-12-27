#include "res://shaders/daylight.gdshaderinc"
// Cloth, skin and helmets of a character, with the wounds of this one person.
// A wound is a short line in the resting pose, so it stays on its spot while the body moves.
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_map : filter_linear_mipmap_anisotropic;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform float skinned = 1.0;
uniform int count = 0;
uniform vec4 from_radius[16];   // start of the line, and its radius
uniform vec4 to_kind[16];       // end of the line; 0 bullet, 1 cut, 2 scratch on steel
varying vec3 rest;
varying flat vec3 to_sun;
varying flat vec3 up;
void vertex() {
	rest = mix(VERTEX, CUSTOM0.xyz, skinned);
	to_sun = (VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz;
	up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}
float grain(vec3 p) {
	return sin(p.x * 151.0 + sin(p.y * 97.0) * 2.1) * sin(p.y * 173.0 + sin(p.z * 89.0) * 2.3) * sin(p.z * 139.0 + sin(p.x * 113.0) * 1.9);
}
void fragment() {
	vec3 c = texture(colour_map, UV).rgb;
	vec3 s = texture(surface_map, UV).rgb;
	float rough = s.g;
	if (count > 0) {
		float g = grain(rest);
		for (int i = 0; i < count; i++) {
			vec3 a = from_radius[i].xyz;
			vec3 b = to_kind[i].xyz - a;
			float r = from_radius[i].w;
			float along = clamp(dot(rest - a, b) / max(dot(b, b), 1e-6), 0.0, 1.0);
			vec3 off = rest - a - b * along;
			float d = length(off);
			if (d > r * 6.0) continue;
			if (to_kind[i].w > 1.5) {
				// Bare steel with a dark lip.
				float w = r * (1.0 + 0.35 * g);
				c = mix(c, vec3(0.05), (1.0 - smoothstep(w, w * 1.9, d)) * 0.6);
				float bright = 1.0 - smoothstep(w * 0.55, w, d);
				c = mix(c, vec3(0.66, 0.67, 0.68), bright);
				rough = mix(rough, 0.32, bright);
			} else {
				// Blood soaks outwards and runs down; the torn middle is almost black.
				vec3 low = off;
				low.y *= off.y < 0.0 ? 0.42 : 1.25;
				float soak = 1.0 - smoothstep(r * 0.9, r * 2.6, length(low) * (1.0 + 0.30 * g));
				c = mix(c, c * vec3(0.55, 0.05, 0.045) + vec3(0.035, 0.0, 0.0), soak * 0.93);
				rough = mix(rough, 0.36, soak);
				float hole = 1.0 - smoothstep(r * 0.30, r * 0.52, d * (1.0 + 0.35 * g));
				c = mix(c, vec3(0.022, 0.002, 0.002), hole);
			}
		}
	}
#ifdef LINED
	if (!FRONT_FACING) {
		// The inside of a helmet: black webbing with foam pads, darker towards the crown.
		vec2 g = vec2(atan(rest.x, rest.z) * 1.6, rest.y * 26.0);
		vec2 q = abs(fract(g) - 0.5);
		float pad = 1.0 - smoothstep(0.34, 0.42, max(q.x, q.y));
		c = mix(vec3(0.055, 0.056, 0.048), vec3(0.20, 0.195, 0.155), pad) * (0.85 + 0.15 * grain(rest));
		rough = 0.95;
		s.r = 0.9;
	}
#endif
	vec2 b = texture(normal_map, UV).xy * 2.0 - 1.0;
	vec3 n = normalize(TANGENT * b.x + BINORMAL * b.y + NORMAL * sqrt(max(1.0 - dot(b, b), 0.0)));
	if (!FRONT_FACING) {   // the inside of a sleeve, a collar or a hem
		n = -n;
		s.r *= 0.35;
	}
	ALBEDO = daylight(n, VIEW, to_sun, up, c, rough, s.b, 0.035, s.r);
}
