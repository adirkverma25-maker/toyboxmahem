shader_type spatial;
// Shallow stream: two drifting layers of ripples, darker in the middle, paler and lightly foamed at the banks.
uniform vec3 deep : source_color = vec3(.02, .27, .27);
uniform vec3 silt : source_color = vec3(.24, .56, .47);
uniform vec3 foam : source_color = vec3(.80, .88, .84);
uniform float flow = 1.;
varying vec3 world;

float hash(vec2 p){
	p = fract(p * vec2(.1031, .1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 7.13 + p.y * 3.71);
}
// value noise with its slope: x = height, yz = gradient
vec3 ripple(vec2 p){
	vec2 i = floor(p), f = fract(p);
	vec2 u = f*f*f*(f*(f*6.-15.)+10.), du = 30.*f*f*(f*(f-2.)+1.);
	float a = hash(i), b = hash(i+vec2(1,0)), c = hash(i+vec2(0,1)), d = hash(i+vec2(1,1));
	float k = a-b-c+d;
	return vec3(a+(b-a)*u.x+(c-a)*u.y+k*u.x*u.y, du*vec2(b-a+k*u.y, c-a+k*u.x));
}
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float t = TIME * flow;
	vec2 p = world.xz;
	vec3 a = ripple(p*vec2(2.6,1.5) + vec2(.12*t, -.95*t));
	vec3 b = ripple(p*vec2(5.9,4.3) + vec2(-.3*t, -1.5*t) + 17.);
	vec3 c = ripple(p*vec2(13.,10.) + vec2(.5*t, -2.1*t) + 41.);
	float far = smoothstep(26., 6., length(VERTEX));
	vec2 slope = a.yz*vec2(2.6,1.5)*.02 + (b.yz*.03 + c.yz*.02*far)*vec2(1.,.8);
	float bank = abs(abs(p.x)-34.);
	float shallow = smoothstep(1.1, 2.75, bank + (a.x-.5)*.55);
	float edge = smoothstep(2.32, 2.72, bank + (b.x-.5)*.5) * smoothstep(.35,.75,b.x*.6+c.x*.4);
	ALBEDO = mix(mix(deep, silt, shallow*.75), foam, edge*.55) * (.86+.28*b.x);
	float glint = smoothstep(.80, .93, b.x*.5 + c.x*.5) * far;
	ALBEDO = mix(ALBEDO, foam, glint*.5);
	NORMAL = normalize((VIEW_MATRIX * vec4(-slope.x*1.15, 1., -slope.y*1.15, 0.)).xyz);
	ROUGHNESS = mix(.16, .55, edge);
	SPECULAR = .3;
}
