shader_type spatial;
// Grass, sand, and lake bed. Height decides which, and the detail picture roughens the edges between them.
// ground_detail.png: red = grass blades, green = sand grains, blue = big soft patches.

uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bumps : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D shade : hint_default_white, filter_linear_mipmap;  // Baked around the foot of each tree.
uniform vec3 dark_grass : source_color;
uniform vec3 light_grass : source_color;
uniform vec3 dry_grass : source_color;
uniform vec3 sand : source_color;
uniform vec3 lake_bed : source_color;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 near = texture(detail, world.xz * 0.23).rgb;
	// The same picture, much larger and turned, hides that the small one repeats.
	vec3 far = texture(detail, mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * world.xz * 0.031).rgb;
	float patches = far.b;

	vec3 grass = mix(dark_grass, light_grass, clamp(patches * 1.6 - 0.35 + (near.b - 0.5) * 0.4, 0.0, 1.0));
	grass = mix(grass, dry_grass, smoothstep(0.55, 0.8, far.g * 0.5 + patches * 0.5) * 0.5);
	grass *= 0.62 + 0.62 * near.r;
	vec3 beach = sand * (0.74 + 0.4 * near.g) * mix(0.94, 1.05, patches);
	beach *= mix(0.72, 1.0, smoothstep(0.05, 0.32, world.y + (patches - 0.5) * 0.15));  // Wet sand.

	float edge = world.y + (patches - 0.5) * 0.7 + (near.r - 0.5) * 0.35;
	ALBEDO = mix(beach, grass, smoothstep(0.68, 0.86, edge));
	ALBEDO = mix(lake_bed, ALBEDO, smoothstep(-1.5, -0.7, world.y));
	NORMAL_MAP = texture(bumps, world.xz * 0.25).rgb;
	NORMAL_MAP_DEPTH = 0.7;
	AO = texture(shade, UV2).r;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = 1.0;
	SPECULAR = 0.2;
}
