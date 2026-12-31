shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Mist lying over water: a flat, slowly turning sheet, gone when you stand in it.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(.86, .90, .93);
uniform float thick = .34;
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){
	float n = texture(noise, world.xz*.045 + TIME*vec2(.004, .007)).r * texture(noise, world.xz*.11 - TIME*vec2(.006, .003)).r;
	float side = smoothstep(0., .45, UV.x) * smoothstep(1., .55, UV.x);
	float graze = 1. - smoothstep(.25, .8, abs(normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz).y));
	ALBEDO = tint;
	ALPHA = clamp(smoothstep(.12, .42, n) * side * thick * mix(.35, 1., graze) * smoothstep(3., 11., -VERTEX.z), 0., 1.);
}
