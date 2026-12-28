shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// The plain far below everything, seen only where nothing else is.
#include "res://shaders/bubble.gdshaderinc"
#include "res://shaders/pits.gdshaderinc"
#include "res://shaders/linear.gdshaderinc"
uniform vec3 tint = vec3(0.49, 0.604, 0.345);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	if (in_pit(w.xz, false, 16.0) || dug(w, FRAGCOORD.xy)) discard;
	ALBEDO = lin(tint);
	ROUGHNESS = 1.0;
}
