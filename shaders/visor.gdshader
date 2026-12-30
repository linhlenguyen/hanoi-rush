shader_type canvas_item;
// What you see from inside a full-face helmet: the padding round the edges, soft on the inside.

void fragment() {
	vec2 p = abs(UV - vec2(0.5, 0.52)) * 2.0;
	float d = pow(pow(p.x, 3.0) + pow(p.y * 1.06, 3.0), 1.0 / 3.0);
	COLOR = vec4(0.02, 0.022, 0.03, 0.94 * smoothstep(0.62, 1.02, d));
}
