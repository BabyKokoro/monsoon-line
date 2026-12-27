// Window glass: thin, a little dirty, with the evening sky on the outside. The room behind it is real.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
#include "res://shaders/sky.gdshaderinc"
uniform sampler2D smudge : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
varying flat vec2 size;     // of this pane
varying flat vec2 middle;   // of this pane, across and up
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	size = UV;
	middle = UV2;
}
// Broken panes: a place and a radius for each hole.
uniform vec4 holes[40];
uniform int hole_count = 0;
float chance(float n) { return fract(sin(n * 91.345) * 47453.545); }
const float SPOKES = 13.0;
// Where crack number k leaves the hit, as a share of a full turn. Uneven, like real ones.
float spoke_at(float k, float seed) { return (k + 0.72 * (chance(k * 3.1 + seed) - 0.5)) / SPOKES; }
struct Break { float gone; float edge; float line; vec2 lean; };
// Long cracks run from the hit to the frame, short ones join them. Pieces near the hit are gone, the others hang a little askew.
Break broken(vec3 at) {
	Break found = Break(0.0, 0.0, 0.0, vec2(0.0));
	float closest = 1000.0;
	for (int i = 0; i < hole_count; i++) {
		vec3 d3 = at - holes[i].xyz;
		// Cracks end at the bars: a hole belongs to one pane.
		if (abs(d3.z) > 0.03 || any(greaterThan(abs(holes[i].xy - middle), size * 0.5 + 0.003))) { continue; }
		vec2 d = d3.xy;
		float r = holes[i].w;
		float far = length(d);
		if (far > r * 4.0 + 0.5) { continue; }
		float seed = floor(holes[i].x * 13.0) + floor(holes[i].y * 17.0) + floor(holes[i].z * 19.0);
		float turn = fract(atan(d.y, d.x) / 6.2831853 + 1.0);
		float k = floor(turn * SPOKES);
		float a = spoke_at(k, seed);
		if (turn < a) { k -= 1.0; a = spoke_at(k, seed); }
		else if (turn > spoke_at(k + 1.0, seed)) { k += 1.0; a = spoke_at(k, seed); }
		float b = spoke_at(k + 1.0, seed);
		float w = mod(k + SPOKES, SPOKES);
		if (w == 0.0 && k > 0.0) { a = spoke_at(0.0, seed) + 1.0; b = spoke_at(1.0, seed) + 1.0; }
		float half_turn = (b - a) * 3.14159265;
		// Distance along the middle of the wedge, so the short cracks are straight.
		float along = far * cos((turn - (a + b) * 0.5) * 6.2831853) / cos(half_turn);
		float c1 = chance(w * 7.7 + seed);
		float gone = r * (0.42 + 0.95 * c1 * c1 + (chance(w * 5.3 + seed) > 0.80 ? 1.6 : 0.0));   // now and then a long piece is missing
		float ring = 0.0;
		float line = 1000.0;
		for (int q = 0; q < 3; q++) {
			float at_ring = gone * (1.55 + 1.05 * float(q)) * (0.82 + 0.36 * chance(w * 2.3 + float(q) * 11.0 + seed));
			if (chance(w * 9.1 + float(q) * 4.0 + seed) < 0.72) { line = min(line, abs(along - at_ring)); }
			if (along > at_ring) { ring += 1.0; }
		}
		float side = min(turn - a, b - turn) * 6.2831853 * far;
		float reach = r * 1.6 + 0.55 * chance(w * 4.4 + seed);
		float thin = 0.0011 + 0.0016 * chance(w + seed);
		if (far < reach) { line = min(line, side); }
		if (along < gone) { found.gone = 1.0; }
		else {
			found.edge = max(found.edge, 1.0 - smoothstep(0.0, 0.007, along - gone));
			found.line = max(found.line, (1.0 - smoothstep(thin, thin * 2.6, line)) * step(far, max(reach, gone * 1.7)));
			if (far < closest && far < reach) {
				closest = far;
				float cell = w * 3.0 + ring * 17.0 + seed;
				found.lean = (vec2(chance(cell), chance(cell + 5.0)) - 0.5) * 0.20;
			}
		}
	}
	return found;
}
void fragment() {
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	// Every pane faces the sea or the yard; the rooms are on the other side.
	bool outside = view.z < 0.0;
	vec3 normal = vec3(0.0, 0.0, outside ? 1.0 : -1.0);
	Break b = Break(0.0, 0.0, 0.0, vec2(0.0));
	if (hole_count > 0) {
		b = broken(world_pos);
	}
	if (b.gone > 0.5) { discard; }
	// Each loose piece leans its own way, so it mirrors another part of the sky.
	vec3 lean = normalize(normal + vec3(b.lean, 0.0));
	float leaning = length(b.lean);
	// No two panes sit quite the same in their frame.
	float own = chance(floor(middle.x * 3.0) + floor(middle.y * 7.0));
	lean = normalize(lean + vec3(own - 0.5, chance(own * 9.0) - 0.5, 0.0) * 0.035);
	float mirror = 0.075 + 0.92 * pow(1.0 - clamp(dot(-view, lean), 0.0, 1.0), 4.0) + leaning * 0.9;
	vec3 r = reflect(view, lean);
	r.y = abs(r.y);
	vec3 seen = outside ? dusk(r, 1.5) : vec3(0.16, 0.10, 0.06);
	mirror *= outside ? 1.0 : 0.6;
	// Dust gathers along the frame and in the lower corners.
	vec2 at = (world_pos.xy - middle) / size;
	vec2 rim = smoothstep(vec2(0.30), vec2(0.50), abs(at));
	float dust = texture(smudge, world_pos.xy * 0.45).r;
	float dirt = 0.035 + 0.05 * dust + 0.16 * max(rim.x, rim.y) * dust + 0.10 * smoothstep(-0.1, -0.5, at.y) * dust;
	vec3 grey = outside ? vec3(0.52, 0.40, 0.33) : vec3(0.62, 0.46, 0.34);
	float a = 1.0 - (1.0 - dirt) * (1.0 - mirror);
	vec3 c = (grey * dirt * (1.0 - mirror) + seen * mirror) / max(a, 0.001);
	// The broken edge shows the thickness of the glass: pale green, brightest where the sky hits it.
	c = mix(c, vec3(0.72, 0.86, 0.80), b.edge * 0.85);
	c = mix(c, vec3(0.95, 0.94, 0.88), b.line * 0.8);
	a = max(a, max(b.edge * 0.85, b.line * 0.62));
	ALBEDO = c;
	ALPHA = clamp(a, 0.0, 1.0);
}
