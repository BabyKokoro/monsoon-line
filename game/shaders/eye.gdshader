// A real eye: wet white with veins, an iris with fibres, a dark rim and a pupil. Drawn by numbers, so it is sharp from any distance.
shader_type spatial;
render_mode unshaded;
#include "res://shaders/daylight.gdshaderinc"
uniform vec3 iris : source_color = vec3(0.30, 0.38, 0.38);
uniform vec3 inner : source_color = vec3(0.45, 0.36, 0.20);
uniform float pupil = 0.19;       // half the width of the pupil, in radians
varying flat vec3 to_sun;
varying flat vec3 up;
void vertex() {
	to_sun = (VIEW_MATRIX * vec4(TO_SUN, 0.0)).xyz;
	up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}
float hash(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float noise(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }
void fragment() {
	vec2 p = (UV - 0.5) * 3.8;            // radians away from the middle of the pupil
	float r = length(p);
	float a = atan(p.y, p.x);
	float soft = fwidth(r) + 0.012;
	float ring = 0.475;
	vec3 white = vec3(0.60, 0.53, 0.48);
	float vein = smoothstep(0.80, 0.98, noise(a * 9.0 + sin(r * 9.0) * 0.7 + 40.0)) * smoothstep(0.60, 1.1, r);
	white = mix(white, vec3(0.50, 0.17, 0.13), vein * 0.55);
	white = mix(white, vec3(0.42, 0.20, 0.16), smoothstep(0.85, 1.45, abs(p.x)) * 0.7);
	float fibre = noise((a + 3.2) * 21.0) * 0.6 + noise((a + 3.2) * 47.0 + r * 6.0) * 0.4;
	vec3 colour = mix(inner, iris, smoothstep(pupil, pupil + 0.14, r + (fibre - 0.5) * 0.10)) * (0.55 + 0.95 * fibre);
	colour *= 1.0 - 0.80 * smoothstep(ring - 0.11, ring, r);
	colour = mix(vec3(0.004), colour, smoothstep(pupil - soft, pupil + soft, r));
	vec3 c = mix(colour, white, smoothstep(ring - soft, ring + soft * 1.6, r));
	vec3 n = normalize(NORMAL);
	// The upper lid and its lashes throw a soft shadow on the ball.
	float lid = 1.0 - 0.62 * smoothstep(0.10, 0.62, dot(n, up));
	vec3 lit = daylight(n, VIEW, to_sun, up, c, 0.55, 0.0, 0.02, lid);
	// Tears: one small bright spot of the sun and a pale strip of the sky.
	vec3 back = reflect(-VIEW, n);
	lit += vec3(1.0, 0.86, 0.70) * smoothstep(0.965, 0.985, dot(back, to_sun)) * 0.9;
	lit += SKY * smoothstep(0.55, 0.75, dot(back, up)) * smoothstep(0.98, 0.80, dot(back, up)) * 0.16 * lid;
	ALBEDO = lit;
}
