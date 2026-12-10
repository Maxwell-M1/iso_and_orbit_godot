shader_type spatial;

// The shared larch grain runs along the hewn faces. The mesh marks weathering,
// exposed end grain and open checks in the red, green and blue vertex channels.
uniform sampler2D wood_grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 grey_shadow : source_color = vec4(0.302, 0.290, 0.271, 1.0);
uniform vec4 grey_mid : source_color = vec4(0.580, 0.541, 0.475, 1.0);
uniform vec4 grey_light : source_color = vec4(0.761, 0.722, 0.655, 1.0);
uniform vec4 heartwood : source_color = vec4(0.570, 0.460, 0.325, 1.0);
uniform vec4 sapwood : source_color = vec4(0.765, 0.650, 0.445, 1.0);
uniform vec4 split_shadow : source_color = vec4(0.235, 0.197, 0.148, 1.0);

void fragment() {
	vec3 grain = texture(wood_grain, UV).rgb;
	float value = dot(grain, vec3(0.2126, 0.7152, 0.0722));
	vec3 silver = mix(grey_shadow.rgb, grey_mid.rgb, smoothstep(0.025, 0.125, value));
	silver = mix(silver, grey_light.rgb, smoothstep(0.125, 0.33, value));
	vec3 wood = mix(grain, silver, COLOR.r);

	vec2 p = UV - vec2(0.39, 0.55);
	float phase = length(p * vec2(1.0, 0.91)) * 58.0 + 1.1 * sin(5.0 * p.y) + 5.0 * value;
	float rings = 0.5 + 0.5 * sin(phase) / (1.0 + fwidth(phase));
	vec3 end_grain = mix(heartwood.rgb, sapwood.rgb, 0.28 + 0.62 * rings);
	ALBEDO = mix(mix(wood, end_grain, COLOR.g), split_shadow.rgb, COLOR.b);
	ROUGHNESS = mix(0.88, 0.97, COLOR.b);
}
