// A helmet is a thin shell, so its lining is drawn as well: it can be seen from below when it flies off.
shader_type spatial;
render_mode cull_disabled, unshaded;
#define LINED
#include "res://shaders/body.gdshaderinc"
