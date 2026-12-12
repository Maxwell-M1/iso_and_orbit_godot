// The mesh carries the stain of each board and the finish of each face.
// RGB is square-root encoded to retain dark wood tones. Alpha is an ID in steps of 40/255.
shader_type spatial;

uniform sampler2D larch : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D plaster : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D granite : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float window_glow : hint_range(0.0, 4.0) = 1.15;
uniform float lantern_glow : hint_range(0.0, 8.0) = 4.0;

const int WOOD = 0;
const int PLASTER = 1;
const int GRANITE = 2;
const int SLATE = 3;
const int METAL = 4;
const int GLASS = 5;

varying flat int finish;

void vertex() {
	finish = int(round(COLOR.a * (255.0 / 40.0)));
}

// Reuse grain and relief from the world palette without tinting the house twice.
float grain(vec3 color, vec2 levels, vec2 contrast) {
	float value = dot(color, vec3(0.2126, 0.7152, 0.0722));
	return mix(contrast.x, contrast.y, clamp((value - levels.x) / (levels.y - levels.x), 0.0, 1.0));
}

void fragment() {
	vec3 tint = COLOR.rgb * COLOR.rgb;
	float detail = 1.0;
	ROUGHNESS = 0.86;
	if (finish == WOOD) {
		detail = grain(texture(larch, UV).rgb, vec2(0.063, 0.249), vec2(0.47, 1.61));
	} else if (finish == PLASTER) {
		detail = grain(texture(plaster, UV).rrr, vec2(0.02, 0.935), vec2(0.656, 1.314));
	} else if (finish == GRANITE) {
		detail = grain(texture(granite, UV).rgb, vec2(0.05, 0.426), vec2(0.45, 1.415));
	} else if (finish == SLATE) {
		detail = grain(texture(slate, UV).rgb, vec2(0.02, 0.31), vec2(0.58, 1.39));
	} else if (finish == METAL) {
		detail = grain(texture(metal, UV).rgb, vec2(0.30, 0.78), vec2(0.75, 1.22));
		METALLIC = 0.45;
		ROUGHNESS = 0.47;
	} else {
		ROUGHNESS = 0.29;
		EMISSION = tint * (finish == GLASS ? window_glow : lantern_glow);
	}
	ALBEDO = tint * detail;
}
