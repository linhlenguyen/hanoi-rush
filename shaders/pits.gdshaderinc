// Openings in the ground: where a road goes down into a tunnel, see scripts/tunnel.gd, and canals, see scripts/canal.gd.
uniform int pit_n = 0;
uniform vec4 pit_at[16];     // centre x, z and the way it runs
uniform vec4 pit_size[16];   // half length, half width, half length of the roof over the middle

bool in_pit(vec2 p, bool roofed, float wider) {
	for (int i = 0; i < pit_n; i++) {
		vec2 d = p - pit_at[i].xy;
		float along = abs(dot(d, pit_at[i].zw));
		float across = abs(d.x * pit_at[i].w - d.y * pit_at[i].z);
		if (along < pit_size[i].x && across < pit_size[i].y + wider && (!roofed || along > pit_size[i].z)) return true;
	}
	return false;
}

// Down there the ground itself stands between the high cameras and the rider.
bool dug(vec3 w, vec2 px) {
	return iso_focus.y < -0.6 && w.y > iso_focus.y + 0.6 && in_bubble(w, px, -1.5);
}
