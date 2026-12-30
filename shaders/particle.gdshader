shader_type spatial;
// Soft camera-facing particles. One MultiMesh instance per particle, written once when it is born: its flight
// (speed, drag, gravity, growth, fading) is worked out here. Instance COLOR = rgb (sRGB) + alpha.
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform sampler2D uMap : source_color, filter_linear_mipmap;
uniform float clock = 0.;
varying flat vec4 tint;

void vertex() {
	// the instance matrix is not a matrix: see Effects.ParticlePool
	mat4 m = transpose(MODEL_MATRIX);
	vec3 from = m[0].xyz, vel = m[1].xyz;
	float size = m[0].w, grow = m[1].w, gravity = m[2].x, drag = max(m[2].y, .001), life = m[2].w;
	float t = clock - m[2].z, left = 1. - t/life;
	float e = (1. - exp(-drag*t)) / drag;
	vec3 at = from + vel*e;
	at.y -= gravity * (t - e) / drag;
	size = left > 0. ? max(size + grow*t, 0.) : 0.;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.)).xyz + vec3(VERTEX.xy * size, 0.);
	tint = vec4(pow(COLOR.rgb, vec3(2.2)), COLOR.a * clamp(left/.6, 0., 1.));
}

void fragment() {
	vec4 t = texture(uMap, UV);
	float a = t.a * tint.a;
	if (a < 0.01) discard;
	ALBEDO = tint.rgb * t.rgb;
	ALPHA = a;
}
