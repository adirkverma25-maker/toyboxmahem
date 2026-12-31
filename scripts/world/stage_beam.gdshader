shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// The key light's beam standing in the studio's dust. UV.y runs 0 at the lamp to 1 at the floor.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(1., .84, .58);
uniform float strength = .16;
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){
	float rim = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float dust = texture(noise, world.xy*.05 + TIME*vec2(.004, -.003)).r;
	ALBEDO = tint * strength * rim * (.45 + dust) * pow(1. - UV.y, 1.4) * smoothstep(4., 16., -VERTEX.z);
}
