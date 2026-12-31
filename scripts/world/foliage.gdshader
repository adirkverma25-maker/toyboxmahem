shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
// Grass and wheat cards: cut out of a photo by their alpha, bent by gusts that roll across the field, lit
// through from behind, and sunk into the ground far away so the field ends without a visible edge.
uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic;
uniform float gust = 1.;
uniform float far = 46.;
uniform float train = 1000.; // z of the engine, far away when there is none
uniform float rain = 0.;
uniform vec3 through : source_color = vec3(.62, .36, .10);
uniform vec3 tint = vec3(.92, .66, .40);
varying float tone;

void vertex(){
	vec3 root = MODEL_MATRIX[3].xyz;
	float h = max(VERTEX.y, 0.);
	float d = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	VERTEX *= 1. - smoothstep(far*.72, far, d);
	float wave = sin(TIME*1.7 + root.x*.23 + root.z*.11) * .6 + sin(TIME*3.9 + root.x*.9 - root.z*.7) * .25 + .35;
	// gusts you can watch cross the field: a wide front lays the stems over, and they swing back behind it
	float front = sin(root.x*.17 + root.z*.06 - TIME*1.25 + sin(root.z*.21)*.6);
	float roll = smoothstep(.25, 1., front) * gust;
	wave += roll * 2.6;
	// the train sucks everything beside the line along after it
	float beside = (1. - smoothstep(3., 11., abs(root.x + 1.))) * smoothstep(-6., 2., root.z - train) * (1. - smoothstep(64., 82., root.z - train));
	vec3 push = (inverse(MODEL_MATRIX) * vec4(wave*.16*gust, -roll*.10*h, wave*.07*gust - beside*.75, 0.)).xyz;
	VERTEX += push * h * h;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0., 1., 0., 0.)).xyz + NORMAL*.35);
	tone = mix(.48, 1.08, clamp(h*1.7, 0., 1.)) * (.86 + .28*fract(root.x*7.31 + root.z*3.77));
	tone *= (1. + roll*.42*clamp(h, 0., 1.)) * (1. - rain*.38);  // laid over, the stems catch the light
}
void fragment(){
	vec4 t = texture(leaf, UV);
	ALBEDO = t.rgb * tone * tint;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = .36;
	ALPHA_ANTIALIASING_EDGE = .3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(leaf, 0));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz, .75));
	BACKLIGHT = through * tone * .42;
	ROUGHNESS = .95;
}
