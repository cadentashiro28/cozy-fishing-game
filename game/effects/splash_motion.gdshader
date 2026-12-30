shader_type particles;
// How splash drops and mist move. Drops fall. Mist slows down and drifts on baked curl noise.

uniform vec3 direction = vec3(0.0, 1.0, 0.0);
uniform float spread = 0.7;  // Radians either side of the direction.
uniform vec2 speed = vec2(1.0, 2.4);  // Slowest and fastest, in metres per second.
uniform vec2 size = vec2(1.0);  // Smallest and largest, compared with the usual size.
uniform float mist_share = 0.35;
uniform float drop_size = 0.075;  // Metres.
uniform float mist_size = 0.5;
uniform float swirl = 0.9;  // Metres per second.
// Over a bit's life: red is a drop's size, green is mist's size, blue is how solid it looks.
uniform sampler2D over_life : repeat_disable, filter_linear;
uniform sampler3D curl_noise : repeat_enable, filter_linear;

float random(inout uint seed) {
	seed = seed * 747796405u + 2891336453u;
	uint mixed = ((seed >> ((seed >> 28u) + 4u)) ^ seed) * 277803737u;
	return float((mixed >> 22u) ^ mixed) / 4294967295.0;
}

void start() {
	uint seed = NUMBER * 1973u + RANDOM_SEED * 9277u + 1u;
	random(seed);
	float mist = step(random(seed), mist_share);
	vec3 ahead = normalize(direction);
	vec3 side = normalize(cross(ahead, abs(ahead.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	float lean = spread * sqrt(random(seed));
	float around = TAU * random(seed);
	vec3 out_way = ahead * cos(lean) + (side * cos(around) + cross(ahead, side) * sin(around)) * sin(lean);
	if (RESTART_POSITION) {
		TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + (vec3(random(seed), 0.0, random(seed)) - vec3(0.5, 0.0, 0.5)) * 0.16;
	}
	if (RESTART_VELOCITY) {
		VELOCITY = out_way * mix(speed.x, speed.y, random(seed)) * mix(1.0, 0.7, mist);
	}
	USERDATA1.x = mix(size.x, size.y, random(seed)) * mix(drop_size, mist_size, mist);
	// Which picture, how far through its life, its turn, and whether it is mist.
	CUSTOM = vec4(floor(random(seed) * 3.999), 0.0, TAU * random(seed), mist);
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
	if (CUSTOM.y >= 1.0) {
		ACTIVE = false;
	}
	if (CUSTOM.w > 0.5) {
		vec3 flow = texture(curl_noise, TRANSFORM[3].xyz * 0.45 + vec3(0.0, TIME * 0.05, 0.0)).xyz * 2.0 - 1.0;
		VELOCITY = mix(VELOCITY, flow * swirl, 1.0 - exp(-3.5 * DELTA));
		VELOCITY.y -= 2.0 * DELTA;
	} else {
		VELOCITY.y -= 9.8 * DELTA;
	}
	vec3 now = texture(over_life, vec2(CUSTOM.y, 0.5)).rgb;
	float shown = USERDATA1.x * mix(now.r, now.g, CUSTOM.w);
	// The picture turns to face each camera when it is drawn, so its own turn is free to carry the velocity.
	TRANSFORM[0].xyz = vec3(shown, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, shown, 0.0);
	TRANSFORM[2].xyz = VELOCITY;
}
