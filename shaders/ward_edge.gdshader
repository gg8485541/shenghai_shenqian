shader_type canvas_item;
render_mode unshaded, blend_mix;

// Local coordinates keep the original front guard at radius 1.
uniform float clock_sec;
uniform float guard;
uniform vec4 tone : source_color;
void fragment() {
	vec2 p = (UV - 0.5) * 2.46;
	float angle = atan(p.y, p.x);
	float d = length(p) - 1.0;
	float mask = 1.0 - smoothstep(0.75, 1.03, abs(angle));
	float patina = 0.78 + 0.22 * sin(angle*32.0 + 5.0*sin(angle*6.0 + clock_sec));
	float glint = exp(-65.0 * pow(abs(angle - 0.83*sin(clock_sec*2.2)), 2.0));
	float wave = exp(-95.0 * pow(abs(abs(angle) - (1.0-guard)*1.14),2.0)) * guard;
	float fringe = exp(-abs(d + 0.039) * 17.0);
	float stripe = exp(-abs(d-0.007)*88.0);
	float a = mask * ((0.14*patina + 0.46*wave) * fringe + (glint*0.65+wave)*stripe);
	float t = clock_sec;
	float curl = sin(5.*angle + 1.6*t + .6*sin(3.*angle - t));
	float crest = sin(9.*angle - 1.9*t + curl);
	float edge = d - .082 - .018*curl - .012*crest;
	float lace = exp(-abs(edge+.048+.028*crest)*95.);
	float opening = smoothstep(-.87,.38,sin(6.*angle+t+curl));
	float thread = exp(-abs(edge)*118.);
	float film = smoothstep(-.23,-.024,edge)*(1.-smoothstep(-.018,.0,edge));
	float shell = (.15+.57*opening)*thread + .33*opening*lace + film*(.10+.08*crest);
	vec3 base = mix(tone.rgb*.73,vec3(.89,.96,1.),clamp(thread*.7+glint*mask+wave,0.,1.));
	COLOR = vec4(base, min(.86,a+shell));
}
