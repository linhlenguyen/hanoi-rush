shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, depth_test_disabled, depth_draw_never, cull_disabled;
// Ink lines for the cel-shaded look: drawn over the picture wherever its depth jumps or bends.
#include "res://shaders/bubble.gdshaderinc"
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float haze = 0.004;   // as the fog, which swallows the lines too
uniform float darkness = 0.82;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

// Something that runs evenly across any flat surface, and is larger nearer by: 1 / distance, or in the isometric view just the distance.
float nearness(vec2 uv, mat4 inv, bool ortho) {
	float raw = textureLod(depth, uv, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	raw = raw * 2.0 - 1.0;
#endif
	vec4 v = inv * vec4(uv * 2.0 - 1.0, raw, 1.0);
	return ortho ? v.z / v.w : v.w / -v.z;
}

void fragment() {
	bool ortho = PROJECTION_MATRIX[3][3] > 0.5;
	float wide = max(1.0, floor(VIEWPORT_SIZE.y / 420.0 + 0.5));
	vec2 px = wide / VIEWPORT_SIZE;
	float c = nearness(SCREEN_UV, INV_PROJECTION_MATRIX, ortho);
	float l = nearness(SCREEN_UV - vec2(px.x, 0.0), INV_PROJECTION_MATRIX, ortho);
	float r = nearness(SCREEN_UV + vec2(px.x, 0.0), INV_PROJECTION_MATRIX, ortho);
	float u = nearness(SCREEN_UV - vec2(0.0, px.y), INV_PROJECTION_MATRIX, ortho);
	float d = nearness(SCREEN_UV + vec2(0.0, px.y), INV_PROJECTION_MATRIX, ortho);
	float step_ = 2.0 / abs(PROJECTION_MATRIX[1][1]) * px.y; // what one pixel covers, at a metre away or anywhere
	float unit = ortho ? step_ : step_ * c;
	vec2 bend = (vec2(l + r, u + d) - 2.0 * c) / unit; // 0 on anything flat, below it on what sticks out
	float out_ = -min(bend.x, bend.y);
	float in_ = max(bend.x, bend.y);
	float far = ortho ? 0.0 : 1.0 / c;
	float edge = smoothstep(5.0, 9.0, out_) * (1.0 - 0.8 * smoothstep(50.0, 260.0, far));
	float crease = smoothstep(0.9, 1.7, out_) * 0.6;
	crease = max(crease, smoothstep(0.9, 1.7, in_) * (1.0 - smoothstep(5.0, 7.0, in_)) * 0.45); // where a wall meets the ground
	crease *= 1.0 - smoothstep(18.0, 75.0, far);
	if (ortho) {
		float tiny = smoothstep(0.1, 0.22, step_ / wide); // zoomed far out
		edge *= 1.0 - 0.5 * tiny;
		crease *= 1.0 - 0.8 * tiny;
		if (iso > 0.5 && iso_open > 0.0) { // no lines round the dots at the rim of the see-through circle
			vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, 0.5, 1.0);
			vec3 w = (INV_VIEW_MATRIX * vec4(v.xyz / v.w, 1.0)).xyz - iso_focus - vec3(0.0, 0.8, 0.0);
			float off = length(w - dot(w, iso_dir) * iso_dir) / max(0.1, iso_bubble * iso_open);
			float rim = smoothstep(0.82, 0.86, off) * (1.0 - smoothstep(1.0, 1.02, off));
			edge *= 1.0 - rim;
			crease *= 1.0 - rim;
		}
	}
	ALBEDO = vec3(0.02, 0.022, 0.04);
	float a = max(edge, crease) * darkness;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	a = pow(a, 0.55); // mixed in linear light, where the same share of black looks fainter
#endif
	ALPHA = a * exp(-far * haze * 1.5);
}
