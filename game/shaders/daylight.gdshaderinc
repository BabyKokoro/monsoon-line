// The light on people, helmets and weapons: evening sun, sky from above and warm ground from below.
// It is written out here because the engine's own material does far more work for every pixel than this scene needs.
// All directions are in view space. The sun is the one set in spice_depot.gd.
const vec3 TO_SUN = vec3(0.7199, 0.4067, 0.5624);
const vec3 SUN = vec3(1.06, 0.60, 0.33);
const vec3 SKY = vec3(0.40, 0.375, 0.41);
const vec3 GROUND = vec3(0.285, 0.225, 0.20);
vec3 daylight(vec3 n, vec3 to_eye, vec3 to_sun, vec3 up, vec3 colour, float rough, float metal, float f0, float shade) {
	float nl = max(dot(n, to_sun), 0.0);
	float nv = max(dot(n, to_eye), 0.0001);
	vec3 h = normalize(to_sun + to_eye);
	float nh = max(dot(n, h), 0.0);
	float lh = max(dot(to_sun, h), 0.0);
	float a = max(rough * rough, 0.02);
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	float k = lh * lh;
	float spec = a2 / (d * d * max(k, 0.1) * (4.0 * a + 2.0)) * 0.8;
	float graze = 1.0 - nv;
	graze *= graze * graze;
	// The bright sky opposite the sun gives the dark side a cool edge, so a body never becomes one flat patch.
	vec3 around = mix(GROUND, SKY, dot(n, up) * 0.5 + 0.5);
	around = (around + vec3(0.10, 0.13, 0.19) * max(0.35 - dot(n, to_sun), 0.0)) * shade;
	vec3 tint = mix(vec3(f0), colour, metal);
	float open = mix(1.0, shade, 0.6);
	vec3 lit = colour * (1.0 - metal) * (around + SUN * nl * open);
	lit += tint * SUN * min(spec, 12.0) * nl * open;
	return lit + (tint + graze * 0.20 * (1.0 - rough)) * around * (1.0 - rough * 0.7);
}
