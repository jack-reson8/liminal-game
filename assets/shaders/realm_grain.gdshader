shader_type canvas_item;

uniform float grain_strength : hint_range(0.0, 0.5) = 0.08;
uniform float scan_strength : hint_range(0.0, 1.0) = 0.0;
uniform float hue_shift : hint_range(-1.0, 1.0) = 0.0;
uniform float rgb_shift : hint_range(0.0, 0.01) = 0.0;

vec3 hue_rotate(vec3 col, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec3(
		col.r * (0.299 + 0.701*c + 0.168*s) + col.g * (0.587 - 0.587*c + 0.330*s) + col.b * (0.114 - 0.114*c - 0.497*s),
		col.r * (0.299 - 0.299*c - 0.328*s) + col.g * (0.587 + 0.413*c + 0.035*s) + col.b * (0.114 - 0.114*c + 0.292*s),
		col.r * (0.299 - 0.300*c + 1.250*s) + col.g * (0.587 - 0.588*c - 1.050*s) + col.b * (0.114 + 0.886*c - 0.203*s)
	);
}

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float r = texture(TEXTURE, uv + vec2(rgb_shift, 0.0)).r;
	float g = texture(TEXTURE, uv).g;
	float b = texture(TEXTURE, uv - vec2(rgb_shift, 0.0)).b;
	vec4 col = vec4(r, g, b, texture(TEXTURE, uv).a);

	// Hue shift
	col.rgb = hue_rotate(col.rgb, hue_shift * 3.14159);

	// Grain
	float noise = rand(uv * 1000.0 + TIME * 30.0) * 2.0 - 1.0;
	col.rgb += noise * grain_strength;

	// Scanlines
	float scan = sin(uv.y * SCREEN_PIXEL_SIZE.y * 1000.0 * 3.14159) * 0.5 + 0.5;
	col.rgb *= mix(1.0, scan, scan_strength * 0.3);

	COLOR = col;
}
