shader_type spatial;
render_mode unshaded, fog_disabled;
// Signs floating over warehouses, garages, petrol stations and homes: as bright by night
// as by day and clear of the haze. Only their edges are darker, which gives them depth.
#include "res://shaders/linear.gdshaderinc"
uniform bool in_front = false;  // drawn over whatever stands in between, as the map icons are
varying float edge;

void vertex() {
	edge = NORMAL.z > 0.5 ? 1.0 : (NORMAL.y > 0.5 ? 0.85 : 0.6);
	if (in_front) {
		// moved towards the camera so that it looks the same but is nearer than any house
		vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		if (PROJECTION_MATRIX[3][3] == 0.0) {
			v *= 0.12;
		} else {
			v.z += 90.0;
		}
		VERTEX = (inverse(MODELVIEW_MATRIX) * vec4(v, 1.0)).xyz;
	}
}

void fragment() {
	ALBEDO = lin(COLOR.rgb * edge);
}
