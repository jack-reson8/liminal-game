shader_type canvas_item;

uniform float dot_size : hint_range(1.0, 10.0) = 4.0;
uniform vec4 bg_color : source_color = vec4(0.95, 0.95, 0.9, 1.0); // 泛黄纸张底色
uniform float contrast : hint_range(0.5, 3.0) = 1.5;
uniform float jitter_speed : hint_range(0.0, 20.0) = 8.0;
uniform float jitter_amount : hint_range(0.0, 0.05) = 0.005;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_nearest;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// 手绘抖动 (Boil effect)
	float time_step = floor(TIME * jitter_speed);
	vec2 jitter = vec2(
		rand(UV + time_step) * 2.0 - 1.0,
		rand(UV + time_step + 123.4) * 2.0 - 1.0
	) * jitter_amount;
	
	vec2 uv = SCREEN_UV + jitter;
	vec4 tex_color = texture(screen_texture, uv);
	
	// 计算亮度用于生成网点
	float luminance = dot(tex_color.rgb, vec3(0.299, 0.587, 0.114));
	luminance = (luminance - 0.5) * contrast + 0.5;
	luminance = clamp(luminance, 0.0, 1.0);
	
	// 半调网点计算
	vec2 screen_pos = FRAGCOORD.xy;
	// 旋转网点 45 度
	float angle = 0.785398;
	float s = sin(angle), c = cos(angle);
	vec2 rot_pos = vec2(
		screen_pos.x * c - screen_pos.y * s,
		screen_pos.x * s + screen_pos.y * c
	);
	
	vec2 grid_uv = fract(rot_pos / dot_size) * 2.0 - 1.0;
	float dist = length(grid_uv);
	
	// 半径与亮度成反比：越亮网点越小
	float radius = (1.0 - luminance) * 1.2; 
	float aa = 0.15; // 边缘抗锯齿
	float dot_mask = smoothstep(radius + aa, radius - aa, dist);
	
	// 提取原图的饱和色彩，忽略暗部（用黑色网点替代）
	vec3 color_pass = tex_color.rgb;
	// 强化颜色使其变成纯色块
	color_pass = floor(color_pass * 4.0) / 4.0;
	
	// 最终合成：底纸色 -> 叠加高纯度颜色 -> 叠加黑色网点
	vec3 final_color = mix(bg_color.rgb, color_pass, step(0.1, luminance)); // 亮度极低的纯黑不管
	final_color = mix(final_color, vec3(0.08, 0.05, 0.1), dot_mask); // 叠加黑色网点
	
	// 极暗的区域直接涂黑（粗勾线）
	if (luminance < 0.15) {
		final_color = vec3(0.05, 0.03, 0.08);
	}
	
	COLOR = vec4(final_color, 1.0);
}
