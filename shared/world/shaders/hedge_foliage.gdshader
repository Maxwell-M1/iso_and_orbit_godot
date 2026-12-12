// Trimmed maze hedges. The sections are 2 m high and 0.5 m deep, with a 25 cm grid on each BoxMesh.
// The existing rows form a rounded crown. The shared leaf maps supply the small details.
shader_type spatial;

#include "res://shared/world/shaders/noise.gdshaderinc"
#include "res://shared/world/shaders/leaves.gdshaderinc"

uniform vec3 leaf_color : source_color = vec3(0.12, 0.345, 0.255);
uniform vec3 leaf_light_color : source_color = vec3(0.48, 0.68, 0.245);
// Color of the gaps: the depth of the bush.
uniform vec3 depth_color : source_color = vec3(0.07, 0.22, 0.175);
// Leaf length, m.
uniform float leaf_size = 0.124;
// Unevenness: the largest vertex displacement, m.
uniform float lumpiness = 0.14;
uniform float roughness : hint_range(0.0, 1.0) = 0.75;

varying vec3 rest_position;
varying vec3 local_normal;
varying float growth;

void vertex() {
	rest_position = VERTEX;
	local_normal = NORMAL;
	// These sections run along local X. Each BoxMesh face occupies a third of the UV width.
	// Round the upper rows and the exposed ends using the existing vertices, including both copies of each seam.
	float edge = abs(fract(UV.x * 3.0 + 0.5) - 0.5);
	float end_cap = max(abs(NORMAL.x), 1.0 - step(0.003, edge));
	float side = clamp(VERTEX.z * 4.0, -1.0, 1.0);
	float height = VERTEX.y + 1.0;
	float crown = smoothstep(1.55, 2.0, height);
	float skirt = smoothstep(0.0, 0.45, height);
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 tuft = lumps(world, 0.78, 1.0);
	float fullness = value_noise(world.xz * 0.9 + vec2(5.0, 7.0));
	growth = clamp(height * 0.45 + tuft.y * 0.32 + (fullness - 0.5) * 0.36, 0.0, 1.0);

	// Let the leaves overlap slightly where a section meets the next one at a right angle.
	float spread = 0.075 + 0.065 * fullness;
	VERTEX.x += sign(VERTEX.x) * end_cap * (spread - 0.08 * abs(side) - 0.07 * crown) * skirt;
	VERTEX.z += side * ((spread - 0.055 * end_cap) * skirt - 0.12 * crown);
	VERTEX.y += crown * (0.08 - 0.155 * abs(side) - 0.12 * end_cap + (fullness - 0.5) * 0.32);
	VERTEX += tuft * lumpiness;
	vec3 brush = vec3(sign(VERTEX.x) * end_cap, crown, side * (1.0 - 0.24 * crown));
	NORMAL = normalize(mix(NORMAL, brush, 0.84 * skirt) + tuft * 0.38);
}

void fragment() {
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	vec3 lp = rest_position * scale;
	// The face is chosen by the dominant axis of the mesh normal; u and v are its coordinate axes.
	vec3 axis = abs(local_normal);
	bool top = axis.y > max(axis.x, axis.z);
	vec3 u = top || axis.z >= axis.x ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
	vec3 v = top ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0);
	vec2 p = vec2(dot(lp, u), dot(lp, v)) + (top ? vec2(13.1, 7.3) : vec2(0.0));

	// Shift the shared leaf pattern between sections and break up repeated clumps on the long walls.
	p += MODEL_MATRIX[3].xz + vec2(0.09, 0.15) * growth;
	Leaves leaves = leaves_at(p / leaf_size, leaf_color, leaf_light_color, vec3(0.82, 0.67, 0.19), 0.055, depth_color);
	// From afar a leaf is smaller than a couple of pixels: their average color replaces the leaves.
	vec2 q = p / leaf_size;
	float detail = 1.0 - smoothstep(0.35, 0.9, max(fwidth(q).x, fwidth(q).y));
	vec3 average = mix(leaf_color, leaf_light_color, 0.45) * mix(0.62, 1.05, leaves.clump) * 0.9;
	vec3 color = mix(average, leaves.color, detail);
	float tips = smoothstep(0.52, 1.12, growth + 0.34 * (leaves.clump - 0.5));
	color = mix(color, average, 0.18);
	color *= mix(vec3(0.51, 0.75, 0.98), vec3(1.58, 1.18, 0.78), tips);
	color *= mix(0.34, 1.0, smoothstep(0.0, 0.5, growth));

	ALBEDO = color;
	ROUGHNESS = roughness;
	AO = mix(1.0, mix(0.45, 1.0, leaves.covered * leaves.light), detail);
	vec3 u_view = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(u, 0.0))).xyz);
	vec3 v_view = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(v, 0.0))).xyz);
	NORMAL = normalize(NORMAL + 0.7 * detail * (leaves.tilt.x * u_view + leaves.tilt.y * v_view));
}
