shader_type spatial;
render_mode specular_schlick_ggx, shadows_disabled, cull_disabled;
// Brown street flood. UV.x is how low the ground lies (1 = lowest); the sheet rises with `flood`.
#include "res://shaders/linear.gdshaderinc"
global uniform float flood;
global uniform float rainfall;
global uniform float night;
varying vec3 w;
varying float deep;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
void vertex() {
	deep = 0.42 * (UV.x - 1.0 + flood);
	VERTEX.y = deep + 0.03;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	if (deep < 0.004) discard;
	vec2 p = floor(w.xz * 4.0) / 4.0;
	float a = sin(p.x * 0.8 + TIME * 0.7 + sin(p.y * 0.6)) * sin(p.y * 1.1 - TIME * 0.5);
	vec3 c = mix(vec3(0.15, 0.13, 0.095), vec3(0.085, 0.085, 0.066), clamp(deep * 3.0, 0.0, 1.0));
	c *= 0.95 + 0.18 * a;
	// long broken streaks of sky, sliding with the current
	float gleam = sin(p.x * 0.35 + p.y * 1.7 + TIME * 0.6) + sin(p.x * 0.9 - p.y * 0.8 - TIME * 0.45) + 1.2 * sin(p.x * 0.13 - p.y * 0.21 + TIME * 0.1);
	c += smoothstep(1.3, 2.6, gleam) * vec3(0.06, 0.075, 0.085) * (1.0 - 0.75 * night);
	// rings where drops land
	vec2 cell = floor(w.xz * 0.9);
	float t = fract(TIME * 1.3 + hash(cell));
	vec2 at = (cell + 0.3 + 0.4 * vec2(hash(cell + 3.1), hash(cell + 7.7))) / 0.9;
	float ring = step(abs(length(floor(w.xz * 12.0) / 12.0 - at) - t * 0.28), 0.03) * (1.0 - t);
	c += ring * 0.07 * step(hash(cell + floor(TIME * 1.3 + hash(cell))), rainfall);
	c += step(deep, 0.02) * 0.05; // scum along the edge
	ALBEDO = shown(c);
	ALPHA = clamp(0.55 + deep * 1.4, 0.0, 0.93);
	ROUGHNESS = 0.6;
	SPECULAR = 0.15;
}
