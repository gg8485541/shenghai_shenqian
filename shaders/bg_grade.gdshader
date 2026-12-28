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
uniform bool grade = true;
uniform int landscape = 0; // 1 峡谷菜单，2 泄压肉渠，3 通用三层战斗舞台（骨钟/菌塔），4 炼血熔炉
uniform sampler2D canal_reference : source_color, filter_linear_mipmap, repeat_disable;
uniform float motion_time;

void vertex() {
	v_modulate = COLOR;
}

// 浅角度透视。三个平面绕中景会聚，留出采样余量，避免转到边缘时拉伸。
vec2 project_plane(vec2 uv, float depth) {
	vec2 p = uv - 0.5;
	float perspective = dot(p, parallax * vec2(0.014, 0.008));
	return 0.5 + p * (0.954 + perspective) + depth * parallax * vec2(0.017, 0.013);
}

vec3 valley(sampler2D far_plane, vec2 uv) {
	vec3 color = texture(far_plane, project_plane(uv, -0.72)).rgb;
	vec2 mid = project_plane(uv, 0.12);
	vec4 rig = texture(middle, mid);
	// 远端骨架、缆线与山谷薄雾衔接。保留悬舱及绞盘的轮廓。
	float mist = smoothstep(0.21, 0.36, mid.y) * (1.0 - smoothstep(0.55, 0.57, mid.x));
	mist *= 1.0 - smoothstep(0.34, 0.385, mid.y);
	rig.a *= (1.0 - mist) * smoothstep(0.38, 0.45, mid.x);
	rig.a *= 1.0 - smoothstep(0.40, 0.53, mid.y) * (1.0 - smoothstep(0.70, 0.73, mid.x));
	color = mix(color, rig.rgb, rig.a);
	vec2 p = project_plane(uv, 1.0);
	// 围巾的结和双脚固定，风沿两条飘带从肩头传到末端。
	float tail = smoothstep(0.838, 0.985, p.x);
	float cloth = smoothstep(0.50, 0.55, p.y) * (1.0 - smoothstep(0.72, 0.745, p.y));
	float wave = motion_time * 3.5 - (p.x - 0.84) * 35.0;
	p.y += tail * cloth * (0.012 * sin(wave) + 0.004 * sin(wave * 1.7 + p.y * 14.0));
	float diver = smoothstep(0.75, 0.79, p.x) * (1.0 - smoothstep(0.86, 0.90, p.x));
	p.y += 0.0028 * diver * (1.0 - smoothstep(0.52, 0.80, p.y)) * sin(motion_time * 2.25);
	vec4 frame = texture(foreground, p);
	return mix(color, frame.rgb, frame.a);
}

vec3 aqueduct(sampler2D far_plane, vec2 uv) {
	vec3 color = texture(far_plane, project_plane(uv, -0.9)).rgb;
	vec2 p = project_plane(uv, 0.16);
	// 分离图把瀑布中段、右侧拱骨底部截断。以中景坐标从原景接回瀑布落点和岩台。
	float left = 1.0 - smoothstep(0.40, 0.52, p.x);
	float right = smoothstep(0.60, 0.69, p.x);
	float join = max(left * smoothstep(0.23, 0.35, p.y), right * smoothstep(0.15, 0.27, p.y));
	join *= 1.0 - smoothstep(0.56, 0.675, p.y);
	float water = max(1.0 - smoothstep(0.024, 0.046, abs(p.x - 0.166)),
					  1.0 - smoothstep(0.023, 0.044, abs(p.x - 0.392)));
	water *= smoothstep(0.28, 0.48, p.y) * (1.0 - smoothstep(0.55, 0.635, p.y));
	p.y += water * 0.004 * sin(p.y * 90.0 - motion_time * 6.0 + p.x * 38.0);
	vec4 ribs = texture(middle, p);
	color = mix(color, ribs.rgb, ribs.a * (1.0 - smoothstep(0.51, 0.645, p.y)));
	color = mix(color, texture(canal_reference, p).rgb, join);
	// 架空藤蔓随镜头走，落脚面保持在战斗坐标系。
	vec2 front = mix(project_plane(uv, 1.0), uv, smoothstep(0.50, 0.65, uv.y));
	vec4 bridge = texture(foreground, front);
	return mix(color, bridge.rgb, bridge.a);
}

vec3 stage_depth(sampler2D far_plane, vec2 uv, bool furnace_flow) {
	vec3 color = texture(far_plane, project_plane(uv, -0.82)).rgb;
	vec2 mid_uv = project_plane(uv, 0.14);
	if (furnace_flow) {
		float flow_x = smoothstep(0.35, 0.40, mid_uv.x) * (1.0 - smoothstep(0.60, 0.65, mid_uv.x));
		float flow_y = smoothstep(0.48, 0.54, mid_uv.y) * (1.0 - smoothstep(0.68, 0.74, mid_uv.y));
		mid_uv.y += flow_x * flow_y * 0.0028 * sin(mid_uv.y * 85.0 - motion_time * 5.2 + mid_uv.x * 32.0);
	}
	vec4 mid = texture(middle, mid_uv);
	color = mix(color, mid.rgb, mid.a);
	// 上方拱柱与菌伞随镜头视差移动，底部战斗平台保持锚定。
	vec2 front_uv = mix(project_plane(uv, 0.92), uv, smoothstep(0.62, 0.75, uv.y));
	vec4 front = texture(foreground, front_uv);
	return mix(color, front.rgb, front.a);
}

vec3 grade_color(vec3 c, vec2 uv) {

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
	float band = smoothstep(0.16, 0.46, uv.y) * smoothstep(0.76, 0.52, uv.y);
	c = mix(c, haze_color, band * haze_strength);

	// 6. 顶部 HUD 护眼压暗 + 柔和四周暗角
	float top_mask = smoothstep(0.18, 0.0, uv.y) * top_hud_dim;
	vec2 d = (uv - vec2(0.5, 0.52)) * vec2(1.15, 1.0);
	float vig = smoothstep(0.38, 0.88, length(d)) * vignette;
	c *= clamp(1.0 - top_mask - vig, 0.35, 1.0);

	return clamp(c, 0.0, 1.0);
}

void fragment() {
	vec4 col;
	if (landscape == 1) {
		col = vec4(valley(TEXTURE, UV), 1.0);
	} else if (landscape == 2) {
		col = vec4(aqueduct(TEXTURE, UV), 1.0);
	} else if (landscape == 3) {
		col = vec4(stage_depth(TEXTURE, UV, false), 1.0);
	} else if (landscape == 4) {
		col = vec4(stage_depth(TEXTURE, UV, true), 1.0);
	} else if (layered) {
		vec2 uv = (UV - 0.5) * 0.985 + 0.5;
		vec2 travel = parallax * vec2(0.006, 0.003);
		vec4 heart = texture(middle, uv);
		vec4 frame = texture(foreground, uv - travel * 0.65);
		col = texture(TEXTURE, uv + travel);
		col.rgb = mix(col.rgb, heart.rgb, heart.a);
		col.rgb = mix(col.rgb, frame.rgb, frame.a);
	} else {
		col = texture(TEXTURE, UV);
	}
	if (grade) {
		col.rgb = grade_color(clamp(col.rgb, 0.0, 1.0), UV);
	}
	COLOR = col * v_modulate;
}
