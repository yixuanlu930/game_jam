shader_type canvas_item;
render_mode unshaded;

uniform vec2 table_size = vec2(1180.0, 520.0);
uniform float board_scale = 1.0;
uniform vec2 addressee = vec2(0.0);
varying vec2 table_position;

void vertex() {
	table_position = VERTEX;
}

float line(float distance_from_line, float half_width) {
	return 1.0 - smoothstep(half_width, half_width + 0.85, abs(distance_from_line));
}

float disc(float radius, float distance_from_center) {
	return 1.0 - smoothstep(radius - 0.8, radius + 0.4, distance_from_center);
}

void fragment() {
	vec2 p = (table_position - table_size * 0.5) / board_scale;
	float radius = length(p);
	vec2 direction = p / max(radius, 0.01);
	float angle = atan(p.y, p.x + 0.0001);
	float grain = fract(52.982919 * fract(dot(floor(table_position), vec2(0.06711056, 0.00583715)))) - 0.5;

	// Moqueta de rombos alrededor de la mesa.
	vec2 tile = abs(mod(vec2(p.x + p.y, p.x - p.y) + 48.0, 96.0) - 48.0);
	float embroidery = max(line(tile.x, 0.35), line(tile.y, 0.35));
	float inner_stitch = max(line(tile.x - 4.0, 0.2), line(tile.y - 4.0, 0.2));
	vec3 floor_color = mix(vec3(0.112, 0.067, 0.089), vec3(0.185, 0.105, 0.122), embroidery * 0.38 + inner_stitch * 0.12);
	floor_color += grain * 0.017;
	float shade = 1.0 - smoothstep(239.0, 275.0, length(p - vec2(1.0, 8.0)));
	vec3 color = floor_color * (1.0 - 0.55 * shade);

	// Canto de nogal, aro acolchado y dos ribetes de latón.
	float wood_grain = sin(radius * 1.5 + 1.7 * sin(angle * 9.0) + 0.9 * sin(angle * 17.0));
	float rail_light = 0.5 + 0.5 * dot(direction, vec2(-0.48, -0.88));
	vec3 wood = mix(vec3(0.20, 0.10, 0.085), vec3(0.41, 0.235, 0.146), rail_light);
	wood += wood_grain * 0.021 + grain * 0.015;
	vec3 brass = mix(vec3(0.50, 0.335, 0.18), vec3(0.88, 0.73, 0.46), rail_light);
	color = mix(color, wood, disc(246.0, radius));
	color = mix(color, brass, line(radius - 243.0, 0.75));
	color = mix(color, vec3(0.089, 0.065, 0.057), disc(238.0, radius));
	float cushion = clamp(1.0 - abs(radius - 227.5) / 11.5, 0.0, 1.0);
	vec3 leather = mix(vec3(0.105, 0.096, 0.087), vec3(0.25, 0.203, 0.157), cushion * (0.35 + 0.65 * rail_light));
	color = mix(color, leather + grain * 0.027, disc(236.0, radius));
	color = mix(color, brass, line(radius - 217.5, 0.85));

	// Tapete circular iluminado desde la izquierda; la costura cambia en el puesto que recibe la palabra.
	float light = clamp(1.0 - length(p - vec2(-47.0, -63.0)) / 367.0, 0.0, 1.0);
	vec3 felt = mix(vec3(0.033, 0.158, 0.138), vec3(0.109, 0.343, 0.251), light);
	felt += grain * 0.027 + sin((p.x + p.y * 1.5) * 2.1) * 0.003;
	color = mix(color, felt, disc(215.5, radius));
	vec3 thread = vec3(0.62, 0.62, 0.394);
	float focus = smoothstep(0.87, 0.98, dot(direction, addressee));
	color = mix(color, mix(thread, brass, focus), line(radius - 199.0, 0.45) * (0.44 + 0.55 * focus));
	color = mix(color, thread, line(radius - 194.0, 0.30) * 0.26);
	vec2 seat_axis = abs(p.x) > abs(p.y) ? vec2(abs(p.x), p.y) : vec2(abs(p.y), p.x);
	float betting_spot = length((seat_axis - vec2(171.0, 0.0)) * vec2(1.0, 0.78));
	color = mix(color, mix(thread, brass, focus), line(betting_spot - 17.0, 0.45) * (0.38 + 0.5 * focus));
	color = mix(color, thread, line(betting_spot - 14.0, 0.15) * 0.23);

	// Pequeñas incrustaciones en el aro, orientadas hacia el eje de cada puesto.
	float sector = abs(fract(angle * 16.0 / TAU + 0.5) - 0.5) * TAU / 16.0;
	float rhombus = abs(radius - 227.0) / 4.1 + sector * 227.0 / 7.0;
	color = mix(color, brass, (1.0 - smoothstep(0.84, 1.05, rhombus)) * 0.85);

	// Medallón central que enmarca el busto del crupier.
	color = mix(color, vec3(0.07, 0.115, 0.091), disc(51.0, radius));
	color = mix(color, mix(vec3(0.58, 0.45, 0.26), vec3(1.0, 0.82, 0.47), focus), line(radius - 49.2, 0.95));
	color = mix(color, mix(vec3(0.15, 0.28, 0.22), vec3(0.44, 0.45, 0.30), light), disc(46.8, radius));
	COLOR = vec4(color, 1.0);
}
