// Cut slate for the terrace, inclined slab and treads. All three use unsubdivided boxes.
shader_type spatial;

uniform sampler2D slate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D granite : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 patina : source_color = vec3(0.245, 0.383, 0.372);
uniform vec3 brass : source_color = vec3(0.816, 0.602, 0.325);

varying vec3 position_m;
varying flat vec3 half_size;
varying flat vec3 face;

void vertex() {
	vec3 scale_m = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	position_m = VERTEX * scale_m;
	half_size = abs(position_m);
	face = NORMAL;
}

float stripe(float distance_m, float width, float aa) {
	return 1.0 - smoothstep(width - aa, width + aa, abs(distance_m));
}

void fragment() {
	vec3 p = position_m;
	vec3 edge = max(half_size - abs(p), vec3(0.0));
	vec3 axis = abs(face);
	bool top = axis.y > 0.5;
	bool broad = min(half_size.x, half_size.z) > 2.0;
	bool tread = half_size.x < 0.35;
	vec2 plane = top ? p.xz : (axis.x > 0.5 ? p.zy : p.xy);
	// Offset neighbouring treads while keeping the scale of the grain in metres.
	vec2 stone_uv = plane + vec2(2.73, -1.34) * half_size.y;
	vec3 rock = texture(slate, stone_uv * 0.40).rgb;
	vec3 dust = texture(granite, stone_uv * 0.19 + vec2(0.24, 0.66)).rgb;
	float vein = dot(rock, vec3(0.21, 0.72, 0.07));
	float wear = dot(dust, vec3(0.21, 0.72, 0.07));
	float grain = clamp(0.64 + 1.48 * vein + 0.64 * wear, 0.61, 1.42);
	float aa = clamp(0.55 * length(fwidth(plane)), 0.001, 0.045);
	vec3 stone = mix(vec3(0.213, 0.235, 0.233), vec3(0.38, 0.34, 0.276), smoothstep(0.09, 0.36, wear));
	float trim = 0.0;
	float inlay = 0.0;
	float inset = 0.0;
	if (top) {
		float border = broad ? min(edge.x, edge.z) : edge.z;
		// A continuous border across the landing, ramp and steps. Each tread is a single piece.
		inlay = stripe(border - 0.18, 0.083, aa);
		trim = stripe(abs(border - 0.18) - 0.069, 0.013, aa);
		if (tread) {
			stone *= mix(1.27, 1.0, smoothstep(0.02, 0.08, half_size.x - p.x));
		}
		if (broad) {
			vec2 q = abs(p.xz);
			// Bow the sides of the lozenge outwards, keeping the tips on the axes.
			vec2 uv = q / vec2(1.18, 0.79);
			float d = uv.x + uv.y - 0.61 * uv.x * uv.y / max(uv.x + uv.y, 0.001);
			float rim = abs(d - 0.96);
			inlay = max(inlay, stripe(rim, 0.113, aa));
			trim = max(trim, stripe(rim - 0.096, 0.021, aa));
			// A small faceted insert echoes the crystal on the summit.
			float gem = uv.x + uv.y;
			inlay = max(inlay, 1.0 - smoothstep(0.55 - aa, 0.55 + aa, gem));
			trim = max(trim, stripe(gem - 0.55, 0.036, aa));
			trim = max(trim, 1.0 - smoothstep(0.23 - aa, 0.23 + aa, gem));
			vec2 seam = abs(q - 1.43);
			inset = stripe(min(seam.x, seam.y), 0.011, aa);
		}
	} else {
		float below = half_size.y - p.y;
		stone *= mix(0.59, 1.0, smoothstep(0.0, 0.16, p.y + half_size.y));
		if (broad) {
			stone *= mix(1.1, 0.7, smoothstep(0.19, 0.25, below));
			inlay = stripe(below - 0.285, 0.065, aa);
			trim = stripe(below - 0.257, 0.015, aa);
			inset = stripe(below - 0.19, 0.016, aa);
		} else {
			stone *= mix(1.21, 0.8, smoothstep(0.026, 0.085, below));
			inset = stripe(below - 0.151, 0.011, aa);
		}
	}
	vec3 color = mix(stone, patina, inlay);
	color = mix(color, brass, trim);
	// Round the visible edge without moving any walkable surface.
	vec3 bevel = (vec3(1.0) - smoothstep(vec3(0.0), vec3(0.042), edge)) * (vec3(1.0) - axis);
	vec3 n = face + sign(p) * bevel * 0.74;
	NORMAL = normalize(mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * n);
	ALBEDO = color * grain * (1.0 - inset * 0.51) * (1.0 + length(bevel) * 0.23);
	METALLIC = trim * 0.48;
	ROUGHNESS = mix(0.88, 0.47, trim);
}
