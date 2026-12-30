// Shared by every plant: near trees, distant trees, grass, and reeds.
// The atlas holds no colors. See bake_plant_textures.gd for what each channel means.

uniform sampler2D atlas : filter_linear_mipmap, repeat_enable;
uniform vec3 dark_leaf : source_color = vec3(0.16, 0.36, 0.22);
uniform vec3 light_leaf : source_color = vec3(0.50, 0.72, 0.36);
uniform vec3 bark : source_color = vec3(0.52, 0.36, 0.24);
uniform float glow_through = 0.35;  // Sunlight shining through leaves from behind.

// Distances in metres over which this shape fades in, then out again. Neighbouring levels of
// detail use the same numbers and the same dots, so together they always cover every pixel once.
uniform vec2 fade_in = vec2(-2.0, -1.0);
uniform vec2 fade_out = vec2(9998.0, 9999.0);

varying float away;
varying vec3 soft_normal;

bool is_faded(vec2 pixel) {
	float dots = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return dots >= smoothstep(fade_in.x, fade_in.y, away) || dots < smoothstep(fade_out.x, fade_out.y, away);
}

vec3 plant_color(vec4 picture, vec3 tint) {
	return mix(bark * (0.7 + 0.5 * picture.g), mix(dark_leaf, light_leaf, picture.g), picture.b) * picture.r * tint;
}
