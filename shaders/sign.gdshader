shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Quads that show one cell of the sign atlas. INSTANCE_CUSTOM.r = cell index.
global uniform float night;
uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform vec2 cells = vec2(4.0, 32.0);
varying vec2 uv;
void vertex() {
	float i = floor(INSTANCE_CUSTOM.r + 0.5);
	uv = (vec2(mod(i, cells.x), floor(i / cells.x)) + UV) / cells;
}
void fragment() {
	vec3 c = texture(atlas, uv).rgb;
	ALBEDO = c;
	EMISSION = c * (0.12 + 1.1 * night);
}
