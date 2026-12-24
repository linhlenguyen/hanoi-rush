shader_type spatial;
render_mode unshaded, shadows_disabled;
// Traffic lights: the same clear colour by day and by night. Shining any brighter
// than this bleaches red to pink and green to pale blue.
#include "res://shaders/linear.gdshaderinc"
varying flat vec3 col;

void vertex() {
	col = lin(INSTANCE_CUSTOM.rgb);
}

void fragment() {
	ALBEDO = col;
}
