// Light in flat steps instead of a smooth fall-off. Added to a shader's end by scripts/cel.gd.
void light() {
	float n = dot(NORMAL, LIGHT);
	float lit;
	if (LIGHT_IS_DIRECTIONAL) {
		lit = (smoothstep(0.03, 0.07, n) * 0.62 + smoothstep(0.52, 0.56, n) * 0.38) * smoothstep(0.42, 0.58, ATTENUATION);
	} else { // lamps throw rings of light
		float a = clamp(n, 0.0, 1.0) * ATTENUATION;
		lit = a > 0.0005 ? exp2(floor(log2(a) * 1.25 + 0.5) / 1.25) : 0.0; // each ring as much dimmer than the last
	}
	DIFFUSE_LIGHT += max(lit, 0.0) * LIGHT_COLOR / PI;
}
