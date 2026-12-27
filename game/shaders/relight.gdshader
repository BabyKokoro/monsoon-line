// The baked light of the map without some of its lamps. All pictures hold the root of the light, so that dark places stay smooth.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D all : filter_nearest;
uniform sampler2D rest : filter_linear;    // without any lamp
uniform sampler2D part0 : filter_linear;
uniform sampler2D part1 : filter_linear;
uniform sampler2D part2 : filter_linear;
uniform sampler2D part3 : filter_linear;
uniform sampler2D part4 : filter_linear;
uniform sampler2D part5 : filter_linear;
uniform float off[18];
uniform vec3 tint[18];
void fragment() {
	vec3 light = texture(all, UV).rgb;
	light *= light;
	vec3 p[6] = { texture(part0, UV).rgb, texture(part1, UV).rgb, texture(part2, UV).rgb, texture(part3, UV).rgb, texture(part4, UV).rgb, texture(part5, UV).rgb };
	vec3 left = texture(rest, UV).rgb;
	left *= left;
	float gone = 0.0;
	for (int i = 0; i < 18; i++) {
		float v = p[i / 3][i % 3];
		gone += off[i] * v * v;
		left += (1.0 - off[i]) * v * v * tint[i];
	}
	// Only where a broken lamp used to shine. Right under a lamp the picture is too bright to subtract from.
	COLOR = vec4(sqrt(mix(light, min(light, left), smoothstep(0.0002, 0.004, gone))), 1.0);
}
