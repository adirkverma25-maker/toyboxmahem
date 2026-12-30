shader_type spatial;
render_mode depth_draw_never, cull_back;
// Wear over a toy's paint: scratches first, then chips down to the bare plastic with a dark edge, then soot.
uniform float worn = 0.;
uniform float seed = 0.;
varying vec3 at;
float hash(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float noise(vec3 p){
	vec3 i = floor(p), f = fract(p); f = f*f*(3.-2.*f);
	return mix(mix(mix(hash(i), hash(i+vec3(1.,0.,0.)), f.x), mix(hash(i+vec3(0.,1.,0.)), hash(i+vec3(1.,1.,0.)), f.x), f.y),
		mix(mix(hash(i+vec3(0.,0.,1.)), hash(i+vec3(1.,0.,1.)), f.x), mix(hash(i+vec3(0.,1.,1.)), hash(i+vec3(1.,1.,1.)), f.x), f.y), f.z);
}
void vertex(){ at = VERTEX + seed; }
void fragment(){
	float big = noise(at*12.), fine = noise(at*47.);
	float chip = (big*.66 + fine*.34) * (.72 + .28*noise(at*3.1 + 17.));  // in patches, not all over
	float edge = .90 - worn*.30;                       // more of it shows as damage goes up
	float bare = smoothstep(edge, edge + .02, chip);
	float rim = smoothstep(edge - .035, edge, chip) * (1.-bare);
	float line = smoothstep(.975, 1., sin(dot(at, vec3(83., 29., 51.)) + noise(at*2.)*5.)*.5+.5) * smoothstep(.60, .68, noise(at*vec3(5., 9., 5.)+9.)) * smoothstep(.05, .4, worn);
	float soot = smoothstep(.55, 1., worn) * smoothstep(.45, .8, noise(at*3.2 + 4.)) * .55;
	vec3 plastic = mix(vec3(.62, .60, .56), vec3(.80, .78, .73), fine);
	float a = max(max(bare*.92, rim*.6), max(line*.42, soot));
	ALBEDO = mix(mix(vec3(.05, .045, .04), vec3(.75, .73, .69), step(max(rim, soot), line)), plastic, bare);
	ROUGHNESS = .8;
	SPECULAR = .2;
	ALPHA = a;
}
