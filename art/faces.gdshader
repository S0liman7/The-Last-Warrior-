shader_type canvas_item;
render_mode unshaded;
// A figure on the painted scroll (ui/faces_page.gd).
//   0  never met: a black shape, as people tell it
//   1  met: a drawing in ink
//   2  beaten: in all its colours; "soak" is how far they have run into the drawing (0..1)
uniform int state : hint_range(0, 2) = 2;
uniform float soak : hint_range(0.0, 1.0) = 1.0;
// The size of the picture in its own dots.
uniform vec2 dots = vec2(100.0);
uniform vec4 ink : source_color = vec4(0.15, 0.13, 0.16, 1.0);
uniform vec4 paper : source_color = vec4(0.89, 0.84, 0.7, 1.0);

float chance(vec2 at) { return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 seen = texture(TEXTURE, UV);
	vec2 dot_at = floor(UV * dots);
	float light = dot(seen.rgb, vec3(0.3, 0.59, 0.11));
	// Four strengths of ink; where two of them meet, every second dot belongs to the other.
	float step_at = clamp(light * 1.25, 0.0, 1.0) * 3.0;
	float tone = floor(step_at + mod(dot_at.x + dot_at.y, 2.0) * 0.5) / 3.0;
	vec3 drawn = mix(ink.rgb, paper.rgb, min(tone, 1.0) * 0.94);
	vec3 shape = ink.rgb + 0.035 * step(0.82, chance(floor(dot_at / 2.0)));
	vec3 colour = seen.rgb;
	if (state == 0) colour = shape;
	else if (state == 1) colour = drawn;
	else if (soak < 1.0) {
		// The colours begin in the middle and run outwards along the fibres of the paper.
		float far = length((UV - vec2(0.5, 0.45)) * dots) / (length(dots) * 0.56);
		float edge = far + (chance(floor(dot_at / 3.0)) - 0.5) * 0.22;
		if (edge > soak * 1.15) colour = drawn;
		else if (edge > soak * 1.15 - 0.05) colour = mix(drawn, colour, 0.5);
	}
	COLOR = vec4(colour, seen.a) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
