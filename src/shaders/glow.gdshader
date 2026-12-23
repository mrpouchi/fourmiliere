shader_type spatial;
// Additive light: halos, sparks, beams, telegraph edges. COLOR.rgb * COLOR.a is added to the picture.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled;
uniform sampler2D shape : filter_linear, repeat_disable;
uniform bool use_shape = true;
instance uniform vec4 tint = vec4(1.0);
vec3 lin(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
void fragment() {
	float s = use_shape ? texture(shape, UV).r : 1.0;
	ALBEDO = lin(COLOR.rgb) * tint.rgb * s * COLOR.a * tint.a;
}
