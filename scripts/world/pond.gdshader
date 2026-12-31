shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;
// Still water: small drifting ripples, see-through at your feet and a mirror far off (Fresnel). On High and Ultra
// `mirror` is a real picture of what stands over the pond (pond.gd); below that it mirrors the sky colour.
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform float real = 0.;
uniform float flow = 1.;
uniform vec3 deep : source_color = vec3(.10, .15, .11);
uniform vec3 sky : source_color = vec3(.50, .37, .22);
uniform vec2 drift = vec2(0.);   // metres a second, for water that runs
uniform float foam = 0.;
uniform float caustic = 0.;
uniform float clear = .5;        // how solid the water is when you look straight down
uniform float chop = .16;
varying vec3 world;
void vertex(){ world = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
float h(vec2 p){ return texture(noise, p*.17 + TIME*flow*vec2(.010, .006)).r*.6 + texture(noise, p*.41 - TIME*flow*vec2(.013, -.009)).r*.4; }
void fragment(){
	vec2 p = world.xz - drift * TIME * flow;
	float e = .06, c = h(p);
	vec2 slope = vec2(h(p + vec2(e, 0.)) - c, h(p + vec2(0., e)) - c) / e;
	vec3 n = normalize(vec3(-slope.x*chop, 1., -slope.y*chop));
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.)).xyz);
	float fres = .04 + .96*pow(1. - clamp(dot(n, v), 0., 1.), 4.);
	vec2 uv = vec2(1. - SCREEN_UV.x, SCREEN_UV.y) + n.xz*.07;
	vec3 seen = mix(sky, texture(mirror, uv).rgb, real);
	vec3 body = deep;
	float solid = clear;
	if (caustic > 0.) {
		// the bright net light makes on the bottom
		float a = texture(noise, p*.33 + TIME*vec2(.013, .009)).r, b = texture(noise, p*.41 - TIME*vec2(.011, -.014)).r;
		body += vec3(.55, .62, .50) * pow(1. - clamp(abs(a - b)*6., 0., 1.), 6.) * caustic * smoothstep(30., 8., -VERTEX.z);
	}
	if (foam > 0.) {
		// torn white water: along the edges (UV.x 0 and 1) and where the ripples pile up
		float edge = smoothstep(.36, .5, abs(UV.x - .5));
		float torn = texture(noise, p*.55).r*.6 + texture(noise, p*1.7 + .3).r*.4;
		float w = smoothstep(.76 - edge*.20, .92 - edge*.16, torn) * foam;
		body = mix(body, vec3(.86, .90, .90), w);
		solid = mix(solid, .92, w);
		fres *= 1. - w;
	}
	ALBEDO = body * (1. - fres);
	EMISSION = seen * fres * .62;
	ALPHA = clamp(solid + fres*.9, 0., 1.);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.)).xyz);
	ROUGHNESS = .05;
	SPECULAR = .5;
}
