// The weapon in the player's hands, and the hands themselves.
shader_type spatial;
render_mode unshaded, shadows_disabled;
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D colour_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_map : filter_linear_mipmap;   // shade, roughness, metal
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic;
uniform float metal = 0.0;
uniform float gloss = 0.036;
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
}
