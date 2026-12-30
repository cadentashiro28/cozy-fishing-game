shader_type spatial;
// Trees, grass, and reeds up close, leaning in the wind.
render_mode world_vertex_coords, cull_disabled;

#include "plant_look.gdshaderinc"

uniform float sway = 0.012;  // Metres of lean at one metre up. Grows with height squared.
uniform float speed = 1.1;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float height = max(VERTEX.y - root.y, 0.0);
	// Gusts roll across the lake, so neighbours lean one after another.
	float gust = 0.6 + 0.4 * sin(TIME * 0.37 + root.x * 0.03 + root.z * 0.02);
	float rock = sin(TIME * speed + root.x * 0.31 + root.z * 0.23);
	float flutter = 0.3 * sin(TIME * speed * 2.7 + root.x * 1.7 + VERTEX.y * 0.8);
	float lean = sway * height * height * gust * (0.6 + rock + flutter);
	VERTEX.xz += vec2(0.9, 0.4) * lean;
	away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	soft_normal = (VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec4 picture = texture(atlas, UV);
	if (picture.a < 0.5 || (!IN_SHADOW_PASS && is_faded(FRAGCOORD.xy))) {
		discard;
	}
	ALBEDO = plant_color(picture, COLOR.rgb);
	NORMAL = normalize(soft_normal);  // The same from both sides, so the back of a branch is not lit wrongly.
	BACKLIGHT = ALBEDO * glow_through * picture.b;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
