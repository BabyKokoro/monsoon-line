// The weapon in the player's hands, and the hands themselves.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D surface_map : filter_linear_mipmap;   // shade, roughness, metal
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform float metal = 0.0;
uniform float gloss = 0.036;
uniform vec4 flash = vec4(0.0);   // the fire at the muzzle, seen from the camera, and its strength
varying flat vec3 to_sun;
varying flat vec3 up;
void vertex() {
	to_sun = (VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz;
	up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}
void fragment() {
	vec3 s = texture(surface_map, UV).rgb;
	vec2 b = texture(normal_map, UV).xy * 2.0 - 1.0;
	vec3 n = normalize(TANGENT * b.x + BINORMAL * b.y + NORMAL * sqrt(max(1.0 - dot(b, b), 0.0)));
	ALBEDO = daylight(n, VIEW, to_sun, up, texture(colour_map, UV).rgb, s.g, s.b * metal, gloss, s.r);
	if (flash.w > 0.0) {
		// Its light runs back over the weapon and the hands.
		vec3 to = flash.xyz - VERTEX;
		float far = length(to);
		float facing = max(dot(n, to / max(far, 0.001)) * 0.75 + 0.25, 0.0);
		ALBEDO += (texture(colour_map, UV).rgb * 0.9 + 0.05) * vec3(1.0, 0.56, 0.24) * flash.w * facing * s.r / (1.0 + far * far * 26.0);
	}
}
