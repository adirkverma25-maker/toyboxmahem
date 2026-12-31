shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Conifers: needle branches cut out of a card, dark near the trunk, lit through at the tips, stirred by the wind.
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 through : source_color = vec3(.30, .42, .14);
uniform float gust = 1.;
varying float tone;
void vertex(){
	vec3 root = MODEL_MATRIX[3].xyz;
	float sway = sin(TIME*1.3 + root.x*.4 + root.z*.23)*.6 + sin(TIME*3.1 + VERTEX.x*2. + VERTEX.y*1.7 + root.x)*.4;
	VERTEX.xz += vec2(.9, .5) * sway * gust * COLOR.g * .035;
	tone = mix(.34, 1.12, COLOR.r) * (.88 + .24*fract(root.x*3.7 + root.z*1.9));
}
void fragment(){
	vec4 t = texture(leaf, UV);
	ALBEDO = t.rgb * tone * 1.25;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = .38;
	ALPHA_ANTIALIASING_EDGE = .3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaf, 0));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	BACKLIGHT = through * tone * .5;
	ROUGHNESS = .92;
}
