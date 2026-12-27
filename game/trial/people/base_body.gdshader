// The body in a T-shirt and shorts. UV2.y is 1 on bare skin, which takes the tone of the character.
shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://shaders/daylight.gdshaderinc"
uniform sampler2D colour_map : source_color, filter_linear_mipmap;
uniform sampler2D surface_map : filter_linear_mipmap;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap;
uniform vec3 tone : source_color = vec3(0.75, 0.54, 0.42);
varying flat vec3 to_sun;
varying flat vec3 up;
void vertex() {
	to_sun = (VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz;
	up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}
void fragment() {
	vec3 c = texture(colour_map, UV).rgb;
	vec3 s = texture(surface_map, UV).rgb;
	c = mix(c, c * tone * 1.2, step(0.5, UV2.y));
	vec2 b = texture(normal_map, UV).xy * 2.0 - 1.0;
	vec3 n = normalize(TANGENT * b.x + BINORMAL * b.y + NORMAL * sqrt(max(1.0 - dot(b, b), 0.0)));
	n = FRONT_FACING ? n : -n;
	ALBEDO = daylight(n, VIEW, to_sun, up, c, s.g, 0.0, 0.035, s.r * (FRONT_FACING ? 1.0 : 0.4));
}
