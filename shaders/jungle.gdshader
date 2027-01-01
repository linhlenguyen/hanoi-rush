shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Jungle on the mountainsides, see scripts/jungle.gd: flat clumps of trees that turn to face the camera.
// The instance's z axis is the slope it stands on, which lights it. Near the rider they shrink away, for the solid trees.
#include "res://shaders/linear.gdshaderinc"
global uniform vec3 rider;
global uniform vec2 wind;
global uniform float wetness;
uniform sampler2D clumps : filter_nearest_mipmap, repeat_disable;
uniform float near = 34.0;
varying vec3 paint;
varying vec2 at;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 to = CAMERA_POSITION_WORLD.xz - o.xz;
	vec2 right = normalize(vec2(to.y, -to.x) + vec2(0.0001, 0.0));
	float grow = smoothstep(near, near + 14.0, distance(o, rider));
	float wide = VERTEX.x * length(MODEL_MATRIX[0].xyz) * grow;
	float tall = VERTEX.y * length(MODEL_MATRIX[1].xyz) * grow;
	vec3 w = o + vec3(right.x * wide, tall, right.y * wide);
	w.xz += wind * VERTEX.y * VERTEX.y * 0.5 * (0.6 + 0.4 * sin(TIME * 1.4 + o.x * 0.11 + o.z * 0.07));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	float pick = INSTANCE_CUSTOM.a * 8.0; // which of the four, and mirrored or not
	float u = mod(floor(pick), 2.0) > 0.5 ? 1.0 - UV.x : UV.x;
	at = vec2((floor(pick * 0.5) + clamp(u, 0.02, 0.98)) * 0.25, 1.0 - UV.y);
	paint = INSTANCE_CUSTOM.rgb;
	NORMAL = (transpose(mat3(MODEL_MATRIX)) * MODEL_MATRIX[2].xyz);
}

void fragment() {
	vec4 t = texture(clumps, at);
	if (t.a < 0.45) discard;
	ALBEDO = lin(paint * (t.r / max(t.a, 0.5)) * 1.25) * (1.0 - 0.18 * wetness);
	ROUGHNESS = 1.0;
}
