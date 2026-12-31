shader_type sky;
// The gradient of Godot's own sky with the sun in it, and over that clouds that drift with the wind.
// Before heavy rain they give way to a sky that just turns dark, darkest where the rain comes from
// and never quite even: see _clouds in main.gd. Once it falls, heaps of storm cloud roll through that dark.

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
uniform float storm = 0.0;                         // and how much of the storm itself is overhead
uniform vec3 rim : source_color = vec3(0.35, 0.4, 0.48); // the light along the edges of its clouds

// The same number for the same corner of the grid, always: reckoned in whole numbers, because the usual
// fract() of big products comes out differently in neighbouring squares, which cuts the clouds along straight
// lines. It repeats every 256 squares, so that the drift can wrap: see DRIFT_WRAP in main.gd.
float hash(vec2 p) {
	uvec2 q = uvec2(mod(p + 0.5, 256.0));
	uint h = q.x * 374761393u + q.y * 668265263u + 1013904223u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h = (h ^ (h >> 15u)) * 2246822519u;
	return float((h ^ (h >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// A field of round heaps, each square with one ball in it: how far they hang down at p.
float balls(vec2 p) {
	vec2 k = floor(p);
	vec2 f = p - k;
	float down = 0.0;
	for (float i = -1.0; i < 1.5; i += 1.0) {
		for (float j = -1.0; j < 1.5; j += 1.0) {
			vec2 c = vec2(i, j);
			float h = hash(k + c);
			vec2 d = c + 0.2 + 0.6 * vec2(h, fract(h * 57.0)) - f;
			float r = 0.65 + 0.4 * fract(h * 23.0);
			down = max(down, sqrt(max(0.0, r * r - dot(d, d))));
		}
	}
	return down;
}

float heaps(vec2 p) {
	return balls(p) + 0.36 * balls(p * 2.3 + vec2(5.3, 1.9)) + 0.1 * noise(p * 6.0);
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
		float n = noise(q) * 0.62 + noise(q * 2.5 + vec2(churn * 0.6, 5.1)) * 0.38;
		float here = dot(normalize(EYEDIR.xz + vec2(0.0001)), front);
		vec3 shade = deep * clamp(0.62 + 0.95 * n - 0.7 * here, 0.35, 1.7);
		col = mix(col, shade, dark * mix(0.62, 1.0, smoothstep(0.0, 0.4, up)));
	}
	if (storm > 0.01 && up > 0.0 && !AT_CUBEMAP_PASS) {
		vec2 out_ = normalize(EYEDIR.xz + vec2(0.0001));
		vec2 p = EYEDIR.xz / (up + 0.36) * 1.5 + drift;
		p += (vec2(noise(p * 0.7 + vec2(churn, 1.7)), noise(p * 0.7 + vec2(4.2, -churn))) - 0.5) * 0.6; // they roll
		float hang = heaps(p);
		float lit_ = hang - heaps(p + out_ * 0.24); // the side that faces the horizon catches what light there is
		float big = noise(p * 0.4 + vec2(7.1, 3.3)); // some of it is heavier than the rest
		float tone = clamp(0.3 + lit_ * 1.15 + (big - 0.5) * 0.5 - 0.1 * smoothstep(0.1, 0.8, up), 0.0, 1.0);
		tone = floor(tone * 6.0 + 0.5) / 6.0; // in flat tones, like the fair weather clouds
		col = mix(col, mix(deep * 0.45, rim, tone), storm * smoothstep(0.015, 0.13, up)); // a paler strip stays over the roofs
	}
	COLOR = col;
}
