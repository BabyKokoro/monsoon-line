// Paint on the floor, lit by the light that was baked for the floor under it.
shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic;
void fragment() {
	vec4 p = texture(paint, UV);
	ALBEDO = p.rgb * COLOR.rgb * 2.0;
	ALPHA = p.a * 0.85;
}
