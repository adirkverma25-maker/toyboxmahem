shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Air boiling off the rails: what is behind it swims.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float heat = 0.;
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){
	float d = -VERTEX.z, up = 1. - UV.y;
	float k = heat * smoothstep(6., 16., d) * smoothstep(0., .12, up) * smoothstep(1., .35, up) * smoothstep(0., .03, UV.x) * smoothstep(1., .97, UV.x);
	vec2 o = vec2(sin(world.y*9. - TIME*6. + world.z*1.7), sin(world.y*13. - TIME*8.1 + world.z*2.9)) * vec2(.0022, .0014) * k;
	ALBEDO = textureLod(screen, SCREEN_UV + o, 0.).rgb;
	ALPHA = step(.004, k);
}
