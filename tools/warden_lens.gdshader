shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex: hint_screen_texture, repeat_disable, filter_linear;
uniform float focus;
uniform float tint;
uniform float power;
uniform vec2 strike;
uniform float age;
uniform bool short_flash = false;
void fragment() {
	vec2 uv = SCREEN_UV;
	float mask = smoothstep(.228,.32,uv.y)*(1.0-smoothstep(.73,.773,uv.y));
	vec2 d = (uv-strike)*vec2(1.7778,1.);
	float t = clamp(age/.54,0.,1.);
	float r = length(d);
	float ripple = (r-.29*sqrt(t))/.038;
	float wave = exp(-ripple*ripple)*(1.-t)*smoothstep(0.,.025,age);
	vec2 lens = uv - mask * d/(r+.01)*(.014*wave);
	vec3 base = texture(screen_tex,lens).rgb;
	float shade = dot(uv-vec2(.5,.51),uv-vec2(.5,.51));
	base *= 1.0-mask*shade*(focus*1.62+power);
	base *= vec3(1.)+mask*(mix(vec3(.075,-.026,-.082),vec3(-.11,.049,.073),tint))*focus;
	float hit = step(0.,age)*(1.-smoothstep(.02,.145,age));
	if (short_flash) {
		hit = step(0.,age)*(1.-smoothstep(.018,.033,age));
	}
	float flash = hit*exp(-r*r*8.);
	base += mask*(vec3(.25,.96,.86)*(.17*wave+.42*flash));
	COLOR=vec4(base,1.);
}
