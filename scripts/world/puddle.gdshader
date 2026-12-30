shader_type spatial;
render_mode depth_draw_never, specular_schlick_ggx;
// Standing water on a flat floor: dark from above, the sky in it at a low angle, rings where drops land.
uniform sampler2D shape : filter_linear_mipmap;
uniform vec3 sky : source_color = vec3(.5, .55, .62);
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment(){
	float a = texture(shape, UV).a;
	vec2 rip = vec2(0.);
	for (int k = 0; k < 2; k++) {
		vec2 g = world.xz*(1.7 + float(k)*.9) + float(k)*7.3, id = floor(g), c = fract(g) - .5;
		float h = fract(sin(dot(id, vec2(127.1, 311.7)))*43758.5), t = fract(TIME*.9 + h);
		float d = length(c - (vec2(h, fract(h*17.3)) - .5)*.4);
		rip += normalize(c + .001) * sin((d - t*.5)*44.) * exp(-abs(d - t*.5)*16.) * (1.-t) * .16;
	}
	vec3 up = normalize(vec3(rip.x, 1., rip.y)), eye = normalize(world - CAMERA_POSITION_WORLD);
	float fres = .05 + .95*pow(1. - max(dot(-eye, up), 0.), 4.);
	ALBEDO = vec3(.022, .028, .036);
	EMISSION = sky * fres * .85;
	ROUGHNESS = .06;
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.)).xyz);
	ALPHA = a * mix(.62, .95, fres);
}
