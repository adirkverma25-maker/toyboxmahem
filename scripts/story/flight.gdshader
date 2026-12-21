shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never;
uniform float sunset;
varying vec3 ray;
void vertex(){
	ray=VERTEX;
}
void fragment(){
	vec3 v=normalize(ray);
	vec3 horizon=mix(vec3(0.74,0.86,0.94),vec3(1.0,0.51,0.26),sunset);
	vec3 zenith=mix(vec3(0.045,0.22,0.44),vec3(0.092,0.075,0.21),sunset);
	float sun=max(0.0,dot(v,normalize(vec3(-0.45,0.24,-1.0))));
	ALBEDO=mix(horizon,zenith,smoothstep(-0.04,0.84,v.y))+vec3(1.0,0.75,0.39)*(pow(sun,28.0)*0.4+pow(sun,1000.0)*2.0);
}
