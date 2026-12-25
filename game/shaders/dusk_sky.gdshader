shader_type sky;
#include "res://shaders/sky.gdshaderinc"
void sky() {
	vec3 c = dusk(normalize(vec3(EYEDIR.x, max(EYEDIR.y, 0.0), EYEDIR.z)), 0.0);
	COLOR = c * 1.12;
}
