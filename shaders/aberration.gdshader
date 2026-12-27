shader_type canvas_item;
render_mode blend_mix;

// 保留原色和轮廓，活体变化由器官挂点独立绘制。
uniform float rim_ink : hint_range(0.0, 1.0) = 0.55;
// 角色提亮：暗部提升 + 曝光 + 左上暖色轮廓光，让暗色工装在高饱和场景里仍读得清
uniform float shadow_lift : hint_range(0.0, 1.0) = 0.04;
uniform float exposure : hint_range(0.5, 2.0) = 1.0;
uniform float rim_light : hint_range(0.0, 1.5) = 0.28;
uniform vec3 rim_color = vec3(1.0, 0.84, 0.58);

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec4 col = texture(TEXTURE, UV);
	// 统一暗褐手绘墨线边缘（#241318），消除跨器官拼贴色差
	if (col.a > 0.01) {
		vec3 c = clamp(col.rgb, 0.0, 1.0);
		c = mix(c, sqrt(c), shadow_lift) * exposure;
		if (rim_light > 0.005) {
			float a_ul = texture(TEXTURE, clamp(UV + vec2(-px.x, -px.y) * 5.0, vec2(0.0), vec2(1.0))).a;
			float edge = clamp(col.a - a_ul, 0.0, 1.0);
			c += rim_color * edge * rim_light * 0.5;
		}
		col.rgb = c;
	}
	if (rim_ink > 0.01 && col.a < 0.85) {
		float a_max = 0.0;
		a_max = max(a_max, texture(TEXTURE, clamp(UV + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		a_max = max(a_max, texture(TEXTURE, clamp(UV - vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).a);
		a_max = max(a_max, texture(TEXTURE, clamp(UV + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).a);
		a_max = max(a_max, texture(TEXTURE, clamp(UV - vec2(0.0, px.y), vec2(0.0), vec2(1.0))).a);
		float outline = clamp(a_max - col.a, 0.0, 1.0) * rim_ink;
		if (outline > 0.02) {
			vec3 ink_col = vec3(0.141, 0.075, 0.094);
			col.rgb = mix(col.rgb, ink_col, outline / max(col.a + outline, 0.001));
			col.a = max(col.a, outline * 0.92);
		}
	}

	COLOR = col * v_modulate;
}
