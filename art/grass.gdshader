shader_type canvas_item;
// Grass and marsh reeds bending with the wind: the higher a point stands above the ground line
// (y = 0), the further it moves. The room sends the wind and the clock every frame.
uniform float air = 0.0;   // px/s, negative blows to the left
uniform float clock = 0.0; // seconds
uniform vec3 walker = vec3(-99999.0, 0.0, 0.0); // where the ronin's feet are (px), how hard he treads

void vertex() {
	float height = max(0.0, -VERTEX.y);
	// A gust is a slow wave running over the field; on top of it every blade trembles.
	float gust = 0.6 + 0.4 * sin(VERTEX.x * 0.012 - sign(air) * clock * 1.6);
	float tremble = 0.09 * sin(VERTEX.x * 0.9 + clock * 5.0);
	// Under his feet it parts to both sides.
	vec2 here = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	float away = here.x - walker.x;
	float parted = sign(away) * exp(-pow(away / 17.0, 2.0)) * walker.z * (1.0 - smoothstep(14.0, 40.0, abs(here.y + height - walker.y)));
	VERTEX.x += height * (clamp(air * 0.009, -1.1, 1.1) * gust + tremble + parted);
}
