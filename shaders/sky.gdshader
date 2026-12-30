shader_type sky;
// The gradient of Godot's own sky with the sun in it, and over that clouds that drift with the wind.
// Before heavy rain they give way to a sky that just turns dark, darkest where the rain comes from
// and never quite even: see _clouds in main.gd.

uniform vec3 top : source_color = vec3(0.4, 0.6, 0.8);
uniform vec3 low : source_color = vec3(0.8, 0.85, 0.9);
uniform vec3 under : source_color = vec3(0.6);
uniform vec3 lit : source_color = vec3(0.8);      // the cloud where light comes through
uniform vec3 belly : source_color = vec3(0.3);    // and where it is thickest
uniform float cover = 0.0;                         // 0 a clear sky, 1 closed
uniform vec2 front = vec2(0.0);                    // where they come from; its length is how one-sided the sky is
uniform vec2 drift = vec2(0.0);
uniform float churn = 0.0;
uniform vec3 deep : source_color = vec3(0.1, 0.15, 0.25); // the dark before the rain
uniform float dark = 0.0;                          // how far it has come

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void sky() {
	float up = clamp(EYEDIR.y, -1.0, 1.0);
	float c = 1.0 - acos(up) / (PI * 0.5);
	vec3 col = up >= 0.0 ? mix(low, top, clamp(1.0 - pow(max(0.0, 1.0 - c), 1.0 / 0.15), 0.0, 1.0)) : mix(low, under, clamp(1.0 - pow(max(0.0, 1.0 + c), 1.0 / 0.02), 0.0, 1.0));
	if (LIGHT0_ENABLED && up >= 0.0) {
		float a = acos(clamp(dot(LIGHT0_DIRECTION, EYEDIR), -1.0, 1.0));
		float wide = radians(30.0);
		vec3 sun = LIGHT0_COLOR * LIGHT0_ENERGY;
		if (a < LIGHT0_SIZE) {
			col = sun;
		} else if (a < wide) {
			col = mix(sun, col, clamp(1.0 - pow(1.0 - (a - LIGHT0_SIZE) / (wide - LIGHT0_SIZE), 1.0 / 0.15), 0.0, 1.0));
		}
	}
	if (cover > 0.01 && up > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 p = EYEDIR.xz / (up + 0.3) * 2.0 + drift;
		float n = noise(p) * 0.5 + noise(p * 2.1 + vec2(churn, 3.7)) * 0.27 + noise(p * 4.3 - vec2(1.3, churn * 1.7)) * 0.15 + noise(p * 8.7 + drift) * 0.08;
		float here = clamp(cover + dot(normalize(EYEDIR.xz + vec2(0.0001)), front), 0.0, 1.0);
		float edge = mix(0.82, 0.12, here);
		float thick = smoothstep(edge, edge + 0.42, n);
		float veil = smoothstep(edge - 0.02, edge + 0.1, n) * smoothstep(0.0, 0.05, up);
		thick = floor(thick * 5.0 + 0.5) / 5.0; // in flat tones, like the rest of the city
		col = mix(col, mix(lit, belly, thick), veil * 0.95);
	}
	if (dark > 0.01 && up > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 q = EYEDIR.xz / (up + 0.55) * 1.1 + drift * 0.4;
		float n = noise(q) * 0.62 + noise(q * 2.3 + vec2(churn * 0.6, 5.1)) * 0.38;
		float here = dot(normalize(EYEDIR.xz + vec2(0.0001)), front);
		vec3 shade = deep * clamp(0.62 + 0.95 * n - 0.7 * here, 0.35, 1.7);
		col = mix(col, shade, dark * mix(0.62, 1.0, smoothstep(0.0, 0.4, up)));
	}
	COLOR = col;
}
