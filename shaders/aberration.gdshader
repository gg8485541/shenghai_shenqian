shader_type canvas_item;
render_mode blend_mix;

// 2D 活体禁忌畸变着色器（100% 兼容 Godot 4.4 gl_compatibility）
// 功能：噪声遮罩血肉侵蚀 + 模糊融化蠕动血肉（blur_flesh）+ 高压猩红脉动 + 统一手绘墨线边缘融合
uniform float corruption : hint_range(0.0, 1.0) = 0.0;
uniform float blur_flesh : hint_range(0.0, 1.0) = 0.0;
uniform float pressure : hint_range(0.0, 1.0) = 0.0;
uniform float pulse_speed = 2.6;
uniform float time_override = -1.0;
uniform float mild_gore = 0.0;
uniform float rim_ink : hint_range(0.0, 1.0) = 0.55;
// 角色提亮：暗部提升 + 曝光 + 左上暖色轮廓光，让暗色工装在高饱和场景里仍读得清
uniform float shadow_lift : hint_range(0.0, 1.0) = 0.16;
uniform float exposure : hint_range(0.5, 2.0) = 1.06;
uniform float rim_light : hint_range(0.0, 1.5) = 0.55;
uniform vec3 rim_color = vec3(1.0, 0.84, 0.58);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 rot = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.05 + vec2(11.3, 7.1);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	float t = (time_override >= 0.0) ? time_override : TIME;
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 uv = UV;

	// 有机噪声场：驱动血肉侵蚀边界、皮下蠕动与模糊肉团口袋
	vec2 flow = vec2(sin(t * 0.65) * 0.28, -t * 0.14);
	float n_macro = fbm(uv * 9.5 + flow);
	float n_detail = fbm(uv * 24.0 - flow * 1.4);
	float field = n_macro * 0.68 + n_detail * 0.32;

	// 腐化强度阈值与边界渗血带
	float thresh = mix(1.06, 0.24, corruption);
	float flesh_mask = smoothstep(thresh - 0.09, thresh + 0.11, field) * step(0.005, corruption);
	float seam_band = smoothstep(thresh - 0.14, thresh, field) * (1.0 - smoothstep(thresh, thresh + 0.10, field)) * step(0.005, corruption);

	// 1. 皮下蠕动 UV 偏移（仅作用于腐化与模糊血肉区域）
	float pulse = 0.5 + 0.5 * sin(t * pulse_speed + uv.y * 18.0 + n_macro * 6.0);
	float warp_amp = (0.0022 * corruption + 0.0034 * blur_flesh) * (0.45 + 0.55 * flesh_mask) * (1.0 + 0.45 * pressure);
	vec2 warp_dir = vec2(n_detail - 0.5, sin(t * pulse_speed * 0.8 + uv.x * 22.0 + n_macro * 5.0) * 0.5);
	vec2 wuv = clamp(uv + warp_dir * warp_amp, vec2(0.001), vec2(0.999));

	vec4 base_col = texture(TEXTURE, wuv);

	// 2. 模糊恐怖血肉（在局部腐化口袋内执行 9 点有机涂抹 + 微弱红紫错位）
	vec4 col = base_col;
	float blur_amt = blur_flesh * smoothstep(0.15, 0.85, flesh_mask + 0.28 * blur_flesh);
	if (blur_amt > 0.01 && base_col.a > 0.01) {
		float rad = mix(1.4, 5.2, blur_amt) * (1.0 + 0.22 * pulse);
		vec4 acc = base_col * 0.24;
		float wsum = 0.24;
		vec2 offs[8] = vec2[8](
			vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0),
			vec2(0.707, 0.707), vec2(-0.707, 0.707), vec2(0.707, -0.707), vec2(-0.707, -0.707)
		);
		for (int i = 0; i < 8; i++) {
			vec2 jitter = vec2(sin(float(i) * 2.1 + t * 2.2), cos(float(i) * 1.7 - t * 1.9)) * 0.28;
			vec2 suv = clamp(wuv + (offs[i] + jitter) * px * rad, vec2(0.001), vec2(0.999));
			vec4 s = texture(TEXTURE, suv);
			float w = (i < 4) ? 0.11 : 0.08;
			acc += s * w;
			wsum += w;
		}
		vec4 blurred = acc / wsum;
		// 微妙色差（暗红向一侧渗出，增强不可名状失焦肉感）
		float r_shift = texture(TEXTURE, clamp(wuv + vec2(px.x * rad * 0.75, 0.0), vec2(0.001), vec2(0.999))).r;
		blurred.r = mix(blurred.r, max(blurred.r, r_shift), 0.42 * blur_amt);
		col = mix(base_col, blurred, clamp(blur_amt * 0.88, 0.0, 0.88));
	}

	// 3. 血肉材质侵蚀（保留原图明暗体积 luma，叠加湿润肌束与脉动高光）
	if (col.a > 0.01 && corruption > 0.005) {
		float luma = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		float fiber = sin((uv.x * 65.0 + uv.y * 42.0) + n_macro * 11.0) * 0.5 + 0.5;
		float wet_spec = smoothstep(0.68, 0.94, n_detail * 0.65 + fiber * 0.35) * (0.35 + 0.35 * pulse);

		vec3 meat_dark = (mild_gore > 0.5) ? vec3(0.06, 0.24, 0.28) : vec3(0.22, 0.03, 0.05);
		vec3 meat_mid  = (mild_gore > 0.5) ? vec3(0.16, 0.56, 0.58) : vec3(0.56, 0.10, 0.13);
		vec3 meat_hi   = (mild_gore > 0.5) ? vec3(0.68, 0.94, 0.86) : vec3(0.88, 0.32, 0.28);
		vec3 seam_glow = (mild_gore > 0.5) ? vec3(0.45, 0.95, 0.88) : vec3(0.98, 0.20, 0.18);

		vec3 flesh_rgb = mix(meat_dark, meat_mid, clamp(luma * 1.15 + fiber * 0.25, 0.0, 1.0));
		flesh_rgb = mix(flesh_rgb, meat_hi, wet_spec * (0.42 + 0.35 * pressure));

		float erode = flesh_mask * clamp(corruption * 0.82, 0.0, 0.84);
		col.rgb = mix(col.rgb, flesh_rgb, erode);
		// 侵蚀边缘渗血/高压脉动线
		col.rgb += seam_glow * seam_band * (0.24 + 0.34 * pulse + 0.32 * pressure) * corruption;
		// 整体轻度暗红氛围融合（保持主剪影清晰不糊）
		vec3 tint_env = (mild_gore > 0.5) ? vec3(0.84, 0.98, 0.96) : vec3(1.04, 0.86, 0.84);
		col.rgb = mix(col.rgb, col.rgb * tint_env, corruption * 0.35);
	}

	// 4. 统一暗褐手绘墨线边缘（#241318），消除跨器官拼贴色差
	if (col.a > 0.01) {
		vec3 c = clamp(col.rgb, 0.0, 1.0);
		c = mix(c, sqrt(c), shadow_lift) * exposure;
		if (rim_light > 0.005) {
			float a_ul = texture(TEXTURE, clamp(wuv + vec2(-px.x, -px.y) * 5.0, vec2(0.0), vec2(1.0))).a;
			float edge = clamp(col.a - a_ul, 0.0, 1.0);
			c += rim_color * edge * rim_light * 0.5;
		}
		col.rgb = c;
	}
	if (rim_ink > 0.01 && col.a < 0.85) {
		float a_max = 0.0;
		a_max = max(a_max, texture(TEXTURE, clamp(wuv + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		a_max = max(a_max, texture(TEXTURE, clamp(wuv - vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		a_max = max(a_max, texture(TEXTURE, clamp(wuv + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).a);
		a_max = max(a_max, texture(TEXTURE, clamp(wuv - vec2(0.0, px.y), vec2(0.0), vec2(1.0))).a);
		float outline = clamp(a_max - col.a, 0.0, 1.0) * rim_ink;
		if (outline > 0.02) {
			vec3 ink_col = vec3(0.141, 0.075, 0.094);
			col.rgb = mix(col.rgb, ink_col, outline / max(col.a + outline, 0.001));
			col.a = max(col.a, outline * 0.92);
		}
	}

	COLOR = col * COLOR;
}
