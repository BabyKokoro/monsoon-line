// Bulbs and small black iron. A broken bulb is a dark stump.
shader_type spatial;
render_mode unshaded;
uniform vec4 tone : source_color = vec4(1.0);
uniform vec4 bulbs[18];     // place, and 1 when it is broken
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 c = tone.rgb;
	if (c.r > 0.5) {
		for (int i = 0; i < 18; i++) {
			vec3 d = world_pos - bulbs[i].xyz;
			if (bulbs[i].w > 0.5 && dot(d, d) < 0.06) {
				if (d.y < 0.045) { discard; }
				c = vec3(0.05, 0.045, 0.04);
			}
		}
	}
	ALBEDO = c;
}
