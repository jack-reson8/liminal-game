shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rgb_shift : hint_range(0.0, 0.02) = 0.005;
uniform float noise_amount : hint_range(0.0, 1.0) = 0.3;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float r = texture(TEXTURE, uv + vec2(rgb_shift * intensity, 0.0)).r;
	float g = texture(TEXTURE, uv).g;
	float b = texture(TEXTURE, uv - vec2(rgb_shift * intensity, 0.0)).b;

	vec4 base = vec4(r, g, b, texture(TEXTURE, uv).a);
	float noise = rand(uv + TIME) * noise_amount * intensity;
	COLOR = mix(base, flash_color, intensity * 0.7 + noise);
}
