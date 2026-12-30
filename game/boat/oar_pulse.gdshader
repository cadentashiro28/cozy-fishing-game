shader_type spatial;
// A soft light that runs along an oar from the blade to the hands, with a tail behind it.
render_mode unshaded, shadows_disabled;

uniform float place = 1.25;  // Metres along the oar. The hands are at about -0.36.
uniform float strength = 0.0;
uniform vec3 color : source_color = vec3(1.0);
uniform float reach_ahead = 0.1;
uniform float tail = 0.2;

varying float along;

void vertex() {
	along = VERTEX.x;
}

void fragment() {
	float away = along - place;
	float width = away > 0.0 ? tail : reach_ahead;
	ALBEDO = color;
	ALPHA = strength * exp(-away * away / (width * width));
}
