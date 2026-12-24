shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Village ponds: murky green water under slowly turning duckweed, with lily pads.
#include "res://shaders/linear.gdshaderinc"
global uniform vec3 sky_low;     // as in main.gd's _daylight, in display colours
global uniform float rainfall;
uniform vec3 tint : source_color = vec3(0.27, 0.40, 0.33);
uniform float cover = 0.5;       // how much of the pond the weed hides, 0 to 1
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = floor(w.xz * 8.0) / 8.0;
	vec2 q = p * 0.42 + vec2(TIME * 0.016, -TIME * 0.011);
	vec2 turn = vec2(noise(q * 1.1), noise(q * 1.1 + 31.0)) * 1.8;
	float weed = noise(q * 1.7 + turn) * 0.65 + noise(q * 5.0 + turn * 2.0) * 0.35;
	float edge = mix(0.78, 0.3, cover);
	float speck = h2(floor(w.xz * 8.0));
	vec3 c = tint * mix(0.55, 0.95, noise(q * 1.3 - turn * 0.5));
	float a = sin(p.x * 2.1 + TIME * 0.7 + sin(p.y * 1.6)) * sin(p.y * 2.9 - TIME * 0.5);
	vec3 sheen = lin(sky_low) * (0.04 + 0.2 * step(0.72 - 0.4 * rainfall, a));
	vec3 green = lin(mix(vec3(0.40, 0.52, 0.18), vec3(0.54, 0.65, 0.25), step(0.5, speck)));
	float on = step(edge, weed);
	float loose = step(edge - 0.07, weed) * (1.0 - on) * step(0.5, h2(floor(w.xz * 8.0) + 3.0)); // strays at the rim
	c = mix(c, green, max(on, loose));
	sheen *= 1.0 - max(on, loose);
	vec2 cell = floor(p / 1.1);
	vec2 d = p - (cell + 0.3 + 0.4 * vec2(h2(cell + 5.0), h2(cell + 11.0))) * 1.1;
	float pad = step(length(d), 0.24 + 0.14 * h2(cell)) * step(0.55, h2(cell + 2.0)) * step(0.3, abs(atan(d.y, d.x + 0.0001) - 1.0));
	c = mix(c, lin(vec3(0.24, 0.50, 0.24)), pad);
	ALBEDO = c;
	EMISSION = sheen * (1.0 - pad);
	ROUGHNESS = 1.0;
}
