// Whoever has just come back and cannot be hurt yet: the same person or weapon, but see-through, and it blinks.
shader_type spatial;
render_mode unshaded, shadows_disabled, blend_mix, depth_draw_always;
uniform sampler2D colour_map : source_color, filter_linear_mipmap;
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float beat = smoothstep(-0.35, 0.35, sin(TIME * 31.4));   // five times a second
	ALBEDO = texture(colour_map, UV).rgb * (0.55 + 0.45 * NORMAL.y) + vec3(0.55, 0.85, 1.0) * (0.10 + 0.55 * edge);
	ALPHA = mix(0.16, 0.62, beat) + 0.25 * edge;
}
