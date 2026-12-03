// canvas_fx_room_light — Fourmilière, written with Claude Code Game Studios.
// Soft pools of light in a dark room: the queen's glow, the teal mushrooms, blasts.
// Drawn over the room; reads what was painted below it and darkens it smoothly.
// Target: Mobile renderer (Mac, iPhone, iPad). Budget: one screen read and up to 32 light
// tests per pixel on a 304 x 176 rectangle. The branches are kept: the light loop is short
// and the teal tint needs a per-pixel choice.
shader_type canvas_item;

group_uniforms lighting;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec4 lights[32];      // x, y (viewport pixels), radius, intensity
uniform float teal[32];       // 1.0 for a mushroom light
uniform int count = 0;
uniform float ambient = 0.42;   // light left in the dark parts (config ambient_light)
uniform vec2 rect_origin = vec2(40.0, 40.0);  // where this rectangle sits on the 384 x 216 screen
uniform vec2 rect_size = vec2(304.0, 176.0);
group_uniforms;


void fragment() {
	vec4 c = texture(screen_tex, SCREEN_UV);
	vec2 p = rect_origin + UV * rect_size;  // screen pixel, whatever the window scale
	float L = 0.0;
	float T = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 d = p + 0.5 - lights[i].xy;
		float r2 = lights[i].z * lights[i].z;
		float d2 = dot(d, d);
		if (d2 < r2) {
			float v = lights[i].w * (1.0 - d2 / r2);
			L += v;
			T += v * teal[i];
		}
	}
	float lit = clamp(ambient + L, 0.0, 1.0);
	float f = mix(0.28, 1.0, smoothstep(0.0, 1.0, lit));  // smooth falloff, no dither
	vec3 o;
	if (lit > 0.5 && T > L * 0.55) {
		vec3 tealc = vec3(c.r * f * 0.8, c.g * f, min(1.0, c.b * f * 1.1 + 0.03));
		o = mix(c.rgb * f, tealc, 0.5);
	} else {
		o = vec3(c.r * f, c.g * f * 0.97, c.b * f * 0.9);
	}
	COLOR = vec4(o, 1.0);
}
