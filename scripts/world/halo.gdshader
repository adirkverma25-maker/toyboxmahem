shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
// The glow round a lamp at night.
uniform float glow = 0.;
void vertex(){
	float s = glow > .01 ? length(MODEL_MATRIX[0].xyz) : 0.;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0]*s, INV_VIEW_MATRIX[1]*s, INV_VIEW_MATRIX[2]*s, MODEL_MATRIX[3]);
}
void fragment(){
	float d = clamp(1. - length(UV-.5)*2., 0., 1.);
	ALBEDO = vec3(1., .50, .16) * (pow(d, 3.)*.55 + pow(d, 9.)*1.6) * glow;
}
