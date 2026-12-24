shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
#include "res://shaders/linear.gdshaderinc"
uniform float shallow = 0.0;    // 1: a flooded paddy, mud showing through and glints on the ripples
global uniform float rainfall;
global uniform vec2 wind;
uniform vec3 tint : source_color = vec3(0.24, 0.42, 0.34);
global uniform vec3 sky_top;     // as in main.gd's _daylight, in display colours
global uniform vec3 sky_low;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
// slope of small wind ripples
vec2 slope(vec2 p, float t) {
	vec2 s = vec2(0.0);
	s += vec2(0.8, 0.6) * cos(dot(p, vec2(0.8, 0.6)) * 1.7 + t * 1.3);
	s += vec2(-0.5, 0.86) * cos(dot(p, vec2(-0.5, 0.86)) * 2.6 - t * 1.7) * 0.8;
	s += vec2(0.2, -0.98) * cos(dot(p, vec2(0.2, -0.98)) * 4.3 + t * 2.3) * 0.5;
	s += (vec2(noise(p * 1.3 + t * 0.4), noise(p * 1.3 + 40.0 - t * 0.35)) - 0.5) * 2.2;
	return s;
}
// Lakes, ponds and the river. Each point follows its reflected ray across the picture until
// the ray meets something; what is off the screen cannot be mirrored and gives way to the sky.
uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
float seen(vec2 uv, mat4 inv) {
	float d = texture(depths, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 q = inv * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
#else
	vec4 q = inv * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	return q.z / q.w;
}
vec2 place(vec3 p, mat4 proj) {
	vec4 q = proj * vec4(p, 1.0);
	return q.xy / q.w * 0.5 + 0.5;
}
void fragment() {
	vec2 p = floor(w.xz * 5.0) / 5.0;
	vec2 s = slope(p, TIME) * (0.014 + 0.05 * length(wind) + 0.03 * rainfall);
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
	bool flat_view = PROJECTION_MATRIX[3][3] > 0.5;
	vec3 look = flat_view ? vec3(0.0, 0.0, -1.0) : normalize(VERTEX);
	vec3 r = normalize(reflect(look, (VIEW_MATRIX * vec4(n, 0.0)).xyz));
	vec3 rw = (INV_VIEW_MATRIX * vec4(r, 0.0)).xyz;
	vec3 air = mix(lin(sky_low), lin(sky_top), clamp(rw.y * 1.4, 0.0, 1.0));
	vec3 got = air;
	float t = 0.3;
	float was = 0.0;
	for (int i = 0; i < 34; i++) {
		vec3 q = VERTEX + r * t;
		vec2 uv = place(q, PROJECTION_MATRIX);
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0 || (!flat_view && q.z > -0.1)) break;
		float gap = seen(uv, INV_PROJECTION_MATRIX) - q.z;
		if (gap > 0.0 && gap < (t - was) * 2.0 + 0.8) {
			float a = was; float b = t;
			for (int j = 0; j < 5; j++) {
				float m = (a + b) * 0.5;
				vec3 k = VERTEX + r * m;
				if (seen(place(k, PROJECTION_MATRIX), INV_PROJECTION_MATRIX) > k.z) b = m; else a = m;
			}
			uv = place(VERTEX + r * b, PROJECTION_MATRIX);
			vec2 rim = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - uv);
			got = mix(air, textureLod(screen, uv, 0.0).rgb, rim.x * rim.y);
			break;
		}
		was = t;
		t = t * 1.14 + 0.12;
	}
	float up = clamp(dot(-look, (VIEW_MATRIX * vec4(n, 0.0)).xyz), 0.0, 1.0);
	float mirror = mix(0.38, 0.82, pow(1.0 - up, 2.0));
	vec3 stain = mix(tint * 2.4, vec3(0.9), shallow * 0.6);
	ALBEDO = tint * mix(0.6, 1.0, shallow) * (1.0 - mirror);
	EMISSION = got * mix(vec3(1.0), stain, 0.55) * mirror;
	if (shallow > 0.0) {
		vec2 g = p * 3.0;
		float wave = sin(g.x * 1.3 + TIME * 1.2 + sin(g.y * 1.1 - TIME * 0.8)) + cos(g.y * 1.7 - TIME * 1.08 + cos(g.x * 0.9 + TIME));
		EMISSION += lin(sky_low) * smoothstep(1.12, 1.4, wave) * 0.3 * shallow;
	}
	ROUGHNESS = 1.0;
}
