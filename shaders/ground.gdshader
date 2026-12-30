shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
// Roads and pavements: vertex colour plus chunky world-space grit and puddles.
global uniform float wetness;
global uniform float night;
#include "res://shaders/bubble.gdshaderinc"
#include "res://shaders/pits.gdshaderinc"
#include "res://shaders/linear.gdshaderinc"
varying vec3 w;
varying vec3 v_col;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_col = lin(COLOR.rgb);
}
void fragment() {
	if (pit_n > 0 && (in_pit(w.xz, true, 0.0) || dug(w, FRAGCOORD.xy))) discard;
	float fade = clamp(1.0 - length(VERTEX) / 45.0, iso, 1.0);
	float grit = hash(floor(w.xz * 5.0)) - 0.5;
	float patch_n = noise(w.xz * 0.23) - 0.5;
#ifdef CEL
	grit = 0.0;
	patch_n = 0.0;
#endif
	vec3 c = v_col * (1.0 + grit * 0.22 * fade + patch_n * 0.3);
	if (UV.x > 0.5) { // paved tiles
		vec2 t = abs(fract(w.xz / 1.2) - 0.5);
		float line = step(0.45, max(t.x, t.y));
		c *= 1.0 - 0.28 * line * fade;
	}
	float puddle = smoothstep(0.55, 0.7, noise(w.xz * 0.35 + 7.0)) * wetness;
	ALBEDO = c * (1.0 - 0.45 * wetness);
	ROUGHNESS = mix(0.95, 0.12, puddle);
	SPECULAR = mix(0.1, 0.8, wetness);
}
