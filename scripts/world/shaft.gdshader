shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Sunbeams with dust turning in them.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 dir = vec3(-.62, -.60, -.38);
uniform float strength = 1.;
varying vec3 world;
void vertex(){
	if (UV.y > .5) VERTEX += dir * (max(VERTEX.y, .02) / max(-dir.y, .15));  // on along the light to the floor
	world = VERTEX;
}
void fragment(){
	float dust = texture(noise, world.zy*.16 + vec2(TIME*.008, -TIME*.012)).r * texture(noise, world.xy*.31 - TIME*.01).r;
	float edge = smoothstep(0., .22, UV.x) * smoothstep(1., .78, UV.x);
	float far = smoothstep(.6, 3., -VERTEX.z);  // not a sheet across your face when you walk through one
	ALBEDO = vec3(1., .70, .36) * (.05 + dust*.42) * (1. - UV.y*.55) * (.35 + edge*.65) * strength * far * .55;
}
