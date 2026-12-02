shader_type canvas_item;
render_mode unshaded;

float edge(float d, float r) {
	return 1.0 - smoothstep(r - 0.7, r + 0.7, d);
}

float thread(float d, float r) {
	return 1.0 - smoothstep(0.25, 1.20, abs(d - r));
}

void fragment() {
	vec2 pos = UV * vec2(1180.0, 446.0);
	vec2 p = pos - vec2(590.0, 223.0);
	vec2 end = vec2(clamp(p.x, -350.0, 350.0), 0.0);
	float radius = length(p - end);
	float grain = fract(52.982919 * fract(dot(floor(pos), vec2(0.06711056, 0.00583715)))) - 0.5;
	vec2 carpet_tile = abs(fract(vec2(pos.x + pos.y, pos.x - pos.y) / 51.0) - 0.5) * 51.0;
	float carpet_stitch = edge(min(carpet_tile.x, carpet_tile.y), 0.55);
	vec3 color = mix(vec3(0.103, 0.068, 0.084), vec3(0.149, 0.097, 0.118), carpet_stitch * 0.58);
	color *= 1.0 - 0.42 * edge(length(p - end - vec2(0.0, 6.0)), 186.0);

	vec2 normal = (p - end) / max(0.1, radius);
	float lit = 0.51 + 0.49 * dot(normal, vec2(-0.42, -0.90));
	vec3 brass = mix(vec3(0.44, 0.31, 0.18), vec3(0.85, 0.70, 0.45), lit);
	float figure = sin(2.2 * radius + 0.9 * sin(pos.x * 0.063 + pos.y * 0.046));
	color = mix(color, mix(vec3(0.20, 0.10, 0.095), vec3(0.41, 0.24, 0.16), lit) + 0.021 * figure, edge(radius, 181.0));
	color = mix(color, brass, thread(radius, 178.3));
	float crown = clamp(1.0 - abs(radius - 165.0) / 10.0, 0.0, 1.0);
	vec3 leather = mix(vec3(0.14, 0.085, 0.090), vec3(0.32, 0.20, 0.20), crown * (0.35 + 0.65 * lit));
	color = mix(color, leather, edge(radius, 174.0));
	color = mix(color, brass, thread(radius, 156.0));

	float lamp = clamp(1.0 - length((p - vec2(-105.0, -70.0)) * vec2(0.56, 0.93)) / 450.0, 0.0, 1.0);
	vec3 felt = mix(vec3(0.041, 0.17, 0.16), vec3(0.14, 0.34, 0.27), lamp);
	color = mix(color, felt, edge(radius, 153.5));
	color = mix(color, vec3(0.68, 0.66, 0.43), 0.45 * thread(radius, 137.0) + 0.22 * thread(radius, 132.5));
	if (abs(p.x) < 347.0) {
		float spacing = abs(fract((p.x + 45.0) / 90.0) - 0.5) * 90.0;
		float inlay = spacing / 6.0 + abs(abs(p.y) - 165.0) / 3.5;
		color = mix(color, brass, edge(inlay * 6.0, 6.0));
	}
	COLOR = vec4(color + grain * 0.021, 1.0);
}
