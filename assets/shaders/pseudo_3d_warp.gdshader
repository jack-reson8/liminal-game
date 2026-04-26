shader_type canvas_item;

uniform float perspective : hint_range(0.0, 2.0) = 1.0;
uniform float tilt : hint_range(-1.0, 1.0) = 0.5;
uniform float curve : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	vec2 uv = SCREEN_UV;
	
	// 中心对齐
	uv = uv * 2.0 - 1.0;
	
	// 透视计算：越往下看起来越近（大），越往上越远（小）
	float z = 1.0 + uv.y * tilt * 0.5;
	uv.x /= mix(1.0, z, perspective);
	
	// 曲面扭曲（CRT 曲面效果）
	uv.y += uv.x * uv.x * curve * sign(tilt);
	uv.x += uv.y * uv.y * curve * sign(perspective);
	
	uv = uv * 0.5 + 0.5;
	
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 0.0);
	} else {
		COLOR = texture(screen_texture, uv);
		
		// 渐变暗角，增强纵深感
		float vignette = length(uv - 0.5);
		COLOR.rgb *= smoothstep(0.8, 0.2, vignette * (1.0 + tilt * 0.5));
	}
}
