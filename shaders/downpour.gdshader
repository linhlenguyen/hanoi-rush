shader_type canvas_item;
// Heavy rain seen from above: clear round the rider, grey mist further off.
uniform vec2 at = vec2(0.5);       // the rider, 0..1 of the picture
uniform vec2 metres = vec2(60.0, 34.0); // how much ground the picture shows
uniform vec3 tint = vec3(0.6);
uniform float thick = 0.0;
uniform float near = 6.0;
uniform float far = 20.0;
void fragment() {
	vec2 d = (UV - at) * metres * vec2(1.0, 1.25);
	COLOR = vec4(tint, thick * smoothstep(near, far, length(d)));
}
