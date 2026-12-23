shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// Everything made by MeshKit: bikes, people, street furniture.
global uniform float night;
global uniform float wetness;
#include "res://shaders/bubble.gdshaderinc"
#include "res://shaders/linear.gdshaderinc"
varying vec3 w;
uniform float gloss = 0.0;
uniform bool keep_whole = false;
varying vec3 v_col;
varying float v_glow;

const vec3 CLOTH[8] = {
	vec3(0.86, 0.86, 0.82), vec3(0.22, 0.32, 0.52), vec3(0.72, 0.24, 0.24), vec3(0.24, 0.24, 0.27),
	vec3(0.85, 0.62, 0.70), vec3(0.42, 0.52, 0.36), vec3(0.88, 0.70, 0.30), vec3(0.45, 0.62, 0.75)};

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 c = COLOR.rgb;
	v_glow = UV.y;
	if (UV.x > 2.5) {
		c = INSTANCE_CUSTOM.rgb;
		v_glow = INSTANCE_CUSTOM.a;
	} else if (UV.x > 1.5) {
		c = CLOTH[int(clamp(INSTANCE_CUSTOM.a, 0.0, 0.99) * 8.0)];
	} else if (UV.x > 0.5) {
		c = INSTANCE_CUSTOM.rgb;
	}
	v_col = lin(c);
}

void fragment() {
	// Isometric view: leaves, wires and roofs hanging over the rider turn to mesh.
	if (!keep_whole && w.y > iso_focus.y + 2.4 && in_bubble(w, FRAGCOORD.xy, -1.5)) discard;
	ALBEDO = v_col * (1.0 - 0.18 * wetness);
	ROUGHNESS = 0.9;
	EMISSION = v_col * v_glow * (0.25 + 2.2 * night);
}
