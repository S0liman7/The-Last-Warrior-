shader_type canvas_item;
// The shared character material, used by the Old Ronin's sprite and by every pixel figure
// (guardians, mini-bosses, enemies).
//  - flash:    the white damage flash (any colour; pixels under 90% opacity, such as ground
//              shadows and smoke, are left alone).
//  - dissolve: the death dissolve, in 2 px cells that burn away from the top down, with a
//              glowing edge in the character's colour.
//  - rim_light (the ronin's sheets only): light from the top-left of the SCREEN. The first pixel inside the
//              outline on the upper-left side is lit and the one on the lower-right side is
//              shaded, so the light stays top-left when the sprite is mirrored.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_color : source_color = vec4(1.0, 0.82, 0.62, 1.0);
uniform float dissolve_cell = 2.0;
uniform float figure_height = 60.0;
//  - painted shading (drawn figures only): their triangles say in the UV which way the surface
//              faces (3 + facing). Light from the top-left then makes five tones of every colour,
//              mixed with the same 4 x 4 dots as the painted world, with folds or hairs in them.
uniform bool rim_light = false;
// 1.0 when the sprite is drawn as authored (facing right), -1.0 when mirrored.
uniform float facing = 1.0;
uniform float light_strength : hint_range(0.0, 1.0) = 0.24;
uniform float shade_strength : hint_range(0.0, 1.0) = 0.2;

// The colour of that light on the upper-left edge of each part, and how strong it is (alpha). The
// edge is a second copy of the part, one pixel aside (UV: 6 + facing).
uniform vec4 edge_light = vec4(1.0, 0.97, 0.9, 0.2);
uniform float grain = 0.7;
uniform float grain_length = 3.4;
//  - marks of the fight (bosses): `wear` runs from 0 (fresh) to 1 (at its last). One cut after the
//              other opens across the body, dirt and soot gather on it, and in its last stand
//              light in the boss's own colour leaks out of the cuts.
uniform float wear : hint_range(0.0, 1.0) = 0.0;
uniform float leaking : hint_range(0.0, 1.0) = 0.0;
uniform vec4 leak_color : source_color = vec4(1.0, 0.6, 0.3, 1.0);
uniform float figure_width = 30.0;
const int CUTS = 8;
const vec2 LIGHT_FROM = vec2(-0.6, -0.8);
const vec3 LIT = vec3(1.0, 0.95, 0.84);
const vec3 DIM = vec3(0.13, 0.08, 0.26);
const float DOTS[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};

varying vec2 local_position;
// Which way this place faces on the screen, whether it is a shaped part, and its pixel counted
// from the figure's own place (so that the dots walk with the figure).
varying vec2 facing_way;
varying float shaped;
varying float edge;
varying vec2 pixel_at;

void vertex() {
	local_position = VERTEX;
	shaped = UV.x > 1.5 ? 1.0 : 0.0;
	// A copy of the shape that makes the outline (-6 + how far it is shifted).
	if (UV.x < -2.0) {
		local_position -= UV + vec2(6.0);
	}
	edge = UV.x > 4.5 ? 1.0 : 0.0;
	facing_way = mat2(MODEL_MATRIX[0].xy, MODEL_MATRIX[1].xy) * (UV - vec2(3.0 + 3.0 * edge));
	pixel_at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - MODEL_MATRIX[3].xy;
}

float cell_noise(vec2 point) {
	vec2 cell = floor(point / dissolve_cell);
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

float corner_noise(vec2 corner) {
	return fract(sin(dot(corner, vec2(41.31, 289.17))) * 9973.137);
}

// Long soft marks that run down the figure: folds, hairs, scratches (0..1).
float folds(vec2 at) {
	vec2 place = vec2(at.x * 0.31 + at.y * 0.06, at.y * 0.31 / grain_length);
	vec2 cell = floor(place);
	vec2 inside = fract(place);
	inside = inside * inside * (3.0 - 2.0 * inside);
	return mix(mix(corner_noise(cell), corner_noise(cell + vec2(1.0, 0.0)), inside.x),
		mix(corner_noise(cell + vec2(0.0, 1.0)), corner_noise(cell + vec2(1.0, 1.0)), inside.x), inside.y);
}

// How deep this place is cut: 1 in a cut, 0.5 on its lower lip, where the light catches, 0 beside it.
float cut_at(vec2 at) {
	float deepest = 0.0;
	float reach = clamp(figure_height * 0.15, 6.0, 18.0);
	float width = clamp(figure_height * 0.0085, 0.55, 1.3);
	float most = clamp(2.0 + figure_height / 20.0, 4.0, float(CUTS));
	for (int k = 0; k < CUTS; k++) {
		float n = float(k);
		float open = clamp((wear * (most + 1.0) - n - 0.7) * 3.0, 0.0, 1.0);
		if (open <= 0.0 || n >= most) {
			break;
		}
		vec2 middle = vec2((corner_noise(vec2(n + 1.0, 3.0)) - 0.5) * figure_width * 0.75, -figure_height * mix(0.22, 0.64, fract(n * 0.38 + 0.2)));
		float turn = (mod(n, 2.0) < 0.5 ? 0.75 : 2.3) + (corner_noise(vec2(n + 1.0, 11.0)) - 0.5) * 0.7;
		vec2 along = vec2(cos(turn), sin(turn));
		vec2 from = at - middle;
		float far = dot(from, along) / (reach * open);
		if (abs(far) < 1.0) {
			float off = dot(from, vec2(-along.y, along.x)) + sin(far * 5.0 + n) * 0.8;
			float thick = (1.0 - far * far) * width;
			if (abs(off) < thick) {
				deepest = 1.0;
			} else if (off > 0.0 && off < thick + 0.9) {
				deepest = max(deepest, 0.5);
			}
		}
	}
	return deepest;
}

vec3 mark(vec3 colour, vec2 at, float beat) {
	// Dirt and soot first, in patches that grow.
	ivec2 dot_at = ivec2(mod(floor(pixel_at), 4.0));
	if (folds(at * 0.8 + vec2(31.0, 7.0)) + DOTS[dot_at.y * 4 + dot_at.x] / 60.0 > 1.08 - wear * 0.5) {
		colour *= 0.76;
	}
	float deep = cut_at(at);
	if (deep > 0.9) {
		return mix(colour * 0.22 + vec3(0.03, 0.01, 0.03), mix(leak_color.rgb, vec3(1.0, 0.96, 0.86), 0.25 + 0.3 * beat), leaking);
	}
	if (deep > 0.4) {
		return mix(mix(colour, LIT, 0.34), colour * 0.5, leaking);
	}
	return colour;
}

vec3 paint(vec3 colour) {
	ivec2 dot_at = ivec2(mod(floor(pixel_at), 4.0));
	float light = dot(facing_way, LIGHT_FROM) + (folds(local_position) - 0.5) * grain;
	float tone = clamp(floor(light * 2.5 + 0.45 + (DOTS[dot_at.y * 4 + dot_at.x] / 15.0 - 0.5) * 0.8), -2.0, 2.0);
	// A little more colour than the flat fill had, so that the light does not wash it out.
	colour = max(mix(vec3(dot(colour, vec3(0.3, 0.59, 0.11))), colour, 1.1), vec3(0.0));
	if (tone > 0.0) {
		return mix(colour, LIT, 0.11 * tone);
	}
	return mix(colour * (1.0 + 0.17 * tone), DIM, -0.08 * tone);
}

// True for the first pixel inside the outline, given the opacity one and two steps away: one step
// is opaque (the outline), two are not (outside the figure).
bool edge_pixel(float one_step, float two_steps) {
	return one_step > 0.5 && two_steps < 0.5;
}

void fragment() {
	// COLOR holds the colour of the picture already. A painted thing in a figure's hands is shown as it
	// was painted; the ronin's sheets were made for the deeper colours of taking it twice.
	vec4 base = rim_light ? texture(TEXTURE, UV) * COLOR : COLOR;
	vec3 rgb = base.rgb;
	float alpha = base.a;
	if (shaped > 0.5) {
		rgb = paint(mix(rgb, edge_light.rgb, edge * edge_light.a));
		if (wear > 0.02) {
			rgb = mark(rgb, floor(local_position) + 0.5, 0.5 + 0.5 * sin(TIME * 7.0));
		}
	}
	if (rim_light && alpha > 0.5 && wear > 0.02) {
		rgb = mark(rgb, floor(vec2(local_position.x * facing, local_position.y)) + 0.5, 0.5 + 0.5 * sin(TIME * 7.0));
	}
	if (rim_light && alpha > 0.5) {
		// Toward the light: screen-left (texture -x as authored, +x when mirrored) and up.
		vec2 left = vec2(-facing * TEXTURE_PIXEL_SIZE.x, 0.0);
		vec2 up = vec2(0.0, -TEXTURE_PIXEL_SIZE.y);
		bool lit = edge_pixel(texture(TEXTURE, UV + left).a, texture(TEXTURE, UV + 2.0 * left).a)
			|| edge_pixel(texture(TEXTURE, UV + up).a, texture(TEXTURE, UV + 2.0 * up).a);
		bool shaded = edge_pixel(texture(TEXTURE, UV - left).a, texture(TEXTURE, UV - 2.0 * left).a)
			|| edge_pixel(texture(TEXTURE, UV - up).a, texture(TEXTURE, UV - 2.0 * up).a);
		if (lit) {
			rgb = mix(rgb, vec3(1.0, 0.97, 0.9), light_strength);
		} else if (shaded) {
			rgb *= 1.0 - shade_strength;
		}
	}
	if (flash > 0.0 && (alpha > 0.9 || shaped > 0.5)) {
		rgb = mix(rgb, flash_color.rgb, flash);
	}
	if (dissolve > 0.0) {
		// The top of the figure goes first; the noise breaks the line into pixel cells.
		float height = clamp(-local_position.y / max(figure_height, 1.0), 0.0, 1.0);
		float noise = cell_noise(local_position) * 0.7 + (1.0 - height) * 0.3;
		float cut = dissolve * 1.08;
		if (noise < cut - 0.07) {
			alpha = 0.0;
		} else if (noise < cut) {
			rgb = dissolve_color.rgb;
		}
	}
	COLOR = vec4(rgb, alpha);
}
