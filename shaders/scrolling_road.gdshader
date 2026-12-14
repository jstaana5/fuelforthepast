shader_type spatial;
// Asphalt with a dashed centre line and solid edge lines that scroll toward
// the camera (+Z), so a parked car looks like it is driving forward.

uniform float speed = 15.0;
uniform float road_center_x = -1.8;
uniform float road_width = 7.2;
uniform float dash_length = 3.0;
uniform float dash_gap = 6.0;
uniform vec3 asphalt_color : source_color = vec3(0.27, 0.23, 0.21);
uniform vec3 center_line_color : source_color = vec3(0.96, 0.76, 0.32);
uniform vec3 edge_line_color : source_color = vec3(0.93, 0.88, 0.78);

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float along = world_position.z - TIME * speed;
	float across = world_position.x - road_center_x;
	vec3 color = asphalt_color;
	// Fine grain so the surface reads as moving asphalt.
	vec2 cell = floor(vec2(across, along) * 10.0);
	float grain = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
	color *= 0.9 + grain * 0.16;
	float period = dash_length + dash_gap;
	float dash = step(fract(along / period), dash_length / period);
	if (abs(across) < 0.07) {
		color = mix(color, center_line_color, dash);
	}
	if (abs(abs(across) - (road_width * 0.5 - 0.3)) < 0.07) {
		color = edge_line_color;
	}
	ALBEDO = color;
	ROUGHNESS = 0.9;
}
