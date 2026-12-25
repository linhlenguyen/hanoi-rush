shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Quads that show one cell of the sign atlas. INSTANCE_CUSTOM.r = cell index.
global uniform float night;
uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform vec2 cells = vec2(4.0, 32.0);
#include "res://shaders/bubble.gdshaderinc"
varying vec2 uv;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float i = floor(INSTANCE_CUSTOM.r + 0.5);
	uv = (vec2(mod(i, cells.x), floor(i / cells.x)) + UV) / cells;
}
void fragment() {
	if (w.y > iso_focus.y + 2.4 && in_bubble(w, FRAGCOORD.xy, -1.5, iso_bubble, iso_open)) discard;
	vec3 c = texture(atlas, uv).rgb;
	ALBEDO = c;
	EMISSION = c * (0.12 + 1.1 * night);
}
