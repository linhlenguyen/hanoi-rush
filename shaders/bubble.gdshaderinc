// Isometric view: a round window through whatever stands between the camera and the rider.
global uniform float iso;
global uniform vec3 iso_dir;     // towards the camera
global uniform vec3 iso_focus;   // the rider
global uniform float iso_bubble; // radius in metres
global uniform float iso_open;   // 0..1: something really hides the rider
global uniform float iso_reach;  // how far beyond the rider to cut as well, when the road ahead is hidden
global uniform vec2 iso_scroll;  // how far the camera has moved, in pixels: pins the pattern to the walls

// True where a pixel should be dropped. `ahead`: how far on the camera side of the rider it must stand.
// The same circle for walls, roofs, signs and balconies alike, or its edge would not be round.
bool in_bubble(vec3 w, vec2 px, float ahead) {
	float size = iso_bubble * iso_open;
	if (iso < 0.5 || size < 0.1) return false;
	vec3 d = w - iso_focus - vec3(0.0, 0.8, 0.0);
	float near = dot(d.xz, normalize(iso_dir.xz)) - ahead + iso_reach;
	if (near < 0.0) return false;
	float off = length(d - dot(d, iso_dir) * iso_dir);
	if (off > size) return false;
	// clean in the middle, solid at the rim, and walls dissolve rather than blink as they come level
	float keep = max(smoothstep(0.86, 1.0, off / size), 1.0 - smoothstep(0.0, 2.5, near));
	if (keep < 0.04) return true;
	vec2 p = floor(px) + iso_scroll;
	float order = fract((mod(p.x, 4.0) + mod(p.y, 4.0) * 4.0) * 0.4375 + 0.03125);
	return order > keep;
}
