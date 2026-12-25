shader_type sky;
#include "res://shaders/sky.gdshaderinc"
void sky() { COLOR = dusk(EYEDIR); }
