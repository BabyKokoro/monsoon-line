// Dust, mist, chips, sparks and droplets, always facing the camera.
shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D puff : filter_linear_mipmap;
varying flat vec4 look;
varying flat vec4 tint;
void vertex() {
	look = INSTANCE_CUSTOM;
	tint = COLOR;
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	float a;
	if (look.x < 0.5) {
		vec2 p = UV - 0.5;
		float c = cos(look.y);
		float s = sin(look.y);
		a = texture(puff, mat2(vec2(c, s), vec2(-s, c)) * p * 0.72 + 0.5).a;
	} else {
		a = 1.0 - smoothstep(0.32, 0.5, length(UV - 0.5));
	}
	ALBEDO = tint.rgb;
	ALPHA = a * tint.a;
}
