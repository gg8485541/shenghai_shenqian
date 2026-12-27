shader_type canvas_item;
render_mode blend_mix;

// 统一场景背景调色与前景分离着色器（Godot 4.4 gl_compatibility）
uniform float exposure : hint_range(0.3, 2.0) = 1.0;
uniform float shadow_lift : hint_range(0.0, 0.5) = 0.12;
uniform float contrast : hint_range(0.5, 1.5) = 1.0;
uniform float saturation : hint_range(0.0, 1.5) = 0.85;
uniform vec3 shadow_tint = vec3(0.055, 0.085, 0.115);
uniform vec3 highlight_tint = vec3(1.03, 0.99, 0.93);
uniform vec3 haze_color = vec3(0.10, 0.15, 0.19);
uniform float haze_strength : hint_range(0.0, 0.6) = 0.16;
uniform float vignette : hint_range(0.0, 0.8) = 0.26;
uniform float top_hud_dim : hint_range(0.0, 0.7) = 0.22;

varying vec4 v_modulate;
uniform bool layered = false;
uniform sampler2D middle : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D foreground : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 parallax;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (layered) {
		vec2 uv = (UV - 0.5) * 0.985 + 0.5;
		vec2 travel = parallax * vec2(0.006, 0.003);
		vec4 heart = texture(middle, uv);
		vec4 frame = texture(foreground, uv - travel * 0.65);
		col.rgb = mix(texture(TEXTURE, uv + travel).rgb, heart.rgb, heart.a);
		col.rgb = mix(col.rgb, frame.rgb, frame.a);
	}
	vec3 c = clamp(col.rgb, 0.0, 1.0);

	// 1. 柔和暗部抬升 + 曝光 + 温和对比度
	c = mix(c, sqrt(c), shadow_lift) * exposure;
	c = (c - 0.35) * contrast + 0.35;
	c = clamp(c, 0.0, 1.35);

	// 2. 软高光滚降，防止肉渠瀑布与熔炉火口过曝抢前景
	c = c / (1.0 + 0.22 * max(c - 0.65, vec3(0.0)));

	// 3. 饱和度归一，让主角与战斗特效保有最高视觉权重
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, saturation);

	// 4. 统一世界观冷暗部/微暖铜高光分离调色
	float sh_w = smoothstep(0.45, 0.0, luma);
	float hi_w = smoothstep(0.40, 0.92, luma);
	c = mix(c, max(c, shadow_tint), sh_w * 0.45);
	c *= mix(vec3(1.0), highlight_tint, hi_w * 0.65);

	// 5. 战斗中景空气透视雾（软化角色身后背景细节，保持地面与顶部建筑锐利）
	float band = smoothstep(0.16, 0.46, UV.y) * smoothstep(0.76, 0.52, UV.y);
	c = mix(c, haze_color, band * haze_strength);

	// 6. 顶部 HUD 护眼压暗 + 柔和四周暗角
	float top_mask = smoothstep(0.18, 0.0, UV.y) * top_hud_dim;
	vec2 d = (UV - vec2(0.5, 0.52)) * vec2(1.15, 1.0);
	float vig = smoothstep(0.38, 0.88, length(d)) * vignette;
	c *= clamp(1.0 - top_mask - vig, 0.35, 1.0);

	COLOR = vec4(clamp(c, 0.0, 1.0), col.a) * v_modulate;
}
