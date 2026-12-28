shader_type spatial;
render_mode cull_disabled;

// Wave formula must match water_waves.gd.
uniform float wave_time = 0.0;
uniform vec3 deep_color : source_color = vec3(0.10, 0.45, 0.58);
uniform vec3 bright_color : source_color = vec3(0.45, 0.80, 0.84);

varying float wave;
varying vec3 world_position;

// Small drifting flecks, so the player can feel the boat's speed.
float fleck(vec2 p) {
	vec2 cell = floor(p);
	vec2 inside = fract(p) - 0.5;
	float pick = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5);
	vec2 offset = vec2(fract(pick * 17.0), fract(pick * 53.0)) * 0.5 - 0.25;
	vec2 shape = (inside - offset) * vec2(1.0, 3.5);
	float twinkle = 0.6 + 0.4 * sin(wave_time * 1.5 + pick * 40.0);
	return step(0.55, pick) * (1.0 - smoothstep(0.10, 0.14, length(shape))) * twinkle;
}

void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wave = 0.05 * sin(p.x * 0.35 + wave_time * 0.9)
		+ 0.04 * sin(p.z * 0.5 - wave_time * 1.1 + p.x * 0.15)
		+ 0.02 * sin((p.x + p.z) * 0.9 + wave_time * 1.7);
	VERTEX.y += wave;
	world_position = p;
}

void fragment() {
	// Flat facets for the low-poly look.
	vec3 facet = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = facet;
	float glance = pow(1.0 - clamp(dot(facet, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep_color, bright_color, clamp(glance * 0.7 + wave * 2.0 + 0.12, 0.0, 1.0));
	float near = 1.0 - smoothstep(15.0, 45.0, length(VERTEX));
	ALBEDO = mix(ALBEDO, vec3(0.92, 1.0, 1.0), fleck(world_position.xz * 0.7 + vec2(wave_time * 0.05, 0.0)) * near * 0.6);
	ALPHA = mix(0.72, 0.97, glance);
	ROUGHNESS = 0.25;
	SPECULAR = 0.5;
}
