shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
uniform float amount;

float hash12(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float field(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash12(i), hash12(i+vec2(1.,0.)), f.x),
			   mix(hash12(i+vec2(0.,1.)), hash12(i+vec2(1.)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV-.5)*2.15;
	float t = seconds;
	float r = length(p);
	vec2 q = p*3.2+vec2(.12*t,.73*t);
	float n = field(q) + .35*field(q*2.2 - vec2(.5*t,0.));
	float rim = .962 + .035*(n-.67);
	float periphery = smoothstep(.58,.94,r);
	float glass = smoothstep(.65,.97,r) * (.31+.16*n);
	float vein = abs(sin(16.*r - 6.*n + t*2.8 + 1.9*field(q*3.5)));
	float lace = (1.-smoothstep(.02,.18,vein))*periphery;
	float edge = 1.-smoothstep(.003,.016,abs(r-rim));
	float cut = smoothstep(.02,.2,amount+.18*n-.17);
	float gate = (1.-smoothstep(rim,rim+.008,r))*cut;
	vec3 pigment = mix(vec3(.12,.055,.3),vec3(.48,.29,.93),periphery);
	vec3 lum = mix(pigment,vec3(.66,.93,1.),min(1.,edge+.64*lace));
	COLOR = vec4(lum, amount*gate*min(.94, glass+.42*lace+.53*edge));
}
