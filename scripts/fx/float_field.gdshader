shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The wall of a Gravity Cube's field: faint rings sliding up it, gone at the top.
uniform vec3 tint : source_color = vec3(.78, .49, 1.);
uniform float strength = 1.;
void fragment(){
	float h = 1. - UV.y;
	float ring = smoothstep(.93, 1., sin((h*5. - TIME*.55)*6.2832)*.5+.5);
	float rim = pow(1. - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.);
	ALBEDO = tint * (ring*.5 + rim*.35 + .035) * (1.-h) * strength;
}
