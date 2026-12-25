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
// x: how far inside a hole (above 0), y: the bright broken edge, z: cracks around it
vec3 broken(vec3 at, vec3 way) {
	vec3 found = vec3(-1.0, 0.0, 0.0);
	for (int i = 0; i < hole_count; i++) {
		vec3 d3 = at - holes[i].xyz;
		vec2 d = abs(way.x) > 0.5 ? d3.zy : d3.xy;
		float r = holes[i].w;
		float far = length(d);
		if (far > r * 2.2 + 0.35 || abs(dot(d3, way)) > 0.03) { continue; }
		// A star of straight edges between corners at uneven distances.
		float turn = (atan(d.y, d.x) / 6.2831853 + 0.5) * 11.0;
		float seed = floor(holes[i].x * 13.0) + floor(holes[i].y * 17.0) + floor(holes[i].z * 19.0);
		float k = min(floor(turn), 10.0);
		float a = chance(k + seed);
		float b = chance(mod(k + 1.0, 11.0) + seed);
		float edge = r / mix(1.0 / (0.55 + 0.75 * a), 1.0 / (0.55 + 0.75 * b), fract(turn));
		found.x = max(found.x, edge - far);
		found.y = max(found.y, 1.0 - smoothstep(0.002, 0.010, abs(edge - far)));
		float spoke = min(fract(turn), 1.0 - fract(turn)) * 0.571 * far;
		float reach = r * (1.1 + 1.3 * a) + 0.22 * a;
		found.z = max(found.z, (1.0 - smoothstep(0.0010, 0.0035, spoke)) * (1.0 - smoothstep(reach * 0.7, reach, far)) * step(edge, far));
	}
	return found;
}
void fragment() {
	vec3 view = normalize(world_pos - CAMERA_POSITION_WORLD);
	// The model has soft normals; a pane is flat.
	vec3 flat_normal = normalize(cross(dFdx(world_pos), dFdy(world_pos)));
	flat_normal = dot(view, flat_normal) > 0.0 ? -flat_normal : flat_normal;
	// Look a little way into the room, so the light moves behind the glass.
	vec3 inside = world_pos + view * 0.9 / max(0.25, abs(dot(view, flat_normal)));
	vec2 room = abs(flat_normal.x) > 0.5 ? inside.zy : inside.xy;
	float lamp = 0.5 + 0.5 * sin(room.x * 1.9 + floor(room.x * 0.21) * 2.4);
	float height = smoothstep(1.6, 4.6, room.y);
	vec3 warm = mix(vec3(0.42, 0.16, 0.05), vec3(1.05, 0.66, 0.30), lamp * 0.65 + height * 0.35);
	float dirt = texture(smudge, (abs(flat_normal.x) > 0.5 ? world_pos.zy : world_pos.xy) * 0.45).r;
	warm *= 0.55 + dirt * 0.75;
	float fresnel = 0.05 + 0.95 * pow(1.0 - clamp(dot(-view, flat_normal), 0.0, 1.0), 5.0);
	vec3 r = reflect(view, flat_normal);
	r.y = abs(r.y);
	vec3 c = warm * (1.0 - fresnel) + dusk(r, 1.0) * fresnel;
	if (hole_count > 0) {
		vec3 b = broken(world_pos, flat_normal);
		if (b.x > 0.0) {
			// No glass here: the room itself, deeper and darker, without dirt or reflection.
			vec3 deep = world_pos + view * 2.6 / max(0.25, abs(dot(view, flat_normal)));
			vec2 q = abs(flat_normal.x) > 0.5 ? deep.zy : deep.xy;
			float beam = smoothstep(0.30, 0.50, abs(fract(q.x * 0.55) - 0.5));
			c = mix(vec3(0.11, 0.048, 0.018), vec3(0.34, 0.16, 0.06), smoothstep(0.8, 4.2, q.y)) * mix(0.55, 1.0, beam);
		}
		c = mix(c, vec3(1.0, 0.95, 0.86), max(b.y * 0.85, b.z * 0.6));
	}
	ALBEDO = c;
}
