// The painted dusk panorama (assets/sky.jpg), shared by the sky and by everything that reflects it.
uniform sampler2D sky_map : source_color, repeat_enable, filter_linear_mipmap;
vec2 sky_uv(vec3 d) {
	float up = asin(clamp(d.y, 0.0, 1.0)) / 1.5707963;
	return vec2(atan(d.x, -d.z) / 6.2831853, 1.0 - pow(up, 0.62) * 0.998 - 0.001);
}
vec3 dusk(vec3 d, float blur) {
	return textureLod(sky_map, sky_uv(d), blur).rgb;
}
