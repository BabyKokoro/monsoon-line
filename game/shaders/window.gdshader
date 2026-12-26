// Lit windows: warm rooms behind old glass, with the evening sky on the surface.
shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/sky.gdshaderinc"
uniform sampler2D smudge : filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
// Broken panes: a place and a radius for each hole.
uniform vec4 holes[24];
uniform int hole_count = 0;
float chance(float n) { return fract(sin(n * 91.345) * 47453.545); }
const float SPOKES = 13.0;
// Where crack number k leaves the hit, as a share of a full turn. Uneven, like real ones.
float spoke_at(float k, float seed) { return (k + 0.72 * (chance(k * 3.1 + seed) - 0.5)) / SPOKES; }
struct Break { float gone; float edge; float line; vec2 lean; };
// Long cracks run from the hit to the frame, short ones join them. Pieces near the hit are gone, the others hang a little askew.
Break broken(vec3 at, vec3 way) {
	Break found = Break(0.0, 0.0, 0.0, vec2(0.0));
	float closest = 1000.0;
	for (int i = 0; i < hole_count; i++) {
		vec3 d3 = at - holes[i].xyz;
		vec2 d = abs(way.x) > 0.5 ? d3.zy : d3.xy;
		float r = holes[i].w;
		float far = length(d);
		if (far > r * 4.0 + 0.5 || abs(dot(d3, way)) > 0.03) { continue; }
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
	// The model has soft normals; a pane is flat.
	vec3 flat_normal = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	flat_normal = dot(view, flat_normal) > 0.0 ? -flat_normal : flat_normal;
	Break b = Break(0.0, 0.0, 0.0, vec2(0.0));
	if (hole_count > 0) {
		b = broken(world_pos, flat_normal);
	}
	// Each loose piece leans its own way, so it mirrors another part of the sky and shifts what is behind it.
	vec3 lean_normal = normalize(flat_normal + (abs(flat_normal.x) > 0.5 ? vec3(0.0, b.lean.y, b.lean.x) : vec3(b.lean.x, b.lean.y, 0.0)));
	float leaning = length(b.lean);
	// Look a little way into the room, so the light moves behind the glass.
	vec3 inside = world_pos + (view - (lean_normal - flat_normal) * 1.6) * 0.9 / max(0.25, abs(dot(view, flat_normal)));
	vec2 room = abs(flat_normal.x) > 0.5 ? inside.zy : inside.xy;
	float lamp = 0.5 + 0.5 * sin(room.x * 1.9 + floor(room.x * 0.21) * 2.4);
	float height = smoothstep(1.6, 4.6, room.y);
	vec3 warm = mix(vec3(0.42, 0.16, 0.05), vec3(1.05, 0.66, 0.30), lamp * 0.65 + height * 0.35);
	float dirt = texture(smudge, (abs(flat_normal.x) > 0.5 ? world_pos.zy : world_pos.xy) * 0.45).r;
	warm *= 0.55 + dirt * 0.75;
	float fresnel = 0.05 + 0.95 * pow(1.0 - clamp(dot(-view, lean_normal), 0.0, 1.0), 5.0) + leaning * 0.9;
	vec3 r = reflect(view, lean_normal);
	r.y = abs(r.y);
	vec3 c = warm * (1.0 - fresnel) + dusk(r, 1.0) * fresnel;
	if (b.gone > 0.5) {
		// No glass here: the room itself, deeper and darker, without dirt or reflection.
		vec3 deep = world_pos + view * 2.6 / max(0.25, abs(dot(view, flat_normal)));
		vec2 q = abs(flat_normal.x) > 0.5 ? deep.zy : deep.xy;
		float beam = smoothstep(0.30, 0.50, abs(fract(q.x * 0.55) - 0.5));
		c = mix(vec3(0.10, 0.044, 0.017), vec3(0.30, 0.14, 0.055), smoothstep(0.8, 4.2, q.y)) * mix(0.55, 1.0, beam);
	}
	// The broken edge shows the thickness of the glass: pale green, brightest where the sky hits it.
	c = mix(c, vec3(0.72, 0.86, 0.80), b.edge * 0.75);
	c = mix(c, vec3(0.95, 0.94, 0.88), b.line * 0.55);
	ALBEDO = c;
}
