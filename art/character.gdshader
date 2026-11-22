shader_type canvas_item;
// The shared character material, used by the Old Ronin's sprite and by every pixel figure
// (guardians, mini-bosses, enemies).
//  - flash:    the white damage flash (any colour; pixels under 90% opacity, such as ground
//              shadows and smoke, are left alone).
//  - dissolve: the death dissolve, in 2 px cells that burn away from the top down, with a
//              glowing edge in the character's colour.
//  - rim_light (sprites only): light from the top-left of the SCREEN. The first pixel inside the
//              outline on the upper-left side is lit and the one on the lower-right side is
//              shaded, so the light stays top-left when the sprite is mirrored.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dissolve_color : source_color = vec4(1.0, 0.82, 0.62, 1.0);
uniform float dissolve_cell = 2.0;
uniform float figure_height = 60.0;
uniform bool rim_light = false;
// 1.0 when the sprite is drawn as authored (facing right), -1.0 when mirrored.
uniform float facing = 1.0;
uniform float light_strength : hint_range(0.0, 1.0) = 0.24;
uniform float shade_strength : hint_range(0.0, 1.0) = 0.2;

varying vec2 local_position;

void vertex() {
	local_position = VERTEX;
}

float cell_noise(vec2 point) {
	vec2 cell = floor(point / dissolve_cell);
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

// True for the first pixel inside the outline, given the opacity one and two steps away: one step
// is opaque (the outline), two are not (outside the figure).
bool edge_pixel(float one_step, float two_steps) {
	return one_step > 0.5 && two_steps < 0.5;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	vec3 rgb = base.rgb;
	float alpha = base.a;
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
	if (flash > 0.0 && alpha > 0.9) {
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
