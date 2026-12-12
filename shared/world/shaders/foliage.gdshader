// Opaque trees and shrubs share one surface per model. The red channel stores
// light under the boughs. Alpha distinguishes leaves (1) from bark (0).
shader_type spatial;

#include "res://shared/world/shaders/noise.gdshaderinc"
#include "res://shared/world/shaders/leaves.gdshaderinc"

uniform sampler2D bark_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 leaf_color : source_color = vec3(0.19, 0.385, 0.21);
uniform vec3 leaf_light_color : source_color = vec3(0.565, 0.714, 0.30);
uniform vec3 accent_color : source_color = vec3(0.78, 0.68, 0.255);
uniform float accent_share : hint_range(0.0, 1.0) = 0.07;
uniform vec3 depth_color : source_color = vec3(0.08, 0.21, 0.165);
uniform float leaf_size : hint_range(0.04, 0.3) = 0.115;
uniform float roughness : hint_range(0.0, 1.0) = 0.87;

varying flat float variety;

void vertex() {
	// A fixed tint and grain offset for each tree. No time-dependent displacement.
	variety = fract(dot(MODEL_MATRIX[3].xz, vec2(0.293, 0.671)));
	UV += vec2(variety, -variety);
}

void fragment() {
	float light = COLOR.r * 1.5;
	if (COLOR.a < 0.5) {
		vec3 bark = texture(bark_detail, UV).rgb;
		vec3 color = mix(vec3(0.175, 0.077, 0.033), vec3(0.043, 0.021, 0.019), bark.r);
		ALBEDO = color * (0.64 + 0.63 * bark.g) * light;
	} else {
		// UVs follow the sculpted crown. One leaf sample uses both packed maps.
		Leaves leaves = leaves_at(UV * 3.4 / leaf_size, leaf_color, leaf_light_color,
				accent_color, accent_share, depth_color);
		float sun = smoothstep(0.47, 1.38, light);
		vec3 broad = mix(leaf_color, leaf_light_color, 0.12 + 0.72 * sun);
		vec3 tint = mix(broad, leaves.color, 0.39);
		tint *= mix(vec3(0.84, 0.97, 1.075), vec3(1.14, 1.04, 0.86), variety);
		ALBEDO = tint * light;
		AO = mix(0.67, 1.0, leaves.light * leaves.covered);
	}
	ROUGHNESS = roughness;
}
