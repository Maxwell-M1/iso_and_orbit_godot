// Thin water over a rock lip. Falling highlights follow gravity; on the flatter
// parts of the stream the same highlights spread across the surface.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D noise_texture : filter_linear_mipmap, repeat_enable;
uniform vec4 water_color : source_color = vec4(0.32, 0.55, 0.55, 1.0);
uniform vec4 glint_color : source_color = vec4(0.77, 0.87, 0.82, 1.0);
uniform float flow_speed : hint_range(0.0, 2.0) = 0.6;

varying vec3 world_position;
varying float upward;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	upward = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL).y);
}

void fragment() {
	float time = TIME * flow_speed;
	vec2 falling_uv = vec2((world_position.x + world_position.z) * 2.2, world_position.y + time);
	vec2 surface_uv = world_position.xz * 1.2 - vec2(time * 0.26, time * 0.13);
	float falling = texture(noise_texture, falling_uv).r;
	float surface = texture(noise_texture, surface_uv).r;
	float glint = smoothstep(0.33, 0.70, mix(falling, surface, smoothstep(0.35, 0.85, upward)));
	float edge = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	ALBEDO = mix(water_color.rgb, glint_color.rgb, glint * 0.70 + edge * 0.28);
	ROUGHNESS = mix(0.16, 0.06, glint);
	SPECULAR = 0.62;
	ALPHA = 0.48 + 0.24 * glint + 0.18 * edge;
}
