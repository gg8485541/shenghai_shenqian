shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float clock_sec = 0.0;

varying vec4 v_col;
varying vec2 v_uv;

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
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = rot * p * 2.05 + vec2(13.1, 7.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	v_col = COLOR;
	v_uv = UV;
}

void fragment() {
	float mode = floor(v_uv.y * 0.5);
	float v = clamp(v_uv.y - mode * 2.0, 0.0, 1.0);
	float u = clamp(v_uv.x, 0.0, 1.0);
	float dist_c = abs(v - 0.5) * 2.0;
	float alpha = v_col.a;
	vec3 rgb = v_col.rgb;

	if (mode < 0.5) {
		// Mode 0: FLAME JET — domain-warped turbulent fire with rounded head and blackbody core.
		vec2 q = vec2(u * 4.2 - clock_sec * 11.5, (v - 0.5) * 3.2);
		float warp = fbm(q + vec2(0.0, clock_sec * 2.2));
		float n = fbm(q * 1.65 + vec2(warp * 1.4, (warp - 0.5) * 1.8));
		float nozzle = smoothstep(0.0, 0.055, u);
		float head = 1.0 - smoothstep(0.74, 1.0, u + (n - 0.48) * 0.24);
		float edge_erode = dist_c + (n - 0.46) * mix(0.32, 0.92, pow(u, 0.65));
		float body = (1.0 - smoothstep(0.14, 0.95, edge_erode)) * nozzle * head;
		float core = exp(-dist_c * dist_c * mix(7.0, 2.8, u)) * (0.65 + 0.55 * n) * nozzle * head;
		float heat = clamp(body * 0.72 + core * 0.85, 0.0, 1.25);
		vec3 deep_red = vec3(0.95, 0.16, 0.03);
		vec3 mid_org = vec3(1.0, 0.56, 0.10);
		vec3 hot_wht = vec3(1.0, 0.96, 0.76);
		vec3 fire_c = mix(deep_red, mid_org, smoothstep(0.12, 0.62, heat));
		fire_c = mix(fire_c, hot_wht, smoothstep(0.82, 1.25, heat) * (0.32 + 0.40 * n));
		rgb = fire_c * rgb;
		alpha *= clamp(body * 1.05 + core * 0.45, 0.0, 1.0);
	} else if (mode < 1.5) {
		// Mode 1: PLASMA RAIL BEAM — high-velocity striations, Gaussian white-hot core + ionized halo.
		float n_fast = fbm(vec2(u * 9.0 - clock_sec * 24.0, v * 4.5));
		float pulse = 0.82 + 0.18 * sin(u * 26.0 - clock_sec * 36.0);
		float ends = smoothstep(0.0, 0.04, u) * (1.0 - smoothstep(0.84, 1.0, u));
		float corona = exp(-dist_c * dist_c * 3.4) * (0.42 + 0.58 * n_fast);
		float mid_b = exp(-dist_c * dist_c * 13.0) * (0.78 + 0.22 * pulse);
		float core = exp(-dist_c * dist_c * 52.0);
		vec3 beam_c = rgb * (corona * 0.85 + mid_b * 1.15) + vec3(0.92, 0.99, 1.0) * core * 1.35;
		rgb = beam_c;
		alpha *= clamp((corona * 0.65 + mid_b * 0.90 + core) * ends, 0.0, 1.0);
	} else if (mode < 2.5) {
		// Mode 2: ELECTRIC BOLT / ARC — crackling plasma filament + secondary fork + electric mist.
		float env = sin(u * 3.14159265);
		float j1 = (fbm(vec2(u * 7.2 - clock_sec * 19.0, 1.3)) - 0.5) * 0.58 * env;
		float j2 = (fbm(vec2(u * 11.5 - clock_sec * 27.0, 5.9)) - 0.5) * 0.44 * env;
		float d1 = abs(v - 0.5 - j1);
		float d2 = abs(v - 0.5 + j2 * 0.8);
		float arc1 = exp(-d1 * 18.0);
		float arc2 = exp(-d2 * 24.0) * 0.62;
		float mist = exp(-dist_c * dist_c * 3.8) * 0.34 * env;
		float ends = smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.90, 1.0, u));
		float energy = (arc1 + arc2 + mist) * ends;
		rgb = mix(rgb, vec3(0.94, 0.99, 1.0), smoothstep(0.38, 0.92, arc1 + arc2));
		alpha *= clamp(energy * 1.15, 0.0, 1.0);
	} else if (mode < 3.5) {
		// Mode 3: AERODYNAMIC / SEISMIC / BRIAR FLOW — feathery directional streaks & glowing ridge.
		float n = fbm(vec2(u * 5.2 - clock_sec * 14.0, v * 5.0));
		float streak = smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.70, 1.0, u));
		float ridge = exp(-dist_c * dist_c * 6.5) * (0.45 + 0.75 * n);
		float wisp = (1.0 - smoothstep(0.20, 0.96, dist_c + (n - 0.5) * 0.85)) * 0.62;
		float energy = (ridge + wisp) * streak;
		rgb = mix(rgb, vec3(1.0, 0.96, 0.86), smoothstep(0.55, 1.05, ridge));
		alpha *= clamp(energy, 0.0, 1.0);
	} else if (mode < 4.5) {
		// Mode 4: ORGANIC BIO-SURGE / SIPHON — peristaltic pulse beads & soft living vein filament.
		vec2 q = vec2(u * 4.0 - clock_sec * 6.2, (v - 0.5) * 3.4);
		float warp = fbm(q + vec2(0.0, clock_sec * 1.4));
		float n = fbm(q * 1.5 + vec2(warp * 1.1, (warp - 0.5) * 1.3));
		float bead = exp(-pow(fract(u * 2.2 - clock_sec * 3.8) - 0.5, 2.0) * 18.0);
		float ends = smoothstep(0.0, 0.09, u) * (1.0 - smoothstep(0.82, 1.0, u));
		float vein = exp(-dist_c * dist_c * 5.2) * (0.52 + 0.48 * n + 0.55 * bead);
		float halo = exp(-dist_c * dist_c * 1.9) * (0.24 + 0.34 * n) * (0.7 + 0.3 * bead);
		float energy = (vein + halo) * ends;
		rgb = mix(rgb * 0.88, mix(rgb, vec3(1.0, 0.92, 0.88), 0.55), smoothstep(0.45, 1.05, vein));
		alpha *= clamp(energy * 1.08, 0.0, 1.0);
	} else {
		// Mode 5: drifting translucent folds with a broken, warm selvedge.
		float y = v * 2.0 - 1.0;
		vec2 q = vec2(u * 5.5 - clock_sec * 2.2, y * 2.1);
		float warp = fbm(q + vec2(0.0, clock_sec * 0.46));
		float grain = fbm(q * vec2(1.6, 3.4) + vec2(0.0, warp * 2.1));
		float fold = y + (warp - 0.5) * 0.86 + 0.12 * sin(11.0*u + clock_sec * 3.2);
		float gleam = exp(-fold * fold * 115.0) * smoothstep(0.28, 0.68, grain);
		float inner = exp(-fold * fold * 7.0);
		float gauze = exp(-y*y*2.5) * smoothstep(0.18, 0.82, grain);
		float ends = smoothstep(0.0, 0.19, u) * (1.0 - smoothstep(0.78, 1.0, u));
		rgb = mix(rgb, vec3(0.68,1.0,0.78), inner * 0.52);
		rgb = mix(rgb, vec3(1.0,0.92,0.60), gleam);
		alpha *= ends * (1.0-smoothstep(0.72,1.0,abs(y))) * (0.51*gauze + 0.40*inner + 0.82*gleam);
	}

	COLOR = vec4(rgb, clamp(alpha, 0.0, 1.0));
}
