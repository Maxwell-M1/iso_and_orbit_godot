shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;

uniform vec4 highlight_color : source_color = vec4(1.0, 0.88, 0.52, 1.0);
uniform float rim_power : hint_range(0.5, 8.0) = 2.4;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.72;
uniform float fill_strength : hint_range(0.0, 0.5) = 0.12;

void fragment() {
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	ALBEDO = highlight_color.rgb;
	ALPHA = clamp(fill_strength + fresnel * rim_strength, 0.0, 1.0) * highlight_color.a;
}
