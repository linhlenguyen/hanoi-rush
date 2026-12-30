shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
// One unit cube per building. INSTANCE_CUSTOM.rgb = wall colour,
// .a = style (integer part) + random seed (fraction). Front is +Z.
// .r and .g 2 higher: the right (+X) or left side is a front as well.
// Negative: the back is a front as well; 20 further down: with a house door instead of a shop.
global uniform float night;
global uniform float wetness;
#include "res://shaders/bubble.gdshaderinc"
varying vec3 w;
varying vec3 lp;
varying float base;
varying vec3 ln;
varying vec3 sz;
varying flat vec4 cd;

float h1(float n) { return fract(sin(n * 91.7) * 47453.5); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
#include "res://shaders/linear.gdshaderinc"
float rect(vec2 p, vec2 a, vec2 b) { return step(a.x, p.x) * step(a.y, p.y) * step(p.x, b.x) * step(p.y, b.y); }

// Ground floor of a shop house: a rolled-down shutter or an open, crammed shop.
vec3 shop(float x, float y, float W, float seed, out vec3 glow) {
	vec3 col;
	glow = vec3(0.0);
	if (h1(seed) > 0.8) { // rolled-down shutter
		col = lin(vec3(0.52, 0.56, 0.58)) * (0.7 + 0.3 * step(0.5, fract(y * 3.0)));
	} else { // open shop packed with goods
		vec2 cell = vec2(floor(x / 0.24), floor(y / 0.52));
		vec3 good = 0.5 + 0.5 * cos(6.28 * (h2(cell + seed) + vec3(0.0, 0.33, 0.67)));
		float depth = 0.12 + 0.5 * h2(cell * 1.7 + seed) * h2(vec2(floor(x / 0.9), cell.y) + seed);
		float door = step(abs(x - W * (0.35 + 0.3 * h1(seed + 5.0))), 0.5) * step(y, 2.2);
		good = mix(vec3(dot(good, vec3(0.333))), good, 0.55) * vec3(1.0, 0.86, 0.7);
		col = mix(lin(vec3(0.30, 0.25, 0.21)), good * good, 0.4) * depth;
		if (fract(y / 0.52) < 0.16) col = lin(vec3(0.34, 0.25, 0.18)); // shelves
		col *= 1.0 - 0.75 * door;
		if (y < 0.4) col = lin(vec3(0.35, 0.3, 0.27));
		glow = (vec3(1.0, 0.66, 0.30) * 0.16 * (1.0 - 0.5 * door) + col * 1.3) * (0.1 + 1.3 * night);
	}
	return col;
}

// Ground floor of a front nobody passes: a panelled door between two barred windows.
vec3 porch(vec3 wall, float x, float y, float W, float seed, out vec3 glow) {
	glow = vec3(0.0);
	vec3 wood = lin(mix(vec3(0.38, 0.23, 0.14), vec3(0.18, 0.36, 0.34), step(0.6, h1(seed + 4.0))));
	vec3 col = wall;
	float d = abs(x - W * 0.5);
	float wx = abs(d - (0.75 + (W * 0.5 - 0.75) * 0.5)); // from the middle of the window
	float hw = min(0.55, (W * 0.5 - 0.75) * 0.5 - 0.15);
	if (d < 0.72 && y < 2.5) col = wall * 1.3;
	if (d < 0.6 && y < 2.38) {
		col = wood * (0.75 + 0.35 * step(0.2, fract(y * 1.3)) * step(0.15, abs(d - 0.3) + 0.05));
		if (d < 0.025) col *= 0.4;
		if (y > 2.0) { col = lin(vec3(0.2, 0.24, 0.27)); glow = lin(vec3(1.0, 0.8, 0.45)) * night; }
	} else if (hw > 0.2 && wx < hw + 0.08 && y > 0.82 && y < 2.33) {
		col = wall * 1.3;
		if (wx < hw && y > 0.9 && y < 2.25) {
			col = lin(vec3(0.17, 0.21, 0.25));
			if (fract(x * 6.0) < 0.2 || abs(y - 1.6) < 0.04) col = wood;
			else if (h1(seed + 8.0) > 0.4) glow = lin(vec3(1.0, 0.8, 0.45)) * night * 1.5;
		}
	}
	return col;
}

void vertex() {
	lp = VERTEX;
	base = (MODEL_MATRIX * vec4(0.0, -0.5, 0.0, 1.0)).y;
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ln = NORMAL;
	sz = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	cd = INSTANCE_CUSTOM;
}

void fragment() {
	// the foot of the wall stays, so the plan of the block is still visible
	if (w.y - base > 0.9 && in_bubble(w, FRAGCOORD.xy, 0.5)) discard;
	bool back = ln.z < -0.5 && cd.a < 0.0;
	bool quiet = back && cd.a < -20.0;
	float kind_a = cd.a < 0.0 ? mod(-cd.a, 20.0) : cd.a;
	float style = floor(kind_a);
	float seed = fract(kind_a) * 97.0 + (back ? 31.0 : 0.0);
	bvec2 more = greaterThan(cd.rg, vec2(1.5));
	bool turn = more.x && ln.x > 0.5 || more.y && ln.x < -0.5; // a corner house
	vec3 wall = lin(cd.rgb - vec3(more.x ? 2.0 : 0.0, more.y ? 2.0 : 0.0, 0.0));
	vec3 col = wall;
	vec3 glow = vec3(0.0);
	bool front = ln.z > 0.5 || back || turn;
	bool side = abs(ln.x) > 0.5;
	float W = side ? sz.z : sz.x;
	float x = (side ? lp.z + 0.5 : lp.x + 0.5) * W;
	float y = (lp.y + 0.5) * sz.y;
	float FH = 3.3;
	float fl = floor(y / FH);
	float fy = y - fl * FH;
	vec2 dirt = vec2(x * 0.7 + seed * 3.0, y * 0.35);
	float grime = noise(dirt * 2.0) * 0.6 + noise(dirt * 5.0) * 0.4;
#ifdef CEL
	grime = 0.55;
#endif

	if (abs(ln.y) > 0.5) {
		vec2 g = floor(lp.xz * sz.xz * 1.5);
		col = lin(vec3(0.50, 0.48, 0.45)) * (0.75 + 0.35 * h2(g + seed));
		col = mix(col, wall * (0.75 + 0.2 * h2(g + seed)), 0.6 * iso); // tell cut roofs from alleys
	} else if (style < 1.5 || (style > 5.5 && style < 8.5)) {
		// 0: Old Quarter tube house   1: French colonial
		bool french = style > 0.5 && style < 1.5;
		if (front && style > 5.5) {
			float n = max(1.0, floor(W / 1.7 + 0.02));
			float cw = W / n;
			float ci = floor(x / cw);
			float cx = (x - ci * cw) / cw;
			float r = h2(vec2(ci + seed, fl * 3.1));
			vec3 dark = lin(vec3(0.17, 0.22, 0.26));
			if (style < 6.5) {
				// 6: new-built tube house: glass, timber slats and planted slabs
				col = wall * (0.9 + 0.15 * grime);
				if (rect(vec2(x, fy), vec2(0.28, 0.5), vec2(W - 0.28, 2.95)) > 0.5) {
					float kind = h1(seed + fl * 7.0);
					if (kind < 0.35) {
						col = lin(vec3(0.55, 0.36, 0.22)) * (0.6 + 0.5 * step(0.4, fract(x * 4.0)));
					} else {
						col = mix(dark, lin(vec3(0.42, 0.56, 0.60)), 0.55 * step(0.5, fract((x + fy) * 0.35 + seed)));
						if (abs(cx - 0.5) < 0.03 || abs(fy - 2.1) < 0.05) col = lin(vec3(0.15));
						if (r > 0.5) glow = lin(vec3(1.0, 0.88, 0.62)) * night * 1.3;
					}
				} else if (fy < 0.5 && h2(vec2(floor(x / 0.3), fl) + seed) > 0.55) {
					col = lin(vec3(0.30, 0.50, 0.24)) * (0.6 + 0.6 * h2(floor(vec2(x, fy) * 6.0)));
				}
			} else if (style < 7.5) {
				// 7: old merchant house: limewash, dark timber and plank doors
				col = wall * (0.55 + 0.6 * grime);
				vec3 wood = lin(vec3(0.36, 0.23, 0.15));
				if (fy > 2.95 || fy < 0.12) col = wood * 0.8;
				if (rect(vec2(cx, fy), vec2(0.2, 0.8), vec2(0.8, 2.3)) > 0.5) {
					col = wood * (0.8 + 0.4 * step(0.5, fract(cx * 8.0)));
					if (abs(cx - 0.5) < 0.03) col *= 0.4;
					if (r > 0.7) { col = dark; glow = lin(vec3(1.0, 0.72, 0.36)) * night * 1.4; }
				}
			} else {
				// 8: the tall pastel "palace": pilasters, arches and cornices
				vec3 cream = lin(vec3(0.95, 0.91, 0.80));
				col = wall * (0.85 + 0.2 * grime);
				if (x < 0.32 || x > W - 0.32 || fy > 3.05) col = cream;
				if (fy < 0.75 && fy > 0.1 && fract(x * 3.2) < 0.55) col = cream * 0.95;
				vec2 a = vec2((cx - 0.5) * cw, fy - 2.05);
				float arch = a.y > 0.0 ? length(a) : (fy > 0.75 ? abs(a.x) : 9.0);
				if (arch < 0.62) col = cream;
				if (arch < 0.5) {
					col = dark;
					if (abs(a.x) < 0.04 || abs(a.y) < 0.04) col = lin(vec3(0.45, 0.30, 0.18));
					else if (r > 0.55) glow = lin(vec3(1.0, 0.82, 0.5)) * night * 1.5;
				}
			}
			if (fl < 0.5 && quiet) {
				col = porch(wall * (0.8 + 0.25 * grime), x, y, W, seed, glow);
			} else if (fl < 0.5 && rect(vec2(x, y), vec2(0.25, 0.0), vec2(W - 0.25, 2.6)) > 0.5) {
				if (style > 6.5 && style < 7.5 && h1(seed) > 0.6) {
					col = lin(vec3(0.40, 0.24, 0.15)) * (0.55 + 0.5 * step(0.12, fract(x / 0.42)));
					glow = vec3(0.0);
				} else {
					col = shop(x, y, W, seed, glow);
				}
			}
			col *= 1.0 - 0.18 * smoothstep(0.5, 1.0, noise(vec2(x * 3.0 + seed, fl))) * smoothstep(0.0, 3.0, fy);
		} else if (front) {
			col = wall * (0.72 + 0.4 * grime);
			vec3 trim_c = french ? lin(vec3(0.93, 0.88, 0.74)) : wall * 1.35;
			if (fy < 0.22 || (french && fy > 3.1)) col = trim_c;
			if (fl < 0.5 && quiet) {
				col = porch(col, x, y, W, seed, glow);
			} else if (fl < 0.5 && !french) {
				if (rect(vec2(x, y), vec2(0.25, 0.0), vec2(W - 0.25, 2.55)) > 0.5) {
					col = shop(x, y, W, seed, glow);
				}
			} else {
				float n = max(1.0, floor(W / (french ? 2.3 : 1.75) + 0.02));
				float cw = W / n;
				float ci = floor(x / cw);
				float cx = (x - ci * cw) / cw;
				float r = h2(vec2(ci + seed, fl * 3.1));
				float top = french ? 2.75 : 2.5;
				float bot = (french || h1(seed + fl) > 0.5) ? 0.35 : 1.0;
				if (rect(vec2(cx, fy), vec2(0.16, bot - 0.12), vec2(0.84, top + 0.14)) > 0.5) col = trim_c;
				if (rect(vec2(cx, fy), vec2(0.22, bot), vec2(0.78, top)) > 0.5) {
					vec3 shut = french ? lin(vec3(0.16, 0.38, 0.30)) : lin(mix(vec3(0.36, 0.22, 0.14), vec3(0.20, 0.42, 0.44), step(0.5, h1(seed * 2.0))));
					bool open_w = r > 0.45;
					bool pane = open_w && cx > 0.34 && cx < 0.66;
					col = shut * (0.75 + 0.35 * step(0.5, fract(fy * 5.0)));
					if (abs(cx - 0.5) < 0.02) col *= 0.5;
					if (pane) {
						col = lin(vec3(0.17, 0.21, 0.25));
						if (r > 0.62) glow = lin(vec3(1.0, 0.8, 0.45)) * night * 1.6;
					}
				}
			}
			// monsoon streaks under each floor slab
			col *= 1.0 - 0.3 * smoothstep(0.5, 1.0, noise(vec2(x * 3.0 + seed, fl))) * smoothstep(0.0, 3.0, fy);
		} else {
			vec3 bare = mix(wall * 0.8, lin(vec3(0.56, 0.53, 0.49)), step(0.45, h1(seed + 2.0)));
			col = bare * (0.55 + 0.6 * grime);
			float wx = fract(x / 4.2);
			if (h2(vec2(floor(x / 4.2) + seed, fl)) > 0.72 && rect(vec2(wx, fy), vec2(0.35, 1.2), vec2(0.6, 2.2)) > 0.5) {
				col = lin(vec3(0.15, 0.18, 0.2));
				glow = lin(vec3(1.0, 0.82, 0.5)) * night * step(0.85, h2(vec2(floor(x / 4.2), fl + seed)));
			}
		}
	} else if (style < 2.5) {
		// 2: modern block: glazing bands
		col = wall * (0.8 + 0.25 * grime);
		vec2 c = vec2(fract(x / 1.6), fy / FH);
		if (rect(c, vec2(0.1, 0.24), vec2(0.92, 0.86)) > 0.5) {
			float r = h2(vec2(floor(x / 1.6) + seed, fl));
			col = mix(lin(vec3(0.20, 0.34, 0.40)), lin(vec3(0.42, 0.58, 0.62)), r * 0.7);
			glow = lin(vec3(0.95, 0.92, 0.75)) * night * step(0.55, r) * 1.3;
		}
	} else if (style < 3.5) {
		// 3: warehouse: corrugated steel and a loading door
		col = wall * (0.72 + 0.28 * step(0.5, fract(x * 1.6)));
		if (front && y < 4.2 && abs(x - W * 0.5) < W * 0.3) {
			col = lin(vec3(0.13, 0.12, 0.12));
			vec2 cell = floor(vec2(x, y) / 0.75);
			if (h2(cell + seed) > 0.35 && y < 3.0) col = lin(vec3(0.62, 0.45, 0.28)) * (0.4 + 0.4 * h2(cell));
			glow = col * (0.35 + 2.4 * night);
		}
		if (y < 0.9) col = lin(vec3(0.45, 0.43, 0.4));
	} else if (style < 4.5) {
		// 4: collective housing with "tiger cage" balconies
		col = wall * (0.62 + 0.5 * grime);
		vec2 id = vec2(floor(x / 3.0) + seed, fl);
		vec2 c = vec2(fract(x / 3.0), fy / FH);
		if (rect(c, vec2(0.08, 0.1), vec2(0.92, 0.85)) > 0.5) {
			float r = h2(id);
			vec3 tint = 0.5 + 0.5 * cos(6.28 * (r + vec3(0.0, 0.2, 0.45)));
			col = mix(lin(vec3(0.24, 0.23, 0.22)), tint * tint, 0.3) * 0.6;
			if (c.y > 0.45 && fract(c.x * 9.0) < 0.3) col = lin(vec3(0.45, 0.42, 0.38));
			if (c.y < 0.45) col = mix(tint, lin(vec3(0.6)), 0.6) * 0.5;
			glow = lin(vec3(1.0, 0.85, 0.55)) * night * step(0.55, r) * step(0.45, c.y) * 0.9;
		}
	} else if (style > 11.5) {
		// 12: khu tap the: limewash gone black with forty years of rain. Balcony cages are real, see tap_the.gd
		vec3 mould = lin(vec3(0.24, 0.24, 0.21));
		col = wall * (0.72 + 0.4 * grime);
		if (style > 12.5) { // 13: the low yellow ones, with green shutters
			float bw = W / max(1.0, floor(W / 3.4 + 0.1));
			float bi = floor(x / bw);
			float d = abs(x - bi * bw - bw * 0.5);
			float r = h2(vec2(bi + seed + ln.x * 3.0 + ln.z * 7.0, fl * 3.1));
			if (d < 0.8 && fy > 0.82 && fy < 2.52) col = wall * 1.25;
			if (d < 0.66 && fy > 0.95 && fy < 2.4) {
				col = lin(mix(vec3(0.17, 0.44, 0.39), vec3(0.25, 0.50, 0.47), r)) * (0.65 + 0.4 * step(0.4, fract(fy * 6.0)));
				if (d < 0.03 || abs(d - 0.62) < 0.03) col *= 0.5;
				if (r > 0.55 && d < 0.4) {
					col = lin(vec3(0.12, 0.15, 0.17));
					if (fract(x * 5.0) < 0.15) col = lin(vec3(0.5, 0.52, 0.5));
					else glow = lin(vec3(1.0, 0.82, 0.5)) * night * step(0.68, r) * 1.5;
				}
			}
		} else if (!side && W < 6.0) { // the staircase: pierced concrete blocks
			if (fl < 0.5) {
				if (abs(x - W * 0.5) < 0.95 && y < 2.4) {
					col = lin(vec3(0.08, 0.08, 0.08));
					glow = lin(vec3(1.0, 0.8, 0.45)) * night * 0.25;
				}
			} else if (rect(vec2(x, fy), vec2(0.4, 0.5), vec2(W - 0.4, 2.9)) > 0.5) {
				vec2 q = abs(fract(vec2(x, fy) / 0.4) - 0.5);
				if (q.x + q.y < 0.4) {
					col = lin(vec3(0.10, 0.10, 0.10));
					glow = lin(vec3(1.0, 0.82, 0.5)) * night * 0.7;
				}
			}
		} else if (!side || turn) {
			float n = max(1.0, floor(W / 3.4 + 0.1));
			float bw = W / n;
			float bi = floor(x / bw);
			float bx = x - bi * bw;
			float r = h2(vec2(bi + seed * (front ? 1.0 : 2.3) + ln.x * 5.0, fl * 3.1));
			if (fl < 0.5) {
				if (front && bx > 0.14 && bx < bw - 0.14 && y < 2.6) col = shop(bx, y, bw, r * 97.0 + bi, glow);
			} else {
				bool door = bx > 0.45 && bx < 1.35 && fy > 0.1 && fy < 2.35;
				bool pane = bx > 1.65 && bx < bw - 0.4 && fy > 0.95 && fy < 2.35;
				if (door || pane) {
					vec3 shut = lin(mix(vec3(0.24, 0.42, 0.36), vec3(0.42, 0.30, 0.20), step(0.5, r)));
					col = shut * (0.7 + 0.35 * step(0.5, fract(fy * 5.0)));
					if (r > 0.35 && (pane || bx < 0.9)) {
						col = lin(vec3(0.14, 0.16, 0.18));
						glow = lin(vec3(1.0, 0.82, 0.5)) * night * step(0.5, r) * 1.5;
					}
				}
			}
		} else {
			float wx = abs(x - W * 0.5);
			if (wx < 0.35 && fy > 1.2 && fy < 2.2 && fl > 0.5 && y < sz.y - 5.0) {
				col = lin(vec3(0.12, 0.13, 0.14));
				glow = lin(vec3(1.0, 0.82, 0.5)) * night * step(0.6, h2(vec2(fl, seed)));
			}
		}
		if (fy < 0.16) col = wall * 0.62; // floor slabs
		float run = noise(vec2(x * 2.4 + seed * 5.0, y * 0.12));
		col = mix(col, mould, 0.55 * smoothstep(0.5, 0.95, run) * smoothstep(0.0, 1.0, y / sz.y + 0.2));
		col = mix(col, mould, 0.5 * smoothstep(sz.y - 2.2, sz.y, y + run * 1.2));
	} else if (style > 9.5) {
		// 10: shack: odd sheets of tin, planks and tarpaulin nailed to a frame
		float pw = 0.9 + 0.5 * h1(seed + ln.x * 3.0);
		vec2 id = vec2(floor(x / pw), floor((y + 0.6 * h1(floor(x / pw) + seed)) / 1.25));
		float r = h2(id + seed);
		float px = fract(x / pw) * pw;
		if (r < 0.4) { // corrugated tin, rusting from the bottom
			col = mix(wall, lin(vec3(0.58, 0.60, 0.60)), 0.5) * (0.72 + 0.3 * step(0.5, fract(x * 5.0)));
			col = mix(col, lin(vec3(0.48, 0.25, 0.14)), smoothstep(0.35, 0.8, grime + 0.25 * (1.0 - y / sz.y)));
		} else if (r < 0.78) { // planks
			col = lin(mix(vec3(0.46, 0.34, 0.22), vec3(0.60, 0.50, 0.37), h2(id * 1.7 + floor(x * 5.0)))) * (0.75 + 0.35 * grime);
			if (fract(x * 5.0) < 0.12) col *= 0.45;
		} else if (r < 0.88) {
			col = lin(vec3(0.20, 0.42, 0.62)) * (0.7 + 0.4 * grime); // blue tarpaulin
		} else {
			col = wall * (0.7 + 0.4 * grime);
		}
		if (px < 0.05) col *= 0.5;
		if (!side || turn) {
			float door = W * (0.25 + 0.45 * h1(seed + 1.0));
			if (front && abs(x - door) < 0.42 && y < 1.95) {
				col = h1(seed + 3.0) > 0.45 ? lin(vec3(0.07, 0.06, 0.06)) : lin(vec3(0.62, 0.30, 0.28)) * (0.6 + 0.5 * step(0.4, fract(x * 4.0)));
				glow = lin(vec3(1.0, 0.66, 0.32)) * night * 0.35 * step(0.45, h1(seed + 3.0));
			}
			float wx = door > W * 0.5 ? W * 0.22 : W * 0.78;
			float lift = floor(y / 2.45);
			if (abs(x - wx) < 0.36 && abs(y - lift * 2.45 - 1.45) < 0.3) {
				col = lin(vec3(0.10, 0.10, 0.11));
				if (abs(x - wx) < 0.03) col = lin(vec3(0.42, 0.32, 0.22));
				else glow = lin(vec3(1.0, 0.72, 0.38)) * night * 1.4 * step(0.4, h1(seed + lift + 9.0));
			}
		}
		if (y < 0.35) col = mix(col, lin(vec3(0.36, 0.29, 0.21)), 0.7); // tide mark
	} else if (style > 8.5) {
		// 9: apartment tower: stacked balconies between painted fins
		float bay = W / max(1.0, floor(W / 3.4 + 0.02));
		vec2 id = vec2(floor(x / bay) + seed, fl);
		vec2 c = vec2(fract(x / bay), fy / FH);
		float r = h2(id);
		vec3 accent = mix(lin(vec3(0.72, 0.42, 0.30)), lin(vec3(0.36, 0.50, 0.58)), step(0.5, h1(seed)));
		col = mod(floor(x / bay), 3.0) < 0.5 ? accent : wall;
		if (rect(c, vec2(0.14, 0.05), vec2(0.86, 0.86)) > 0.5) {
			col = lin(vec3(0.20, 0.25, 0.29)) * (0.7 + 0.5 * r);
			if (c.y > 0.36) glow = lin(vec3(1.0, 0.86, 0.6)) * night * step(0.5, r) * 1.1;
			if (c.y < 0.36) col = lin(vec3(0.78, 0.78, 0.75)) * (0.7 + 0.3 * step(0.4, fract(x * 3.0)));
			else if (r > 0.82 && c.x > 0.6 && c.y < 0.56) col = 0.3 + 0.16 * cos(6.28 * (r * 7.0 + vec3(0.0, 0.33, 0.67)));
		}
		if (y < 4.0 && !side) {
			col = lin(vec3(0.25, 0.30, 0.33));
			glow = lin(vec3(1.0, 0.9, 0.7)) * night * 0.7 * step(0.2, fract(x / 2.0));
		}
	} else {
		// 5: ceramic mosaic wall along the dyke
		vec2 p = vec2(x, y);
		float wave = sin(x * 0.55) * 0.5 + 1.4 + sin(x * 0.21) * 0.4;
		vec2 t = floor(p * 3.0);
		float r = h2(t);
		vec3 a = y > wave ? vec3(0.20, 0.50, 0.68) : vec3(0.78, 0.36, 0.20);
		if (abs(y - wave) < 0.25) a = vec3(0.95, 0.85, 0.45);
		if (length(vec2(mod(x, 7.0) - 3.5, y - 1.6)) < 0.75) a = vec3(0.92, 0.88, 0.8);
		if (length(vec2(mod(x, 7.0) - 3.5, y - 1.6)) < 0.35) a = vec3(0.85, 0.25, 0.35);
		col = lin(a) * (0.7 + 0.5 * r);
	}
	ALBEDO = col * (1.0 - 0.15 * wetness);
	EMISSION = glow;
	ROUGHNESS = 1.0;
}
