shader_type canvas_item;
// One-colour copies of a sprite: the afterimages of the ronin's fast moves. The colour drawn with
// replaces the sprite's own; `detail` keeps a little of its light and dark, so folds still read.
uniform float detail : hint_range(0.0, 1.0) = 0.4;
varying vec4 paint;

void vertex() {
	paint = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float light = dot(base.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(paint.rgb * mix(1.0, 0.5 + light * 0.8, detail), base.a * paint.a);
}
