shader_type spatial;
// A distant tree: one flat picture that always turns to face the camera.
// Custom data says which picture: x is the side, y is the kind of tree.
render_mode world_vertex_coords, cull_disabled, shadows_disabled;

#include "plant_look.gdshaderinc"

uniform vec2 cells = vec2(4.0, 3.0);
uniform vec2 size = vec2(4.0, 8.0);
uniform float sunk = 0.35;

varying vec2 inside;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float scale = length(MODEL_MATRIX[1].xyz);
	vec3 toward = normalize(vec3(CAMERA_POSITION_WORLD.x - root.x, 0.0, CAMERA_POSITION_WORLD.z - root.z));
	vec3 right = cross(vec3(0.0, 1.0, 0.0), toward);
	vec2 at = vec2(UV.x - 0.5, 1.0 - UV.y);
	VERTEX = root + (right * at.x * size.x + vec3(0.0, at.y * size.y - sunk, 0.0)) * scale;
	// Light it as if it were round.
	soft_normal = (VIEW_MATRIX * vec4(normalize(right * at.x * 2.6 + toward * 0.55 + vec3(0.0, 0.45, 0.0)), 0.0)).xyz;
	away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	inside = UV;
	UV = (UV + INSTANCE_CUSTOM.xy) / cells;
}

void fragment() {
	vec4 picture = texture(atlas, UV);
	// Blurred copies of the picture mix in a little of its neighbours, so ignore the very edge.
	bool is_edge = any(greaterThan(abs(inside - 0.5), vec2(0.475)));
	if (is_edge || picture.a < 0.5 || is_faded(FRAGCOORD.xy)) {
		discard;
	}
	ALBEDO = plant_color(picture, COLOR.rgb) * 0.86;  // Matches the simple tree it takes over from.
	NORMAL = normalize(soft_normal);
	BACKLIGHT = ALBEDO * glow_through * picture.b;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
