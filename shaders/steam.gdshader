shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Steam over a stock pot: soft puffs climbing two crossed cards, dithered so it needs no sorting.
global uniform float night;
varying vec3 w;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float up = 1.0 - UV.y;
	float drift = (noise(vec2(w.x + w.z, TIME * 0.5 + up * 2.0)) - 0.5) * up * 0.6;
	float body = smoothstep(0.2 + up * 0.36, 0.0, abs(UV.x - 0.5 + drift));
	float puff = noise(vec2(UV.x * 4.0 + floor(w.x), UV.y * 5.0 + TIME * 1.6));
	float a = body * puff * (1.0 - up) * smoothstep(0.0, 0.08, up) * 2.2;
	if (a < hash(floor(FRAGCOORD.xy)) * 0.8 + 0.08) discard;
	ALBEDO = vec3(0.86, 0.87, 0.88) * mix(1.0, 0.45, night);
}
