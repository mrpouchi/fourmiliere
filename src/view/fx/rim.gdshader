shader_type spatial;
// The hot outline that marks everything hostile in flight: the same mesh, swollen, seen from inside.
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform float thickness = 0.12;

vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }

void vertex() {
	VERTEX += NORMAL * thickness * COLOR.a;
}

void fragment() {
	ALBEDO = lin(COLOR.rgb) * 1.25;
}
