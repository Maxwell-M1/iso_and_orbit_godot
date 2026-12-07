shader_type spatial;

#include "res://shared/world/shaders/triplanar.gdshaderinc"

uniform sampler2D stone_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// The shared boulder map stores surface slopes in RG and fissures in B.
uniform sampler2D stone_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tiles_per_meter : hint_range(0.1, 3.0) = 0.72;
uniform float relief_strength : hint_range(0.0, 1.0) = 0.18;

varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX;
	local_normal = NORMAL;
}

void fragment() {
	vec3 n = normalize(local_normal);
	// Limit cross-fading to the bevels so veins on adjacent faces stay distinct.
	vec3 weights = pow(abs(n), vec3(10.0));
	weights /= dot(weights, vec3(1.0));
	vec3 p = local_position * tiles_per_meter;
	vec3 pigment = vec3(0.0);
	vec3 slope = vec3(0.0);
	float fissures = 0.0;
	for (int axis = 0; axis < 3; axis++) {
		// Match the local axes of Godot's triplanar StandardMaterial3D.
		vec2 uv = axis == 0 ? -p.zy : (axis == 1 ? p.xz : vec2(p.x, -p.y));
		pigment += weights[axis] * texture(stone_albedo, uv, -0.35).rgb;
		vec3 relief = texture(stone_relief, triplanar_uv(local_position / 2.0, axis)).rgb;
		slope += weights[axis] * triplanar_gradient(relief.rg * 2.0 - 1.0, axis);
		fissures += weights[axis] * relief.b;
	}
	slope -= n * dot(n, slope);
	NORMAL = normalize(mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * (n - relief_strength * slope));
	ALBEDO = pigment * (1.0 - 0.13 * fissures);
	ROUGHNESS = 0.91;
}
