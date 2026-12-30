shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
// A print in soft ground: darker where it is pressed in, a lit lip on the side away from the sun.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform float clock = 0.;
uniform float life = 75.;
varying flat float fade;
varying flat float kind;
void vertex(){
	fade = clamp((1. - (clock - COLOR.r)/life) * 4., 0., 1.);
	kind = COLOR.g;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	POSITION = PROJECTION_MATRIX * v;
	// tested a hand's breadth nearer than it is, so clods in the ground do not swallow it
	vec4 near = PROJECTION_MATRIX * vec4(v.xy, v.z + .16, 1.);
	if (near.w > .05) POSITION.z = near.z / near.w * POSITION.w;
}
void fragment(){
	vec2 uv = vec2((UV.x*.96 + .02 + kind)*.5, UV.y*.96 + .02);
	float a = texture(sheet, uv).a, lip = max(texture(sheet, uv + vec2(.022, .022)).a - a, 0.);
	ALBEDO = vec3(1. - a*fade*.40 + lip*fade*.28);
}
