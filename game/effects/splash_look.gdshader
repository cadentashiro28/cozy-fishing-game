shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
// Draws each bit of a splash as a flat picture facing the camera, whichever camera that is.

uniform sampler2D shapes : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D over_life : repeat_disable, filter_linear;
uniform float water_height = 0.0;
uniform float mist_strength = 0.42;

varying float solid;
varying float above_water;
varying float softness;

void vertex() {
	float mist = INSTANCE_CUSTOM.w;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 middle = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	vec2 moving = (VIEW_MATRIX * vec4(MODEL_MATRIX[2].xyz, 0.0)).xy;
	float pace = length(moving);
	// Drops stretch along the way they fly. Mist keeps its own slow turn.
	float turn = INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.y * 0.8;
	vec2 up = mist > 0.5 || pace < 0.01 ? vec2(cos(turn), sin(turn)) : moving / pace;
	float stretch = mist > 0.5 ? 1.0 : 1.0 + min(pace * 0.3, 1.2);
	vec2 corner = vec2(up.y, -up.x) * VERTEX.x + up * VERTEX.y * stretch;
	VERTEX = middle + vec3(corner * size, 0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	UV = (UV + vec2(INSTANCE_CUSTOM.x, mist)) / vec2(4.0, 2.0);

	solid = texture(over_life, vec2(INSTANCE_CUSTOM.y, 0.5)).b * mix(1.0, mist_strength, mist);
	solid *= smoothstep(0.25, 0.9, -middle.z);  // Never a white flash right in the player's face.
	above_water = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - water_height;
	softness = mix(0.03, 0.22, mist);
}

void fragment() {
	vec4 shape = texture(shapes, UV);
	ALBEDO = shape.rgb;
	// Soft edges where it meets the water. The usual way compares with the depth picture,
	// but see-through water is never in that picture.
	ALPHA = shape.a * solid * smoothstep(0.0, softness, above_water);
}
