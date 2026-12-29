// Burning gas at the muzzle. Thin and gone at once: most of what one sees is its light. It covers a little of what is behind it, so over a blue door it stays warm.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D heat_map : filter_linear, repeat_disable;
uniform vec2 cell = vec2(0.0);   // which picture: four across, from behind (0) or from the side (1)
uniform float life = 1.0;        // 1 at the shot, 0 when it is gone
void fragment() {
	// From behind, the picture fills the middle and the rest is left for the glow.
	vec2 at = cell.y < 0.5 ? (UV - 0.5) * 1.55 + 0.5 : UV;
	float heat = texture(heat_map, (cell + clamp(at, 0.01, 0.99)) * vec2(0.25, 0.5)).r;
	// It cools from the outside in: the thin rays go first, then the middle turns from pale yellow to orange.
	heat = max(heat - (1.0 - life) * 0.30, 0.0);
	vec3 fire = mix(vec3(1.0, 0.42, 0.12), vec3(1.0, 0.72, 0.36), smoothstep(0.05, 0.40, heat));
	fire = mix(fire, vec3(1.0, 0.95, 0.82), smoothstep(0.38, 0.75, heat));
	float body = smoothstep(0.0, 0.75, heat);
	// The air around it glows. Only light, nothing to cover.
	float r = length(UV - 0.5) * 2.0;
	float glow = cell.y < 0.5 ? life * (0.36 * exp(-r * r * 14.0) + 0.17 * exp(-r * r * 3.6)) * (1.0 - smoothstep(0.7, 1.0, r)) : 0.0;
	ALBEDO = fire * body * 0.85 + vec3(1.0, 0.60, 0.28) * glow;
	ALPHA = body * 0.45;   // thin gas: what is behind it still shows
}
