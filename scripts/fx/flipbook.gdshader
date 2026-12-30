shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// One explosion, played from a sheet of 6 x 6 frames. Smoke covers what is behind it, fire adds its own light.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float frame = 0.;
uniform float roll = 0.;
uniform float flip = 1.;
uniform vec4 tint_a : source_color = vec4(1.);
uniform vec4 tint_b : source_color = vec4(1.);
void vertex(){
	float s = length(MODEL_MATRIX[0].xyz), c = cos(roll), n = sin(roll);
	vec2 p = mat2(vec2(c, n), vec2(-n, c)) * VERTEX.xy * s;
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.)).xyz + vec3(p, 0.);
	// drawn a little nearer than it is, so walls and ground do not cut it (reading the depth buffer for that made
	// the whole frame copy it)
	float near = min(s*.18, max(-VERTEX.z - .4, 0.));
	VERTEX *= 1. - near / max(-VERTEX.z, .01);
}
vec4 cell(float f, vec2 uv){
	f = min(f, 35.);
	return textureLod(sheet, (vec2(mod(f, 6.), floor(f/6.)) + clamp(uv, .01, .99)) / 6., 0.);
}
void fragment(){
	vec2 uv = vec2(flip > 0. ? UV.x : 1.-UV.x, UV.y);
	vec4 t = mix(cell(floor(frame), uv), cell(floor(frame)+1., uv), fract(frame));
	float soft = smoothstep(.0, .16, 1.-UV.y);  // no hard line where it meets the ground
	float hot = smoothstep(.06, .42, t.r - t.b);
	vec3 fire = pow(t.rgb, vec3(1.15, 1.5, 2.1)) * 3.4 * hot;
	float a = t.a * soft;
	ALBEDO = (t.rgb * (1.-hot*.6) + fire) * a;
	ALPHA = a * (1. - hot*.25);
}
