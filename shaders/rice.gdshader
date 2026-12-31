shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// Rice. Each row is one upright plane (Grove.rice_row); the stalks are drawn on it here,
// gusts roll over the whole field, and the crop parts round the rider.
// UV: 0 to 1 along the row, and 0 at the root to 1 at the tip.
#include "res://shaders/linear.gdshaderinc"
global uniform vec2 wind;       // direction times strength
global uniform float rice_wave; // how far the waves have rolled, in radians: main.gd adds to it, faster in more wind
global uniform vec3 rider;
global uniform float wetness;
uniform float strength = 0.22;   // how far a gust bends the tips of ripe rice, in metres; young rice is stiffer
uniform float lean = 0.13;      // rows tip a little to either side, so that none is ever seen edge on
uniform float push_radius = 1.7;
uniform float push_strength = 0.6;
const float STALK = 0.15;       // metres from one to the next

varying vec3 paint;
varying vec2 at;                // metres along the card, height
varying float gust;
varying flat float seed;

float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 o = MODEL_MATRIX[3].xyz;
	paint = lin(INSTANCE_CUSTOM.rgb);
	seed = floor(h1(dot(o.xz, vec2(0.731, 1.137))) * 64.0);
	at = vec2(UV.x * length(MODEL_MATRIX[0].xyz), UV.y);
	const vec2 WAY = vec2(0.853, 0.522); // the waves always roll this way: turning them with the wind would whip the far fields about
	float along = dot(w.xz, WAY);
	float across = dot(w.xz, vec2(-WAY.y, WAY.x));
	gust = sin(along * 0.35 - rice_wave + 1.4 * sin(across * 0.09 + rice_wave * 0.2)) * 0.5 + 0.5;
	float cross_wave = sin(across * 0.7 - rice_wave * 0.7) * 0.1;
	float flutter = sin(TIME * 1.3 + seed + w.x * 2.0) * 0.04;
	vec2 bend = (WAY * 0.7 * (1.0 - min(length(wind), 1.0)) + wind * 1.8) * (gust * gust + cross_wave + flutter) * strength * min(length(MODEL_MATRIX[1].xyz) / 1.4, 1.1);
	vec2 away = w.xz - rider.xz;
	float far = length(away);
	float push = (1.0 - smoothstep(0.2, push_radius, far)) * (1.0 - smoothstep(0.0, 1.5, abs(w.y - rider.y)));
	bend += (far > 0.001 ? away / far : vec2(1.0, 0.0)) * push * push_strength;
	bend += normalize(MODEL_MATRIX[2].xz) * (INSTANCE_CUSTOM.a * 2.0 - 1.0) * lean;
	bend *= UV.y * UV.y; // stiff at the root
	w.xz += bend;
	w.y -= length(bend) * 0.4 * UV.y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	float c = at.x / STALK;
	float blur = fwidth(c); // stalks finer than a pixel run together instead of flickering
	float i = floor(c);
	float a = h1(i + seed);
	float b = h1(i + seed + 17.0);
	float v = at.y;
	float top = mix(0.68 + 0.32 * a, 0.86, clamp(blur - 0.5, 0.0, 1.0));
	bool ripe = paint.r > paint.g * 0.82;
	float ear = ripe ? smoothstep(top - 0.34, top - 0.26, v) : 0.0; // heavy heads of grain
	float wide = mix(0.34 * (1.0 - v / top) + 0.07, 0.2, ear) + 0.45 * smoothstep(0.35, 0.05, v) + blur * 0.55;
	float mid = 0.5 + (b - 0.5) * 0.8 * v * v;
	if (v > top || abs(fract(c) - mid) > wide) discard;
	vec3 tip = paint * (0.92 + 0.3 * b);
	vec3 col = mix(paint * vec3(0.34, 0.42, 0.36), tip, smoothstep(0.0, 0.85, v));
	col = mix(col, col * vec3(1.25, 1.02, 0.7), ear * 0.6);
	col = mix(col, paint * 1.35 + lin(vec3(0.24, 0.24, 0.12)), gust * gust * v * 0.4); // bent leaves catch the light
	ALBEDO = col * (1.0 - 0.18 * wetness);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
