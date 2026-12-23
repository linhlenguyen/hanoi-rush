// Isometric view: a round window through whatever stands between the camera and the rider.
global uniform float iso;
global uniform vec3 iso_dir;     // towards the camera
global uniform vec3 iso_focus;   // the rider
global uniform float iso_bubble; // radius in metres
global uniform float iso_open;   // 0..1: something really hides the rider
global uniform float iso_snap;   // 1: open and close at once, without dissolving
global uniform vec2 iso_scroll;  // how far the camera has moved, in pixels: pins the pattern to the walls

// True where a pixel should be dropped. `ahead`: how far on the camera side of the rider it must stand.
// `size`: metres of the hole; `share`: 0 keeps the surface whole.
bool in_bubble(vec3 w, vec2 px, float ahead, float size, float share) {
	if (iso < 0.5 || size * share < 0.1) return false;
	vec3 d = w - iso_focus - vec3(0.0, 0.8, 0.0);
	float near = dot(d.xz, normalize(iso_dir.xz)) - ahead;
	if (near < 0.0) return false;
	float off = length(d - dot(d, iso_dir) * iso_dir);
	size *= share;
	if (off > size) return false;
	// clean in the middle, solid at the rim, and walls dissolve rather than blink as they come level
	float keep = max(smoothstep(0.7, 1.0, off / size), iso_snap > 0.5 ? 0.0 : 1.0 - smoothstep(0.0, 2.5, near));
	if (keep < 0.04) return true;
	vec2 p = floor(px) + iso_scroll;
	float order = fract((mod(p.x, 4.0) + mod(p.y, 4.0) * 4.0) * 0.4375 + 0.03125);
	return order > keep;
}

// How much a box (`m` places a unit cube) stands in front of the rider: 1 it hides them, 0 it is
// beside, behind or below the line of sight. Works on the outline seen from the camera, so it is smooth.
float hides(mat4 m) {
	if (iso < 0.5 || iso_open < 0.01) return 0.0;
	vec2 to = normalize(iso_dir.xz);
	vec2 across = vec2(-to.y, to.x);
	vec2 c = m[3].xz - iso_focus.xz;
	float wide = 0.5 * (abs(dot(m[0].xz, across)) + abs(dot(m[2].xz, across)));
	float deep = 0.5 * (abs(dot(m[0].xz, to)) + abs(dot(m[2].xz, to)));
	float gap = abs(dot(c, across)) - wide;
	float from = max(0.0, dot(c, to) - deep);
	float top = m[3].y + 0.5 * m[1].y;
	float over = top - (iso_focus.y + 0.6 + from * iso_dir.y / length(iso_dir.xz));
	if (iso_snap > 0.5) return gap < 4.2 && over > 0.0 ? 1.0 : 0.0;
	return iso_open * (1.0 - smoothstep(3.0, 5.5, gap)) * smoothstep(-0.6, 0.8, over);
}
