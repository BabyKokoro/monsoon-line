// Dusk sea: four moving layers of one wave map, a real reflection of the sky, sun glitter, and foam by the pier.
shader_type spatial;
render_mode unshaded;
#include "res://shaders/sky.gdshaderinc"
uniform sampler2D waves : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 sun = vec3(0.6147, 0.0558, 0.7868);
varying vec3 world_pos;
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = world_pos.xz;
	float far = distance(world_pos, CAMERA_POSITION_WORLD);
	vec2 wind = vec2(0.8, 0.6);
	vec3 a = texture(waves, p / 37.0 + wind * TIME * 0.010).rgb;
	vec3 b = texture(waves, vec2(p.y, -p.x) / 17.0 - wind.yx * TIME * 0.017).rgb;
	vec3 c = texture(waves, p / 6.3 + vec2(-0.6, 0.8) * TIME * 0.034).rgb;
	vec3 d = texture(waves, p / 2.1 + wind * TIME * 0.062).rgb;
	vec2 slope = (a.xy - 0.5) * 0.62 + (b.xy - 0.5) * 0.50 + (c.xy - 0.5) * 0.42 * exp(-far * 0.018) + (d.xy - 0.5) * 0.30 * exp(-far * 0.07);
	slope *= mix(1.0, 0.34, smoothstep(20.0, 240.0, far));
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	// Looking steeply down, small ripples only shimmer; keep the long waves.
	float down = smoothstep(0.12, 0.55, -view.y);
	slope = mix(slope, (a.xy - 0.5) * 0.50 + (b.xy - 0.5) * 0.36 + (c.xy - 0.5) * 0.16, down);
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 r = reflect(view, n);
	r.y = abs(r.y) + 0.012;
	r = normalize(r);
	float facing = clamp(dot(-view, n), 0.0, 1.0);
	float f = 0.02 + 0.98 * pow(1.0 - facing, 5.0);
	// Light that comes back out of the water: greener on the slopes that face the evening sun.
	vec3 deep = mix(vec3(0.010, 0.040, 0.050), vec3(0.040, 0.118, 0.112), clamp(slope.x * 1.9 + slope.y * 1.5 + 0.42, 0.0, 1.0));
	vec3 colour = mix(deep, dusk(r, 1.5 + far * 0.008 + down * 3.0), f);
	float glint = pow(max(dot(r, normalize(sun)), 0.0), 520.0) * 9.0 + pow(max(dot(r, normalize(sun)), 0.0), 60.0) * 0.35;
	colour += vec3(1.0, 0.62, 0.28) * glint;
	float shore = exp(-max(p.y - 22.4, 0.0) * 0.55) * step(22.0, p.y) + exp(-max(abs(p.x) - 30.6, 0.0) * 0.55) * step(30.4, abs(p.x));
	float foam = (1.0 - 0.55 * down * (1.0 - shore)) * smoothstep(0.50, 0.95, a.b * 0.5 + c.b * 0.55 + shore * 0.55 * (0.7 + 0.3 * sin(TIME * 0.9 + p.x * 0.4)));
	colour = mix(colour, vec3(0.50, 0.42, 0.38), foam * mix(0.30, 0.02, smoothstep(6.0, 90.0, far)));
	vec3 flat_view = normalize(vec3(view.x, 0.012, view.z));
	ALBEDO = mix(colour, dusk(flat_view, 2.0), smoothstep(110.0, 420.0, far) * 0.9);
}
