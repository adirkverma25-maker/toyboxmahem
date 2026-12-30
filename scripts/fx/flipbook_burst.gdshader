shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
// A firework opening: red = the light of the stars, green = crackle, blue = the smoke it leaves.
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest;
uniform float frame = 0.;
uniform float roll = 0.;
uniform float flip = 1.;
uniform vec4 tint_a : source_color = vec4(1.);
uniform vec4 tint_b : source_color = vec4(1.);
void vertex(){
	float s = length(MODEL_MATRIX[0].xyz), c = cos(roll), n = sin(roll);
	vec2 p = mat2(vec2(c, n), vec2(-n, c)) * VERTEX.xy * s;
	VERTEX = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.)).xyz + vec3(p, 0.);
}
vec4 cell(float f, vec2 uv){
	f = min(f, 35.);
	return textureLod(sheet, (vec2(mod(f, 6.), floor(f/6.)) + clamp(uv, .01, .99)) / 6., 0.);
}
void fragment(){
	vec2 uv = vec2(flip > 0. ? UV.x : 1.-UV.x, UV.y);
	vec4 t = mix(cell(floor(frame), uv), cell(floor(frame)+1., uv), fract(frame));
	float d = texture(depth, SCREEN_UV).r;
	vec4 w = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1., d, 1.);
	float soft = clamp((VERTEX.z - w.z/w.w) / .8, 0., 1.);
	float age = frame / 35.;
	// burning metal: white where it is brightest, its own colour round that, the second colour as it dies
	vec3 col = mix(tint_a.rgb, tint_b.rgb, smoothstep(.45, .85, age + (uv.y-.5)*.2));
	vec3 light = col * t.r * 3.2 + vec3(1., .95, .85) * pow(t.r, 4.) * 2.6 + vec3(1., .9, .7) * t.g * 3.;
	float smoke = t.b * .55;
	ALBEDO = (light + mix(vec3(.50), col, .35) * smoke * .5) * soft;
	ALPHA = clamp(smoke + t.r*.35, 0., 1.) * soft;
}
