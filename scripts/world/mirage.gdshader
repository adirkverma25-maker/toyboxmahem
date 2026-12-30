shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled;
// Hot rails far off look wet: a shivering strip of sky, seen only at a low angle.
uniform float heat = 0.;
uniform vec3 sky : source_color = vec3(.94, .85, .68);
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){
	vec3 to = world - CAMERA_POSITION_WORLD;
	float d = length(to), graze = 1. - smoothstep(.02, .11, -to.y/d);
	float wob = sin(world.z*.9 + TIME*5.) * .5 + sin(world.z*2.3 - TIME*7.3 + world.x*3.) * .5;
	float edge = 1. - smoothstep(.55, 1., abs(UV.x*2.-1.) + wob*.22);
	ALBEDO = sky;
	ALPHA = heat * graze * smoothstep(16., 42., d) * edge * (.62 + wob*.2);
}
