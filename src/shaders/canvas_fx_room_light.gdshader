// canvas_fx_room_light — Fourmilière, written with Claude Code Game Studios.
// Dithered pools of light in a dark room: the queen's glow, the teal mushrooms, blasts.
// Drawn over the room; reads what was painted below it and darkens it in 5 dithered levels.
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

const float BAYER[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
// 5 brightness steps chosen with a 4x4 ordered-dither threshold
const float LEVEL[5] = float[](0.28, 0.46, 0.64, 0.82, 1.0);

void fragment() {
	vec4 c = texture(screen_tex, SCREEN_UV);
	vec2 p = floor(rect_origin + UV * rect_size);  // screen pixel, whatever the window scale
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
	ivec2 b = ivec2(mod(p, 4.0));
	float bay = (BAYER[b.y * 4 + b.x] + 0.5) / 16.0;
	int idx = clamp(int(floor((ambient + L) * 4.0 + bay - 0.5)), 0, 4);
	float f = LEVEL[idx];
	vec3 o;
	if (idx >= 2 && T > L * 0.55) {
		o = vec3(c.r * f * 0.8, c.g * f, min(1.0, c.b * f * 1.1 + 0.03));
	} else {
		o = vec3(c.r * f, c.g * f * 0.97, c.b * f * 0.9);
	}
	COLOR = vec4(o, 1.0);
}
