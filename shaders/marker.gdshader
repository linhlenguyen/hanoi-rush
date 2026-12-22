shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
// Beams, rings and the route ribbon. UV.y runs along / up the shape.
uniform vec4 color : source_color = vec4(0.2, 0.9, 0.4, 1.0);
uniform int mode = 0; // 0 beam, 1 ring, 2 ribbon
void fragment() {
	ALBEDO = color.rgb;
	float a = color.a;
	if (mode == 0) a *= pow(1.0 - UV.y, 1.5) * 0.5 * smoothstep(4.0, 16.0, -VERTEX.z);
	else if (mode == 1) a *= 0.55 + 0.35 * sin(TIME * 5.0);
	else {
		float v = fract(UV.y / 3.0 - TIME * 0.9 + abs(UV.x - 0.5) * 0.3);
		a *= step(v, 0.3) * 0.8;
	}
	ALPHA = a;
}
