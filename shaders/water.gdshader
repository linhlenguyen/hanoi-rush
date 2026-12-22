shader_type spatial;
render_mode specular_schlick_ggx;
global uniform float night;
uniform vec3 tint : source_color = vec3(0.24, 0.42, 0.34);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = floor(w.xz * 1.6) / 1.6;
	float a = sin(p.x * 0.9 + TIME * 0.8 + sin(p.y * 0.7)) * sin(p.y * 1.3 - TIME * 0.6);
	ALBEDO = tint * (0.8 + 0.18 * a) + step(0.86, a) * 0.10;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
}
