// Bullet holes, cracks and splatter. One draw call: each instance names its cell in the atlas.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
varying flat vec4 pick;
varying flat vec3 tint;
void vertex() { pick = INSTANCE_CUSTOM; tint = COLOR.rgb; }
void fragment() {
	vec2 cell = vec2(mod(pick.x, 4.0), floor(pick.x / 4.0));
	vec4 c = texture(atlas, (cell + clamp(UV, 0.01, 0.99)) * 0.25);
	ALBEDO = c.rgb * tint;
	ALPHA = c.a * pick.y;
}
