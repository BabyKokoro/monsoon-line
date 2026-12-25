// Dusk after rain, shared by the sky and by reflections.
vec3 dusk(vec3 d) {
	float h = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(vec3(1.0, 0.36, 0.09), vec3(0.55, 0.24, 0.16), smoothstep(0.0, 0.14, h));
	c = mix(c, vec3(0.10, 0.20, 0.25), smoothstep(0.10, 0.30, h));
	c = mix(c, vec3(0.02, 0.07, 0.11), smoothstep(0.28, 0.60, h));
	return c * 0.85;
}
