shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
// Handled plastic, laid over the blaster in your hand: edges rubbed pale where the shape turns sharply, a moulding
// seam down the middle, finger grease.
uniform sampler2D marks : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
varying vec3 at;
varying vec3 n0;
void vertex(){ at = VERTEX; n0 = NORMAL; }
void fragment(){
	vec3 a = abs(n0);
	vec2 p = a.x > a.y && a.x > a.z ? at.zy : (a.y > a.z ? at.xz : at.xy);
	float r = texture(marks, p*3.2).r, n = texture(noise, p*7.).r;
	float bend = length(fwidth(NORMAL)) / max(length(fwidth(VERTEX)), 1e-5);
	float edge = smoothstep(45., 130., bend) * (1. - smoothstep(420., 900., bend)) * smoothstep(.40, .62, n + r*.18);
	float seam = (1. - smoothstep(.0004, .0011, abs(at.x))) * step(a.x, .5);
	float scratch = smoothstep(.60, .78, r);
	ALBEDO = mix(vec3(.03), vec3(.80, .78, .74), step(seam*.5, max(edge, scratch)));
	ALPHA = clamp(edge*.42 + seam*.28 + scratch*.16, 0., .5);
	ROUGHNESS = clamp(r, .2, 1.);
	SPECULAR = .4;
}
