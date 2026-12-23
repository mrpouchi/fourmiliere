shader_type canvas_item;
// Puts the 3D picture on screen: slide between two rooms, gentle contrast and grade, vignette,
// red edge when hurt, grey at death, black between floors.
uniform sampler2D picture : filter_linear, repeat_disable;
uniform sampler2D old_picture : filter_linear, repeat_disable;
uniform vec3 slide = vec3(0.0);   // direction x, y and progress 0..1; progress 0 = no slide
uniform float vignette = 0.5;
uniform vec4 edge : source_color = vec4(0.9, 0.08, 0.12, 0.0);
uniform float wash = 0.0;
uniform float black = 0.0;
uniform vec3 lift = vec3(0.010, 0.003, 0.018);
void fragment() {
	vec3 c;
	vec2 dir = slide.xy;
	if (dot(dir, dir) > 0.5) {
		vec2 from_old = UV + dir * slide.z;
		bool inside = all(greaterThanEqual(from_old, vec2(0.0))) && all(lessThanEqual(from_old, vec2(1.0)));
		c = inside ? texture(old_picture, from_old).rgb : texture(picture, from_old - dir).rgb;
	} else {
		c = texture(picture, UV).rgb;
	}
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.25) + lift * (1.0 - c);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.95, 0.88, 1.0), wash);
	vec2 q = (UV - 0.5) * vec2(1.0, 1.1);
	float v = dot(q, q);
	c *= 1.0 - vignette * smoothstep(0.1, 0.5, v);
	c = mix(c, edge.rgb, edge.a * smoothstep(0.06, 0.42, v));
	COLOR = vec4(c * (1.0 - black), 1.0);
}
